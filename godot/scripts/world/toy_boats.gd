class_name ToyBoats
extends RefCounted
## The boats a player can buy with bottle caps, at the paper boat's scale
## (a toy, 13–16 cm long): a carved wooden boat with a cloth sail, and a
## battery RC speedboat. Waterline at y = 0, bow towards +z (as PaperBoat).


## A hull lofted through cross-sections. section(t) gives the port half of
## the section at t (0 stern .. 1 bow) as points from deck edge to keel;
## the starboard half mirrors it. colour(p) paints by position.
static func _loft(st: SurfaceTool, length: float, stations: int, section: Callable, colour: Callable) -> void:
	var rings: Array = []
	for i in stations + 1:
		var t := float(i) / stations
		var z := lerpf(-length * 0.5, length * 0.5, t)
		var half: Array = section.call(t)
		var ring: Array = []
		for p: Vector2 in half:
			ring.append(Vector3(-p.x, p.y, z))
		for k in range(half.size() - 2, -1, -1):
			var p: Vector2 = half[k]
			ring.append(Vector3(p.x, p.y, z))
		rings.append(ring)
	for i in stations:
		var a: Array = rings[i]
		var b: Array = rings[i + 1]
		for k in a.size() - 1:
			var q := [a[k], a[k + 1], b[k + 1], b[k]]
			for v: Vector3 in [q[0], q[2], q[1], q[0], q[3], q[2]]:
				st.set_color(colour.call(v))
				st.add_vertex(v)
	# the deck: a fan over each pair of rings
	for i in stations:
		var a: Array = rings[i]
		var b: Array = rings[i + 1]
		var n := a.size()
		var tri := [a[0], a[n - 1], b[n - 1], a[0], b[n - 1], b[0]]
		for v: Vector3 in tri:
			st.set_color(colour.call(v + Vector3(0, 1, 0)))
			st.add_vertex(v)
	# the transom
	var s0: Array = rings[0]
	var c := Vector3(0, (s0[0].y + s0[s0.size() / 2].y) * 0.5, s0[0].z)
	for k in s0.size() - 1:
		for v: Vector3 in [c, s0[k + 1], s0[k]]:
			st.set_color(colour.call(v))
			st.add_vertex(v)
	var cn := Vector3(0, 0, s0[0].z)
	for v: Vector3 in [cn, s0[0], s0[s0.size() - 1]]:
		st.set_color(colour.call(v + Vector3(0, 1, 0)))
		st.add_vertex(v)


static func _mat(rough: float, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = rough
	m.metallic = metal
	return m


static func _mesh_node(parent: Node3D, st: SurfaceTool, mat: Material, name_: String) -> MeshInstance3D:
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.name = name_
	parent.add_child(mi)
	return mi


static func _rod(parent: Node3D, a: Vector3, b: Vector3, r: float, mat: Material) -> void:
	var cy := CylinderMesh.new()
	cy.top_radius = r
	cy.bottom_radius = r
	cy.height = a.distance_to(b)
	cy.radial_segments = 8
	cy.rings = 1
	var mi := MeshInstance3D.new()
	mi.mesh = cy
	mi.material_override = mat
	parent.add_child(mi)
	var mid := (a + b) * 0.5
	var up := (b - a).normalized()
	var side := up.cross(Vector3.FORWARD if absf(up.z) < 0.9 else Vector3.RIGHT).normalized()
	mi.transform = Transform3D(Basis(side, up, side.cross(up)), mid)


## A carved wooden toy boat: round-bilged, varnished, a dowel mast and a
## cotton sail.
static func wooden() -> Node3D:
	var root := Node3D.new()
	root.name = "WoodenBoat"
	var L := 0.13
	var B := 0.026
	var section := func(t: float) -> Array:
		# full in the middle, a pointed bow, a broad transom
		var w := B * (1.0 - pow(maxf(t - 0.45, 0.0) / 0.55, 2.0)) * lerpf(0.8, 1.0, smoothstep(0.0, 0.3, t))
		w = maxf(w, 0.0015)
		var sheer := 0.012 + 0.006 * pow(t, 3.0)
		var keel := -0.013 * lerpf(0.85, 1.0, smoothstep(0.0, 0.3, t)) * (1.0 - 0.7 * smoothstep(0.85, 1.0, t))
		var pts: Array = []
		for k in 7:
			var a := PI * 0.5 * k / 6.0
			pts.append(Vector2(w * cos(a), lerpf(sheer, keel, sin(a)) if k > 0 else sheer))
		return pts
	var colour := func(v: Vector3) -> Color:
		if v.y > 0.5:
			return Color(0.78, 0.6, 0.38)        # the deck, pale planking
		if v.y > 0.008:
			return Color(0.42, 0.2, 0.1)         # a dark rubbing strake
		if v.y < -0.004:
			return Color(0.62, 0.12, 0.08)       # antifouling red below the waterline
		return Color(0.66, 0.42, 0.22)           # varnished pine
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_loft(st, L, 14, section, colour)
	var hull := _mesh_node(root, st, _mat(0.32), "Hull")
	hull.position.y = 0.0
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.7, 0.52, 0.32)
	wood.roughness = 0.5
	_rod(root, Vector3(0, 0.012, 0.012), Vector3(0, 0.11, 0.012), 0.0022, wood)
	_rod(root, Vector3(0, 0.026, 0.012), Vector3(0, 0.026, -0.045), 0.0016, wood)
	# the sail: cotton, a little belly in it
	var sail := SurfaceTool.new()
	sail.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tops := [Vector3(0, 0.105, 0.012), Vector3(0, 0.028, 0.012), Vector3(0.004, 0.028, -0.043)]
	var belly := Vector3(0.006, 0.05, -0.008)
	for tri: Array in [[tops[0], tops[1], belly], [tops[1], tops[2], belly], [tops[2], tops[0], belly]]:
		for v: Vector3 in tri:
			sail.set_color(Color(0.93, 0.9, 0.82))
			sail.add_vertex(v)
	var cloth := _mat(0.85)
	cloth.cull_mode = BaseMaterial3D.CULL_DISABLED
	cloth.backlight_enabled = true
	cloth.backlight = Color(0.5, 0.48, 0.42)
	_mesh_node(root, sail, cloth, "Sail")
	return root


## An RC speedboat: deep-V fibreglass hull, white with a red stripe, a
## tinted canopy, a whip aerial and a brass propeller.
static func rc() -> Node3D:
	var root := Node3D.new()
	root.name = "RCBoat"
	var L := 0.16
	var B := 0.028
	var section := func(t: float) -> Array:
		var w := B * (1.0 - pow(maxf(t - 0.5, 0.0) / 0.5, 1.6))
		w = maxf(w, 0.0012)
		var sheer := 0.017 + 0.004 * t
		var keel := -0.012 * (1.0 - 0.8 * smoothstep(0.7, 1.0, t))
		return [Vector2(w, sheer), Vector2(w * 1.02, 0.006), Vector2(w * 0.85, -0.004), Vector2(w * 0.4, keel * 0.75), Vector2(0.0, keel)]
	var colour := func(v: Vector3) -> Color:
		if v.y > 0.5:
			return Color(0.9, 0.9, 0.88)
		if v.y > 0.004 and v.y < 0.01:
			return Color(0.85, 0.08, 0.06)        # the racing stripe
		if v.y < -0.003:
			return Color(0.08, 0.1, 0.14)          # dark bottom
		return Color(0.95, 0.95, 0.93)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_loft(st, L, 16, section, colour)
	_mesh_node(root, st, _mat(0.18), "Hull")
	# the canopy: a smoked dome over the battery hatch
	var canopy := SphereMesh.new()
	canopy.radius = 0.016
	canopy.height = 0.016
	canopy.radial_segments = 16
	canopy.rings = 6
	canopy.is_hemisphere = true
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.06, 0.08, 0.12, 0.85)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = 0.05
	glass.metallic_specular = 0.9
	var cm := MeshInstance3D.new()
	cm.mesh = canopy
	cm.material_override = glass
	cm.scale = Vector3(1.0, 1.0, 2.4)
	cm.position = Vector3(0, 0.019, -0.01)
	root.add_child(cm)
	var black := StandardMaterial3D.new()
	black.albedo_color = Color(0.05, 0.05, 0.05)
	black.roughness = 0.4
	_rod(root, Vector3(0.012, 0.02, -0.05), Vector3(0.016, 0.1, -0.058), 0.0007, black)
	var brass := StandardMaterial3D.new()
	brass.albedo_color = Color(0.8, 0.62, 0.3)
	brass.metallic = 1.0
	brass.roughness = 0.3
	_rod(root, Vector3(0, -0.009, -0.075), Vector3(0, -0.009, -0.086), 0.0012, brass)
	var prop := CylinderMesh.new()
	prop.top_radius = 0.007
	prop.bottom_radius = 0.007
	prop.height = 0.0015
	prop.radial_segments = 3
	var pm := MeshInstance3D.new()
	pm.mesh = prop
	pm.material_override = brass
	pm.name = "Prop"
	pm.rotation.x = PI * 0.5
	pm.position = Vector3(0, -0.009, -0.087)
	root.add_child(pm)
	# the rudder
	var rud := BoxMesh.new()
	rud.size = Vector3(0.0012, 0.014, 0.008)
	var rm := MeshInstance3D.new()
	rm.mesh = rud
	rm.material_override = black
	rm.position = Vector3(0, -0.004, -0.08)
	root.add_child(rm)
	# the boost: a rooster tail of water thrown up off the stern
	var jet := GPUParticles3D.new()
	jet.name = "Jet"
	var jpm := ParticleProcessMaterial.new()
	jpm.direction = Vector3(0, 0.6, -1)
	jpm.spread = 14.0
	jpm.initial_velocity_min = 0.8
	jpm.initial_velocity_max = 1.4
	jpm.gravity = Vector3(0, -3.0, 0)
	jpm.scale_min = 0.6
	jpm.scale_max = 1.4
	jet.process_material = jpm
	var q := QuadMesh.new()
	q.size = Vector2(0.035, 0.035)
	var wm := StandardMaterial3D.new()
	wm.albedo_texture = Props.round_tex()
	wm.albedo_color = Color(0.92, 0.96, 1.0, 0.75)
	wm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	wm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	q.material = wm
	jet.draw_pass_1 = q
	jet.amount = 140
	jet.lifetime = 0.6
	jet.local_coords = false
	jet.emitting = false
	jet.position = Vector3(0, 0.0, -0.088)
	root.add_child(jet)
	return root
