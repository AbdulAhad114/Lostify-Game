class_name PaperBoat
extends Node3D
## A classic folded paper boat (12 cm long) made from a page of Mira's
## notebook. Geometry follows the real folds: flat floor, faceted hull walls,
## a rim with real paper thickness and the double-layered centre sail.
## Every facet bulges a fraction of a millimetre, the way paper never lies flat.

const LENGTH := 0.12
const PAGE := 0.21  # metres covered by the notebook texture (A4 width)
const THICK := 0.0011

var material: ShaderMaterial
var wet := 0.08:
	set(v):
		wet = clampf(v, 0.0, 1.0)
		if material:
			material.set_shader_parameter("wet", wet)
			material.set_shader_parameter("soak_height", lerpf(0.009, 0.03, wet))

var _st := SurfaceTool.new()
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	material = ShaderMaterial.new()
	material.shader = load("res://shaders/paper.gdshader")
	material.set_shader_parameter("paper_tex", load("res://assets/gen/notebook_paper.png"))
	material.set_shader_parameter("paper_nrm", load("res://assets/gen/paper_normal.png"))
	var mi := MeshInstance3D.new()
	mi.mesh = _build()
	mi.material_override = material
	add_child(mi)
	_paper_mi = mi
	wet = wet


var _paper_mi: MeshInstance3D
var _model: Node3D
var model_id := "paper"
var _twin: Node3D
## The paper folds (Rewards.BOATS) and how each one stretches the fold.
const PAPER_FOLDS := {"paper": Vector3.ONE, "canoe": Vector3(0.8, 0.72, 1.45), "tub": Vector3(1.25, 0.85, 0.8),
	"tall": Vector3(0.92, 1.35, 1.0), "waxed": Vector3.ONE, "card": Vector3(1.05, 0.95, 1.05), "twin": Vector3(0.62, 0.75, 0.8), "letter": Vector3.ONE}
var waterline := Vector2(0.058, 0.026)   # half length, half beam where it meets the water
var throttle := 0.0          # for the RC boat's propeller


## Which boat this is: "paper", "canoe" (the same paper, folded long and
## low), "wooden" or "rc" (see Rewards.BOATS).
func set_model(id: String) -> void:
	model_id = id
	if _model:
		_model.queue_free()
		_model = null
	_paper_mi.visible = PAPER_FOLDS.has(id)
	_paper_mi.scale = PAPER_FOLDS.get(id, Vector3.ONE)
	_paper_mi.position.x = 0.0
	if _twin:
		_twin.queue_free()
		_twin = null
	if id == "twin":
		# two hulls side by side, a lolly stick across them
		_paper_mi.position.x = -0.045
		_twin = Node3D.new()
		add_child(_twin)
		var other := _paper_mi.duplicate() as MeshInstance3D
		other.position.x = 0.045
		_twin.add_child(other)
		var stick := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.12, 0.004, 0.014)
		stick.mesh = bm
		var sm := StandardMaterial3D.new()
		sm.albedo_color = Color(0.85, 0.7, 0.45)
		sm.roughness = 0.7
		stick.material_override = sm
		stick.position = Vector3(0, 0.03, 0)
		_twin.add_child(stick)
	match id:
		"wooden":
			_model = ToyBoats.wooden()
		"rc":
			_model = ToyBoats.rc()
	if _model:
		add_child(_model)
	# the waterline's footprint, for the water's contact shading
	var fs: Vector3 = PAPER_FOLDS.get(id, Vector3.ONE)
	var size := Vector2(0.058 * fs.z, 0.026 * fs.x)
	match id:
		"twin": size = Vector2(0.048, 0.072)
		"wooden": size = Vector2(0.075, 0.032)
		"rc": size = Vector2(0.085, 0.032)
	waterline = size


var boosting := false:
	set(v):
		boosting = v
		var jet := _model.get_node_or_null("Jet") as GPUParticles3D if _model else null
		if jet:
			jet.emitting = v


func _process(dt: float) -> void:
	if _model and model_id == "rc":
		var prop := _model.get_node_or_null("Prop") as Node3D
		if prop:
			prop.rotate_object_local(Vector3.UP, dt * (8.0 + throttle * 60.0))


func _build() -> ArrayMesh:
	_rng.seed = 1977
	_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half := LENGTH * 0.5
	var T1 := Vector3(0, 0.034, half)          # bow tip
	var T2 := Vector3(0, 0.034, -half)         # stern tip
	for s: float in [-1.0, 1.0]:
		var S1 := Vector3(s * 0.0275, 0.025, 0.018)
		var S2 := Vector3(s * 0.0275, 0.025, -0.018)
		var F1 := Vector3(s * 0.0105, 0.0, 0.032)
		var F2 := Vector3(s * 0.0105, 0.0, -0.032)
		var side_uv := Vector3(0.25 + s * 0.1, 0.7, 0.4 * s)
		var tip_uv := Vector3(0.3, 0.2 + s * 0.05, 1.1 * s)
		# outside
		_facet([F1, F2, S2, S1], Vector3(s, -0.2, 0), side_uv, 1.0)
		_facet([F1, S1, T1], Vector3(s, 0, 1), tip_uv, 1.0)
		_facet([F2, T2, S2], Vector3(s, 0, -1), tip_uv + Vector3(0.1, 0.2, 0.5), 1.0)
		# inside (slightly darker: less light reaches in)
		_facet([_in(F1), _in(F2), _in(S2), _in(S1)], Vector3(-s, 0.4, 0), side_uv + Vector3(0.05, -0.3, 0), 0.8)
		_facet([_in(F1), _in(S1), _in(T1)], Vector3(-s, 0.4, -1), tip_uv + Vector3(0.2, 0.1, 0), 0.8)
		_facet([_in(F2), _in(T2), _in(S2)], Vector3(-s, 0.4, 1), tip_uv + Vector3(0.3, 0.3, 0), 0.8)
		# rim: the cut edge of the paper
		for e: Array in [[T1, S1], [S1, S2], [S2, T2]]:
			var a: Vector3 = e[0]
			var b: Vector3 = e[1]
			_flat([a, b, _in(b), _in(a)], Vector3.UP, Vector3(0.5, 0.5, 0), 0.95)
	var Fl1 := Vector3(-0.0105, 0, 0.032)
	var Fr1 := Vector3(0.0105, 0, 0.032)
	var Fl2 := Vector3(-0.0105, 0, -0.032)
	var Fr2 := Vector3(0.0105, 0, -0.032)
	_facet([Fl1, Fr1, Fr2, Fl2], Vector3.DOWN, Vector3(0.6, 0.85, 0.2), 1.0)
	_facet([Fl1, Fr1, T1], Vector3(0, -0.4, 1), Vector3(0.7, 0.3, 0.3), 1.0)
	_facet([Fl2, Fr2, T2], Vector3(0, -0.4, -1), Vector3(0.15, 0.3, -0.3), 1.0)
	_facet([_in(Fl1), _in(Fr1), _in(Fr2), _in(Fl2)], Vector3.UP, Vector3(0.4, 0.9, 0), 0.75)
	_facet([_in(Fl1), _in(Fr1), _in(T1)], Vector3(0, 0.4, -1), Vector3(0.5, 0.4, 0), 0.8)
	_facet([_in(Fl2), _in(Fr2), _in(T2)], Vector3(0, 0.4, 1), Vector3(0.5, 0.45, 0), 0.8)
	# centre sail: two layers of the folded hat, Mira's lighthouse on one face
	var apex := Vector3(0, 0.064, 0)
	for s: float in [-1.0, 1.0]:
		var b0 := Vector3(s * 0.0026, 0.004, 0.03)
		var b1 := Vector3(s * 0.0026, 0.004, -0.03)
		var a := apex + Vector3(s * 0.0005, 0, 0)
		var pts := [b0, a, b1]
		var uvs: Array = []
		for p: Vector3 in pts:
			var u := (0.56 + p.z / PAGE) if s > 0.0 else (0.2 - p.z / PAGE)
			uvs.append(Vector2(u, 0.25 + (0.064 - p.y) / PAGE))
		_facet_uv(pts, Vector3(s, 0.05, 0), uvs, 1.0)
	# thickness along the sail's slanted edges
	for z: float in [0.03, -0.03]:
		_flat([Vector3(-0.0026, 0.004, z), Vector3(0.0026, 0.004, z), Vector3(0.0005, 0.064, 0), Vector3(-0.0005, 0.064, 0)],
			Vector3(0, 0.5, signf(z)), Vector3(0.5, 0.5, 0), 0.95)
	_st.generate_tangents()
	return _st.commit()


func _in(p: Vector3) -> Vector3:
	return Vector3(p.x * 0.9, p.y + THICK, p.z * 0.965)


## Planar UVs for a facet: page region (x, y) and rotation z.
func _facet(pts: Array, outward: Vector3, region: Vector3, shade: float) -> void:
	var n: Vector3 = (pts[1] - pts[0]).cross(pts[2] - pts[0]).normalized()
	if n.dot(outward) < 0.0:
		n = -n
	var ua := Vector3.FORWARD if absf(n.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT
	ua = (ua - n * ua.dot(n)).normalized()
	var va := n.cross(ua)
	var uvs: Array = []
	for p: Vector3 in pts:
		var uv := Vector2(p.dot(ua), p.dot(va)).rotated(region.z) / PAGE
		uvs.append(uv + Vector2(region.x, region.y))
	_facet_uv(pts, outward, uvs, shade)


func _facet_uv(pts: Array, outward: Vector3, uvs: Array, shade: float) -> void:
	var amp := _rng.randf_range(0.0003, 0.0008)
	for i in range(1, pts.size() - 1):
		_subdivide(pts[0], pts[i], pts[i + 1], uvs[0], uvs[i], uvs[i + 1], outward, amp, shade)


func _flat(pts: Array, outward: Vector3, region: Vector3, shade: float) -> void:
	var uvs: Array = []
	for p: Vector3 in pts:
		uvs.append(Vector2(p.x + p.z, p.y) / PAGE + Vector2(region.x, region.y))
	for i in range(1, pts.size() - 1):
		_tri(pts[0], pts[i], pts[i + 1], uvs[0], uvs[i], uvs[i + 1], outward, shade)


## Splits a triangle into a grid and bulges its middle; edges (the creases) stay put.
func _subdivide(a: Vector3, b: Vector3, c: Vector3, ua: Vector2, ub: Vector2, uc: Vector2, outward: Vector3, amp: float, shade: float) -> void:
	const N := 4
	var n: Vector3 = (b - a).cross(c - a).normalized()
	if n.dot(outward) < 0.0:
		n = -n
	var grid := {}
	for i in N + 1:
		for j in N + 1 - i:
			var l1 := float(i) / N
			var l2 := float(j) / N
			var l0 := 1.0 - l1 - l2
			var p := a * l0 + b * l1 + c * l2 + n * amp * 27.0 * l0 * l1 * l2
			grid[Vector2i(i, j)] = [p, ua * l0 + ub * l1 + uc * l2]
	for i in N:
		for j in N - i:
			var q0: Array = grid[Vector2i(i, j)]
			var q1: Array = grid[Vector2i(i + 1, j)]
			var q2: Array = grid[Vector2i(i, j + 1)]
			_tri(q0[0], q1[0], q2[0], q0[1], q1[1], q2[1], outward, shade)
			if i + j + 1 < N:
				var q3: Array = grid[Vector2i(i + 1, j + 1)]
				_tri(q1[0], q3[0], q2[0], q1[1], q3[1], q2[1], outward, shade)


func _tri(a: Vector3, b: Vector3, c: Vector3, ua: Vector2, ub: Vector2, uc: Vector2, outward: Vector3, shade: float) -> void:
	var n := (b - a).cross(c - a)
	if n.dot(outward) < 0.0:
		var t := b; b = c; c = t
		var tu := ub; ub = uc; uc = tu
		n = -n
	n = n.normalized()
	var col := Color(shade, shade, shade)
	# clockwise front faces in Godot
	for v: Array in [[a, ua], [c, uc], [b, ub]]:
		_st.set_normal(n)
		_st.set_color(col)
		_st.set_uv(v[1])
		_st.add_vertex(v[0])
