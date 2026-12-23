class_name TerrainKit
extends RefCounted
## Landscapes: a height field, built in square tiles. Each tile picks its own
## grid spacing (fine where the paper boat can see it, coarse on the far
## mountains) and hangs a short skirt round its edge so tiles of different
## spacing meet without cracks. Tiles are merged into a few meshes.
##
## The chapter supplies:
##   height(x, z) -> float              ground height (with the channel carved in)
##   paint(x, z, h, slope) -> Color     layer weights for terrain.gdshader
##   spacing(cx, cz, half) -> float     grid spacing wanted for a tile
## and optionally "min_y": tiles wholly below it are left out (under the sea).

const STEPS := [0.25, 0.5, 1.0, 2.0, 4.0, 8.0]


static func build(parent: Node3D, rect: Rect2, spec: Dictionary, mat: Material, tile := 16.0, group := 4, name_ := "Terrain") -> void:
	var height: Callable = spec.height
	var paint: Callable = spec.paint
	var spacing: Callable = spec.spacing
	var min_y: float = spec.get("min_y", -INF)
	var nx := int(ceil(rect.size.x / tile))
	var nz := int(ceil(rect.size.y / tile))
	var gx := 0
	while gx < nx:
		var gz := 0
		while gz < nz:
			var verts := PackedVector3Array()
			var norms := PackedVector3Array()
			var cols := PackedColorArray()
			var uvs := PackedVector2Array()
			var idx := PackedInt32Array()
			for tx in range(gx, mini(gx + group, nx)):
				for tz in range(gz, mini(gz + group, nz)):
					var o := rect.position + Vector2(tx * tile, tz * tile)
					_tile(o, tile, height, paint, spacing, min_y, verts, norms, cols, uvs, idx)
			if not idx.is_empty():
				var arr := []
				arr.resize(Mesh.ARRAY_MAX)
				arr[Mesh.ARRAY_VERTEX] = verts
				arr[Mesh.ARRAY_NORMAL] = norms
				arr[Mesh.ARRAY_COLOR] = cols
				arr[Mesh.ARRAY_TEX_UV] = uvs
				arr[Mesh.ARRAY_INDEX] = idx
				var am := ArrayMesh.new()
				am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
				var mi := MeshInstance3D.new()
				mi.mesh = am
				mi.material_override = mat
				mi.name = "%s_%d_%d" % [name_, gx, gz]
				parent.add_child(mi)
			gz += group
		gx += group


static func _tile(o: Vector2, size: float, height: Callable, paint: Callable, spacing: Callable, min_y: float,
		verts: PackedVector3Array, norms: PackedVector3Array, cols: PackedColorArray, uvs: PackedVector2Array, idx: PackedInt32Array) -> void:
	var want: float = spacing.call(o.x + size * 0.5, o.y + size * 0.5, size * 0.5)
	var step: float = STEPS[STEPS.size() - 1]
	for s: float in STEPS:
		if s >= want - 0.001:
			step = s
			break
	var n := int(round(size / step))
	step = size / n
	# heights with a one-sample border, for the normals
	var w := n + 3
	var hs := PackedFloat32Array()
	hs.resize(w * w)
	var top := -INF
	for j in w:
		for i in w:
			var h: float = height.call(o.x + (i - 1) * step, o.y + (j - 1) * step)
			hs[j * w + i] = h
			if i >= 1 and j >= 1 and i <= n + 1 and j <= n + 1:
				top = maxf(top, h)
	if top < min_y:
		return
	var base := verts.size()
	for j in n + 1:
		for i in n + 1:
			var h := hs[(j + 1) * w + i + 1]
			var x := o.x + i * step
			var z := o.y + j * step
			var dx := hs[(j + 1) * w + i + 2] - hs[(j + 1) * w + i]
			var dz := hs[(j + 2) * w + i + 1] - hs[j * w + i + 1]
			var nrm := Vector3(-dx, 2.0 * step, -dz).normalized()
			verts.append(Vector3(x, h, z))
			norms.append(nrm)
			uvs.append(Vector2(x, z))
			cols.append(paint.call(x, z, h, 1.0 - nrm.y))
	for j in n:
		for i in n:
			var a := base + j * (n + 1) + i
			var b := a + 1
			var c := a + (n + 1)
			var d := c + 1
			# split along the shorter diagonal-ish: alternate for even shading
			if (i + j) % 2 == 0:
				idx.append_array([a, b, d, a, d, c])
			else:
				idx.append_array([a, b, c, b, d, c])
	# the skirt: the edge loop again, dropped, so neighbours never show a crack
	var drop := clampf(step * 0.9, 0.3, 4.0)
	var ring: Array[int] = []
	for i in n + 1:
		ring.append(i)
	for j in range(1, n + 1):
		ring.append(j * (n + 1) + n)
	for i in range(n - 1, -1, -1):
		ring.append(n * (n + 1) + i)
	for j in range(n - 1, 0, -1):
		ring.append(j * (n + 1))
	var sb := verts.size()
	for r in ring:
		var v := verts[base + r]
		verts.append(v - Vector3(0, drop, 0))
		norms.append(norms[base + r])
		uvs.append(uvs[base + r])
		cols.append(cols[base + r])
	var m := ring.size()
	for k in m:
		var a2 := base + ring[k]
		var b2 := base + ring[(k + 1) % m]
		var c2 := sb + k
		var d2 := sb + (k + 1) % m
		idx.append_array([a2, c2, b2, b2, c2, d2, a2, b2, c2, b2, d2, c2])


## The landscape material: which photo-scanned set lies in each layer.
static func material(layers: Dictionary, params := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/terrain.gdshader")
	for slot: String in ["grass", "rock", "snow", "sand", "floor"]:
		var key: String = layers.get(slot, "rock")
		var dir := "res://assets/pbr/%s/" % key
		m.set_shader_parameter(slot + "_alb", Mats.tex(dir + "diff.jpg"))
		m.set_shader_parameter(slot + "_nrm", Mats.tex(dir + "nor.jpg"))
	m.set_shader_parameter("macro", Mats.noise_tex(FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 0.02, 256, false, 21))
	for k: String in params:
		m.set_shader_parameter(k, params[k])
	return m


## The nearest stretch of water to (x, z), among `idxs`:
## Vector4(distance outside its edge (negative inside), water height there,
## d across it, reach index).
static func near_course(course: WaterCourse, idxs: Array, x: float, z: float) -> Vector4:
	var best := Vector4(INF, 0.0, 0.0, -1.0)
	var p := Vector2(x, z)
	for i: int in idxs:
		var r: WaterCourse.Reach = course.reaches[i]
		var q := p - r.a
		var s := q.dot(r.dir)
		var d := q.dot(r.right)
		var sc := clampf(s, 0.0, r.length)
		var lat := absf(d) - r.hw(sc)
		var e := lat
		if s < 0.0 or s > r.length:
			var past := s - sc
			e = sqrt(past * past + maxf(lat, 0.0) * maxf(lat, 0.0)) if lat > 0.0 else absf(past) + minf(lat, 0.0) * 0.0
		if e < best.x:
			best = Vector4(e, r.water_y(sc), d, float(i))
	return best


## Height of a natural bank: the bed inside the channel, the shore just
## past its edge, then a bank rising at `slope` until it meets the land
## (never above it: the land may be lower, a valley floor or a beach).
static func carve(land: float, water_y: float, edge: float, depth := 0.25, slope := 0.5) -> float:
	if edge < 0.0:
		return water_y - minf(depth, 0.03 - edge * 0.6)
	return minf(land, water_y - 0.03 + edge * slope + 0.06 * smoothstep(0.0, 0.25, edge))
