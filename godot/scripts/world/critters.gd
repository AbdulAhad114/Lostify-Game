class_name Critters
extends Node3D
## Small animals that react to the boat: mice that sit and sniff, then bolt
## along a path when the boat comes close, and bats that hang until
## disturbed, then fly off down a route, wings beating. True scale: a house
## mouse is 7 cm, a pipistrelle spans 22 cm. Reusable by any chapter: add
## critters, set `boat`, call reset() when a run restarts.

var boat: Node3D
var audio: AudioDirector
var _list: Array[Dictionary] = []
var _t := 0.0


# ---------------------------------------------------------------- materials

static func _fur(col: Color, seed_value: int, rim := 0.55) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = 0.85
	m.normal_enabled = true
	m.normal_texture = Mats.noise_tex(FastNoiseLite.TYPE_CELLULAR, 0.35, 128, true, seed_value, 6.0)
	m.normal_scale = 0.6
	m.uv1_scale = Vector3(3, 3, 3)
	m.rim_enabled = true
	m.rim = rim
	m.rim_tint = 0.6
	return m


static func _skin(col: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = 0.5
	m.backlight_enabled = true
	m.backlight = Color(0.6, 0.25, 0.2)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


static func _eye() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.02, 0.02, 0.02)
	m.roughness = 0.04
	m.metallic_specular = 1.0
	return m


static func _ellipsoid(parent: Node3D, pos: Vector3, size: Vector3, mat: Material, name_ := "") -> MeshInstance3D:
	var s := SphereMesh.new()
	s.radial_segments = 14
	s.rings = 8
	var mi := MeshInstance3D.new()
	mi.mesh = s
	mi.scale = size
	mi.position = pos
	mi.material_override = mat
	if name_ != "":
		mi.name = name_
	parent.add_child(mi)
	return mi


# ---------------------------------------------------------------- models

## A house mouse facing -z, sitting on its belly, origin under its middle.
static func mouse_model(seed_value := 1) -> Node3D:
	var root := Node3D.new()
	var fur := _fur(Color(0.4, 0.35, 0.3), seed_value)
	var pink := _skin(Color(0.78, 0.55, 0.52))
	_ellipsoid(root, Vector3(0, 0.014, 0.004), Vector3(0.033, 0.028, 0.062), fur, "Body")
	var head := Node3D.new()
	head.name = "Head"
	head.position = Vector3(0, 0.02, -0.028)
	root.add_child(head)
	_ellipsoid(head, Vector3(0, 0, -0.006), Vector3(0.022, 0.019, 0.028), fur)
	var snout := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.0025
	cm.bottom_radius = 0.008
	cm.height = 0.016
	cm.radial_segments = 10
	snout.mesh = cm
	snout.rotation = Vector3(-PI * 0.5, 0, 0)
	snout.position = Vector3(0, -0.003, -0.022)
	snout.material_override = fur
	head.add_child(snout)
	_ellipsoid(head, Vector3(0, -0.003, -0.031), Vector3(0.0045, 0.0042, 0.0045), pink)
	for sx: float in [-1.0, 1.0]:
		_ellipsoid(head, Vector3(sx * 0.0085, 0.004, -0.014), Vector3(0.0055, 0.0055, 0.005), _eye())
		var ear := MeshInstance3D.new()
		var em := CylinderMesh.new()
		em.top_radius = 0.0075
		em.bottom_radius = 0.0075
		em.height = 0.0012
		em.radial_segments = 12
		ear.mesh = em
		ear.rotation = Vector3(PI * 0.5 - 0.3, sx * 0.5, 0)
		ear.position = Vector3(sx * 0.0095, 0.0125, -0.002)
		ear.material_override = pink
		head.add_child(ear)
	# tail: a tapering curl behind
	var k := MeshKit.new()
	var prev := Vector3(0, 0.008, 0.034)
	for i in range(1, 9):
		var t := i / 8.0
		var p := Vector3(sin(t * 2.2) * 0.022, 0.003 + 0.004 * (1.0 - t), 0.034 + t * 0.058)
		k.cylinder(prev, p, 0.0018 * (1.0 - t * 0.55), 5, Color.WHITE, false)
		prev = p
	var tail := MeshInstance3D.new()
	tail.mesh = k.build()
	tail.material_override = pink
	root.add_child(tail)
	return root


## A pipistrelle bat in flight pose, facing -z; wings hinge at the shoulders.
static func bat_model(seed_value := 1) -> Node3D:
	var root := Node3D.new()
	var fur := _fur(Color(0.17, 0.12, 0.1), seed_value, 0.15)
	var wing_mat := StandardMaterial3D.new()
	wing_mat.albedo_color = Color(0.13, 0.09, 0.08)
	wing_mat.roughness = 0.45
	wing_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	wing_mat.backlight_enabled = true
	wing_mat.backlight = Color(0.45, 0.2, 0.12)
	_ellipsoid(root, Vector3.ZERO, Vector3(0.02, 0.018, 0.045), fur)
	_ellipsoid(root, Vector3(0, 0.003, -0.027), Vector3(0.015, 0.014, 0.016), fur)
	for sx: float in [-1.0, 1.0]:
		var ear := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.0
		cm.bottom_radius = 0.0045
		cm.height = 0.013
		cm.radial_segments = 6
		ear.mesh = cm
		ear.position = Vector3(sx * 0.0055, 0.012, -0.027)
		ear.rotation = Vector3(-0.3, 0, sx * -0.35)
		ear.material_override = fur
		root.add_child(ear)
		_ellipsoid(root, Vector3(sx * 0.0045, 0.006, -0.034), Vector3(0.0025, 0.0025, 0.0025), _eye())
	# membrane: shoulder to wrist to finger tips, scalloped trailing edge
	var outline := [Vector2(0, -0.007), Vector2(0.05, -0.014), Vector2(0.105, 0.0), Vector2(0.088, 0.018),
		Vector2(0.078, 0.032), Vector2(0.056, 0.024), Vector2(0.044, 0.04), Vector2(0.024, 0.03), Vector2(0.0, 0.026)]
	var hub := Vector2(0.028, 0.008)
	for sx: float in [-1.0, 1.0]:
		var pivot := Node3D.new()
		pivot.name = "WingR" if sx > 0 else "WingL"
		pivot.position = Vector3(sx * 0.009, 0.004, -0.008)
		root.add_child(pivot)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in outline.size():
			var a: Vector2 = outline[i]
			var c: Vector2 = outline[(i + 1) % outline.size()]
			for q: Vector2 in [hub, a, c]:
				st.set_normal(Vector3.UP)
				st.set_uv(q * 10.0)
				# a slight billow: membrane sags between the fingers
				st.add_vertex(Vector3(q.x * sx, -0.006 * sin(clampf(q.x / 0.105, 0, 1) * PI) * (q.y + 0.01) * 30.0, q.y))
		var wing := MeshInstance3D.new()
		wing.mesh = st.commit()
		wing.material_override = wing_mat
		pivot.add_child(wing)
		# forearm bone along the leading edge
		var k := MeshKit.new()
		k.cylinder(Vector3(0, 0, -0.007), Vector3(0.05 * sx, 0, -0.014), 0.0016, 4)
		k.cylinder(Vector3(0.05 * sx, 0, -0.014), Vector3(0.105 * sx, 0, 0.0), 0.0009, 4)
		var arm := MeshInstance3D.new()
		arm.mesh = k.build()
		arm.material_override = fur
		pivot.add_child(arm)
	return root


# ---------------------------------------------------------------- critters

## A mouse at `pos` facing `yaw`; when the boat comes within `trigger_r` of
## `trigger` (default: the mouse) it squeaks and runs along `path`, then is gone.
func add_mouse(pos: Vector3, yaw: float, path: Array, trigger_r := 0.6, trigger := Vector3.INF) -> Node3D:
	var m := mouse_model(_list.size() + 3)
	add_child(m)
	var c := {"kind": "mouse", "node": m, "home": pos, "yaw": yaw, "path": [pos] + path, "r": trigger_r,
		"trigger": pos if trigger == Vector3.INF else trigger, "speed": 0.75, "phase": randf() * 10.0}
	_list.append(c)
	_reset_one(c)
	return m


## A bat hanging upside down at `pos` (its feet). When disturbed it drops and
## flies along `path`, then is gone.
func add_bat(pos: Vector3, path: Array, trigger_r := 1.0, trigger := Vector3.INF, delay := 0.0) -> Node3D:
	var b := bat_model(_list.size() + 7)
	add_child(b)
	var c := {"kind": "bat", "node": b, "home": pos, "path": [pos + Vector3.DOWN * 0.03] + path, "r": trigger_r,
		"trigger": pos if trigger == Vector3.INF else trigger, "speed": 1.5, "delay": delay, "phase": randf() * 10.0}
	_list.append(c)
	_reset_one(c)
	return b


func reset() -> void:
	for c: Dictionary in _list:
		_reset_one(c)


func _reset_one(c: Dictionary) -> void:
	var n: Node3D = c.node
	n.visible = true
	n.position = c.home
	c.state = "idle"
	c.dist = 0.0
	c.wait = c.get("delay", 0.0)
	if c.kind == "mouse":
		n.rotation = Vector3(0, c.yaw, 0)
	else:
		# hanging: head down, wings wrapped round the body
		n.rotation = Vector3(-PI * 0.5, randf() * TAU, 0)
		n.position = c.home + Vector3.DOWN * 0.035
		for w: String in ["WingL", "WingR"]:
			var p: Node3D = n.get_node(w)
			p.scale = Vector3(0.32, 1, 0.8)
			p.rotation = Vector3(0, 0, -1.25 if w == "WingR" else 1.25)


func _process(dt: float) -> void:
	_t += dt
	if boat == null:
		return
	var bp := boat.global_position
	for c: Dictionary in _list:
		var n: Node3D = c.node
		if c.state == "gone":
			continue
		if c.state == "idle":
			if bp.distance_to(c.trigger) < c.r:
				c.state = "flee"
				if audio:
					audio.sfx_at("sfx_squeak" if c.kind == "mouse" else "sfx_flutter", n.global_position, -6.0)
			elif c.kind == "mouse":
				# sniffing: quick nose twitches, the odd glance about
				var h: Node3D = n.get_node("Head")
				var ph: float = _t + c.phase
				h.rotation = Vector3(sin(ph * 2.1) * 0.12, sin(ph * 0.7) * 0.5 * signf(sin(ph * 0.31)), 0)
				h.position.y = 0.02 + absf(sin(ph * 17.0)) * 0.0012 * (1.0 if sin(ph * 1.3) > 0.3 else 0.0)
			else:
				n.rotation.z = sin(_t * 1.3 + c.phase) * 0.06
			continue
		# fleeing / flying along the path
		if c.wait > 0.0:
			c.wait -= dt
			continue
		c.dist += c.speed * dt
		var pts: Array = c.path
		var d: float = c.dist
		var pos: Vector3 = pts[pts.size() - 1]
		var dir := Vector3.FORWARD
		var done := true
		for i in pts.size() - 1:
			var a: Vector3 = pts[i]
			var e: Vector3 = pts[i + 1]
			var l := a.distance_to(e)
			if d <= l:
				pos = a.lerp(e, d / maxf(l, 1e-4))
				dir = (e - a).normalized()
				done = false
				break
			d -= l
		if done:
			c.state = "gone"
			n.visible = false
			continue
		var ph2: float = _t + c.phase
		if c.kind == "mouse":
			n.position = pos + Vector3.UP * absf(sin(ph2 * 38.0)) * 0.006
			_face(n, dir, Vector3.UP)
			n.get_node("Head").rotation = Vector3.ZERO
		else:
			n.position = pos + Vector3(sin(ph2 * 7.0) * 0.02, sin(ph2 * 5.0) * 0.015, 0)
			_face(n, dir + Vector3(cos(ph2 * 7.0) * 0.15, 0, 0), Vector3.UP)
			var flap := sin(ph2 * 42.0)
			for w: String in ["WingL", "WingR"]:
				var p: Node3D = n.get_node(w)
				p.scale = Vector3.ONE
				p.rotation = Vector3(0, 0, flap * 0.95 * (1.0 if w == "WingR" else -1.0))


static func _face(n: Node3D, dir: Vector3, up: Vector3) -> void:
	if dir.length_squared() < 1e-6 or absf(dir.normalized().dot(up)) > 0.98:
		return
	n.basis = Basis.looking_at(dir, up)
