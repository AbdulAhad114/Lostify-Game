class_name Wildlife
extends Node3D
## Animals that live along the water and push the boat about.
##
##   moths      flutter round the culvert lamps
##   flies      a haze of midges in a lamp's pool of light
##   spiders    sit in webs in the crown of the culvert
##   roaches    scuttle along the culvert walls and stop to feel about
##   rat        swims across the culvert when the boat comes; its bow wave rocks the boat
##   ducks      a mallard and her ducklings in the canal; their wakes shove the boat,
##              and bumping into one is a jolt
##   gulls      sit on the bridge parapets, then swoop low over the boat: the
##              downdraught from their wings heels it over
##   fish       rise under the surface: a ring of ripples that nudges the boat
##
## Forces go through BoatController.ext_accel / impulse(), so everything an
## animal does to the boat is physics, not a script.

var ctl: BoatController
var audio: AudioDirector
var course: WaterCourse
var _list: Array[Dictionary] = []
var _t := 0.0
var _rng := RandomNumberGenerator.new()
var _fish_t := 4.0
var _ripples: Array[Dictionary] = []
var _ripple_mat: StandardMaterial3D


func _ready() -> void:
	_rng.seed = 909


# ---------------------------------------------------------------- materials

static func _mat(col: Color, rough := 0.6, backlight := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	if backlight:
		m.backlight_enabled = true
		m.backlight = col.lightened(0.2)
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


static func _blob(parent: Node3D, pos: Vector3, size: Vector3, mat: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var s := SphereMesh.new()
	s.radial_segments = 12
	s.rings = 6
	var mi := MeshInstance3D.new()
	mi.mesh = s
	mi.scale = size
	mi.position = pos
	mi.rotation = rot
	mi.material_override = mat
	parent.add_child(mi)
	return mi


static func _stick(parent: Node3D, a: Vector3, b: Vector3, r: float, mat: Material) -> void:
	var k := MeshKit.new()
	k.cylinder(a, b, r, 4, Color.WHITE, false)
	var mi := MeshInstance3D.new()
	mi.mesh = k.build()
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)


## A wing: flat fan, hinged at the origin, spreading along +x.
static func _wing(parent: Node3D, name_: String, sx: float, span: float, chord: float, mat: Material) -> Node3D:
	var pivot := Node3D.new()
	pivot.name = name_
	parent.add_child(pivot)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts := [Vector2(0, -chord * 0.3), Vector2(span * 0.6, -chord * 0.45), Vector2(span, -chord * 0.1), Vector2(span * 0.75, chord * 0.4), Vector2(span * 0.2, chord * 0.55), Vector2(0, chord * 0.3)]
	for i in range(1, pts.size() - 1):
		for q: Vector2 in [pts[0], pts[i], pts[i + 1]]:
			st.set_normal(Vector3.UP)
			st.add_vertex(Vector3(q.x * sx, 0, q.y))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pivot.add_child(mi)
	return pivot


# ---------------------------------------------------------------- models (facing -z)

static func moth_model() -> Node3D:
	var root := Node3D.new()
	var wing := _mat(Color(0.78, 0.7, 0.55), 0.8, true)
	_blob(root, Vector3.ZERO, Vector3(0.004, 0.004, 0.014), _mat(Color(0.45, 0.38, 0.3), 0.9))
	for sx: float in [-1.0, 1.0]:
		var w := _wing(root, "WingR" if sx > 0 else "WingL", sx, 0.016, 0.012, wing)
		w.position = Vector3(sx * 0.0015, 0.001, -0.002)
	return root


static func roach_model() -> Node3D:
	var root := Node3D.new()
	var shell := _mat(Color(0.28, 0.13, 0.06), 0.25)
	var leg := _mat(Color(0.2, 0.1, 0.05), 0.5)
	_blob(root, Vector3(0, 0.004, 0.003), Vector3(0.012, 0.006, 0.03), shell)
	_blob(root, Vector3(0, 0.004, -0.014), Vector3(0.009, 0.005, 0.008), _mat(Color(0.35, 0.22, 0.12), 0.35))
	for sx: float in [-1.0, 1.0]:
		_stick(root, Vector3(sx * 0.002, 0.005, -0.018), Vector3(sx * 0.012, 0.008, -0.045), 0.0004, leg)
		for z: float in [-0.008, 0.0, 0.01]:
			_stick(root, Vector3(sx * 0.004, 0.003, z), Vector3(sx * 0.013, 0.0, z + 0.006 + z * 0.4), 0.0006, leg)
	return root


static func duck_model(duckling := false) -> Node3D:
	var root := Node3D.new()
	if duckling:
		var down := _mat(Color(0.55, 0.45, 0.22), 0.9)
		_blob(root, Vector3(0, 0.04, 0.0), Vector3(0.09, 0.07, 0.13), down)
		var hd := Node3D.new()
		hd.name = "Head"
		hd.position = Vector3(0, 0.1, -0.06)
		root.add_child(hd)
		_blob(hd, Vector3.ZERO, Vector3(0.055, 0.055, 0.06), _mat(Color(0.75, 0.62, 0.25), 0.9))
		_blob(hd, Vector3(0, -0.008, -0.04), Vector3(0.022, 0.01, 0.035), _mat(Color(0.25, 0.2, 0.12), 0.5))
		for sx: float in [-1.0, 1.0]:
			_blob(hd, Vector3(sx * 0.024, 0.01, -0.012), Vector3(0.008, 0.008, 0.008), _mat(Color(0.02, 0.02, 0.02), 0.1))
		return root
	# a mallard drake: grey body, brown breast, green head, white collar
	var body := _mat(Color(0.55, 0.55, 0.52), 0.8)
	_blob(root, Vector3(0, 0.08, 0.02), Vector3(0.2, 0.15, 0.42), body)
	_blob(root, Vector3(0, 0.1, -0.14), Vector3(0.18, 0.15, 0.16), _mat(Color(0.38, 0.22, 0.14), 0.7))
	_blob(root, Vector3(0, 0.13, 0.2), Vector3(0.12, 0.08, 0.14), _mat(Color(0.12, 0.12, 0.12), 0.5), Vector3(0.5, 0, 0))
	for sx: float in [-1.0, 1.0]:
		_blob(root, Vector3(sx * 0.07, 0.13, 0.05), Vector3(0.07, 0.07, 0.3), _mat(Color(0.42, 0.38, 0.33), 0.7), Vector3(0.1, 0, 0))
		_blob(root, Vector3(sx * 0.075, 0.12, 0.02), Vector3(0.03, 0.03, 0.08), _mat(Color(0.2, 0.25, 0.75), 0.3))
	var head := Node3D.new()
	head.name = "Head"
	head.position = Vector3(0, 0.24, -0.2)
	root.add_child(head)
	_blob(head, Vector3(0, -0.06, 0.02), Vector3(0.07, 0.11, 0.07), _mat(Color(0.12, 0.3, 0.18), 0.35))
	_blob(head, Vector3(0, -0.11, 0.03), Vector3(0.075, 0.018, 0.075), _mat(Color(0.92, 0.92, 0.9), 0.6))
	_blob(head, Vector3(0, 0.0, 0.0), Vector3(0.085, 0.085, 0.1), _mat(Color(0.08, 0.32, 0.2), 0.25))
	_blob(head, Vector3(0, -0.01, -0.08), Vector3(0.04, 0.018, 0.075), _mat(Color(0.85, 0.75, 0.2), 0.45))
	for sx: float in [-1.0, 1.0]:
		_blob(head, Vector3(sx * 0.036, 0.015, -0.02), Vector3(0.012, 0.012, 0.012), _mat(Color(0.02, 0.02, 0.02), 0.1))
	return root


static func gull_model() -> Node3D:
	var root := Node3D.new()
	var white := _mat(Color(0.93, 0.93, 0.9), 0.7)
	var grey := _mat(Color(0.62, 0.66, 0.7), 0.6, true)
	_blob(root, Vector3(0, 0, 0), Vector3(0.14, 0.13, 0.42), white)
	_blob(root, Vector3(0, 0.07, -0.2), Vector3(0.1, 0.1, 0.12), white)
	_blob(root, Vector3(0, 0.06, -0.29), Vector3(0.022, 0.024, 0.08), _mat(Color(0.95, 0.8, 0.25), 0.4))
	_blob(root, Vector3(0, -0.01, 0.24), Vector3(0.09, 0.03, 0.14), grey)
	for sx: float in [-1.0, 1.0]:
		_blob(root, Vector3(sx * 0.04, 0.09, -0.23), Vector3(0.012, 0.012, 0.012), _mat(Color(0.02, 0.02, 0.02), 0.1))
		var w := _wing(root, "WingR" if sx > 0 else "WingL", sx, 0.62, 0.24, grey)
		w.position = Vector3(sx * 0.05, 0.04, -0.03)
		# black wing tips
		var tip := _blob(w, Vector3(sx * 0.56, 0.0, -0.01), Vector3(0.12, 0.01, 0.08), _mat(Color(0.08, 0.08, 0.08), 0.5))
		tip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return root


static func web_texture() -> ImageTexture:
	var n := 256
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var c := Vector2(n * 0.5, n * 0.5)
	var spokes := 14
	var plot := func(p: Vector2, a: float) -> void:
		var x := int(p.x)
		var y := int(p.y)
		if x >= 0 and y >= 0 and x < n and y < n:
			var old := img.get_pixel(x, y)
			img.set_pixel(x, y, Color(0.9, 0.9, 0.88, maxf(old.a, a)))
	for i in spokes:
		var a := TAU * i / spokes + sin(i * 2.3) * 0.08
		var l := n * 0.48 * (0.8 + 0.2 * sin(i * 1.7))
		for t in int(l):
			plot.call(c + Vector2(cos(a), sin(a)) * t, 0.85)
	# the capture spiral, sagging a little between spokes
	var r := 10.0
	var ang := 0.0
	while r < n * 0.44:
		var p := c + Vector2(cos(ang), sin(ang)) * r * (1.0 - 0.04 * sin(ang * spokes))
		plot.call(p, 0.7)
		ang += 0.6 / r
		r += 0.75 / r * 6.0
	return ImageTexture.create_from_image(img)


# ---------------------------------------------------------------- adding

func add_moth(lamp: Vector3, radius := 0.07) -> void:
	var m := moth_model()
	add_child(m)
	_list.append({"kind": "moth", "node": m, "home": lamp, "r": radius * _rng.randf_range(0.7, 1.3), "w": _rng.randf_range(2.5, 4.5) * (1.0 if _rng.randf() < 0.5 else -1.0), "ph": _rng.randf() * TAU})


func add_flies(centre: Vector3, extent: Vector3, amount := 30) -> void:
	var p := GPUParticles3D.new()
	p.amount = amount
	p.lifetime = 3.0
	p.preprocess = 3.0
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = extent
	pm.gravity = Vector3.ZERO
	pm.initial_velocity_min = 0.0
	pm.initial_velocity_max = 0.02
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 1.5
	pm.turbulence_noise_scale = 0.4
	pm.turbulence_influence_min = 0.4
	pm.turbulence_influence_max = 0.8
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.0025, 0.0025)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.05, 0.04, 0.03)
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	q.material = m
	p.draw_pass_1 = q
	p.position = centre
	p.visibility_aabb = AABB(-extent * 3.0, extent * 6.0)
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)


## A web across a corner at `pos`, facing `normal`, with its spider.
func add_web(pos: Vector3, normal: Vector3, size := 0.12) -> void:
	var web := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	web.mesh = q
	var m := StandardMaterial3D.new()
	m.albedo_texture = web_texture()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(1, 1, 1, 0.55)
	web.material_override = m
	web.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(web)
	web.global_transform = Transform3D(Basis.looking_at(-normal, Vector3.UP if absf(normal.y) < 0.9 else Vector3.FORWARD), pos)
	var sp := Node3D.new()
	add_child(sp)
	sp.position = pos + normal * 0.002
	var body := _mat(Color(0.12, 0.09, 0.06), 0.4)
	_blob(sp, Vector3.ZERO, Vector3(0.007, 0.007, 0.009), body)
	_blob(sp, Vector3(0, 0.0, -0.007), Vector3(0.004, 0.004, 0.005), body)
	for i in 8:
		var a := PI * (i % 4) / 3.0 - PI * 0.5
		var sx := 1.0 if i < 4 else -1.0
		var tip := Vector3(sx * 0.012, 0.0, sin(a) * 0.012)
		_stick(sp, Vector3.ZERO, tip + Vector3(0, 0.003, 0), 0.0004, body)
	sp.look_at(sp.position + normal, Vector3.UP if absf(normal.y) < 0.9 else Vector3.FORWARD)
	_list.append({"kind": "spider", "node": sp, "home": sp.position, "ph": _rng.randf() * 10.0})


## A cockroach crawling to and fro along `path` (on a wall), with pauses.
func add_roach(path: Array, wall_normal: Vector3) -> void:
	var r := roach_model()
	add_child(r)
	_list.append({"kind": "roach", "node": r, "path": path, "n": wall_normal, "d": _rng.randf() * 0.3, "dir": 1.0, "wait": 0.0, "speed": 0.06})


## A brown rat on a ledge; when the boat comes near it drops in and swims
## across `path` ahead of the boat, pushing a bow wave.
func add_rat(pos: Vector3, yaw: float, path: Array, trigger: Vector3, trigger_r: float) -> void:
	var n := Critters.mouse_model(41)
	n.scale = Vector3.ONE * 2.6
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var m := (mi as MeshInstance3D).material_override as StandardMaterial3D
		if m and m.albedo_color.r < 0.5:
			var m2 := m.duplicate() as StandardMaterial3D
			m2.albedo_color = Color(0.24, 0.2, 0.16)
			(mi as MeshInstance3D).material_override = m2
	add_child(n)
	_list.append({"kind": "rat", "node": n, "home": pos, "yaw": yaw, "path": [pos] + path, "trigger": trigger, "r": trigger_r, "state": "idle", "dist": 0.0, "ph": _rng.randf() * 10.0})


## A duck swimming round a loop; ducklings follow the leader.
func add_duck(loop: Array, duckling_of := -1, offset := 0.0) -> int:
	var d := duck_model(duckling_of >= 0)
	add_child(d)
	_list.append({"kind": "duck", "node": d, "loop": loop, "u": offset, "speed": 0.12, "leader": duckling_of, "flee": 0.0, "ph": _rng.randf() * 10.0, "quack": _rng.randf_range(3.0, 9.0), "prev": Vector3.ZERO})
	if duckling_of >= 0:
		d.position = (_list[duckling_of].node as Node3D).position + Vector3(0.3 + offset, 0, 0)
	else:
		d.position = _loop_point(loop, offset)
	return _list.size() - 1


## A gull perched at `perch`; it swoops over the boat once it passes within
## `trigger_x` (along x) and then flies off towards `away`.
func add_gull(perch: Vector3, yaw: float, away: Vector3, trigger_x := 3.0) -> void:
	var g := gull_model()
	add_child(g)
	_list.append({"kind": "gull", "node": g, "home": perch, "yaw": yaw, "away": away, "tx": trigger_x, "state": "perched", "t": 0.0, "ph": _rng.randf() * 10.0, "hit": false, "from": perch, "dip": Vector3.ZERO})


func reset() -> void:
	for c: Dictionary in _list:
		var n: Node3D = c.node
		n.visible = true
		match c.kind:
			"rat":
				c.state = "idle"
				c.dist = 0.0
				n.position = c.home
				n.rotation = Vector3(0, c.yaw, 0)
			"gull":
				c.state = "perched"
				c.t = 0.0
				c.hit = false
				n.position = c.home
				n.rotation = Vector3(0, c.yaw, 0)
				_fold(n, true)
			"duck":
				c.flee = 0.0
	for r: Dictionary in _ripples:
		(r.node as Node3D).queue_free()
	_ripples.clear()


# ---------------------------------------------------------------- update

func _physics_process(dt: float) -> void:
	_t += dt
	var bp := ctl.pos if ctl else Vector3(0, -100, 0)
	var floating := ctl != null and ctl.state == "float"
	for c: Dictionary in _list:
		match c.kind:
			"moth":
				_moth(c, dt)
			"spider":
				var sp: Node3D = c.node
				sp.position = c.home + Vector3(0, sin(_t * 0.7 + c.ph) * 0.0015, 0)
			"roach":
				_roach(c, dt)
			"rat":
				_rat(c, dt, bp, floating)
			"duck":
				_duck(c, dt, bp, floating)
			"gull":
				_gull(c, dt, bp, floating)
	_fish(dt, bp, floating)


func _moth(c: Dictionary, _dt: float) -> void:
	var n: Node3D = c.node
	var a: float = _t * c.w + c.ph
	var r: float = c.r * (1.0 + 0.3 * sin(_t * 3.1 + c.ph))
	var p: Vector3 = c.home + Vector3(cos(a) * r, sin(a * 1.7) * r * 0.5 - 0.01, sin(a) * r)
	var dir := (p - n.position)
	n.position = p
	if dir.length() > 1e-5:
		Critters._face(n, dir, Vector3.UP)
	var flap := sin(_t * 55.0 + c.ph)
	(n.get_node("WingL") as Node3D).rotation.z = flap * 1.0
	(n.get_node("WingR") as Node3D).rotation.z = -flap * 1.0


func _roach(c: Dictionary, dt: float) -> void:
	var n: Node3D = c.node
	var pts: Array = c.path
	var total := 0.0
	for i in pts.size() - 1:
		total += (pts[i] as Vector3).distance_to(pts[i + 1])
	if c.wait > 0.0:
		c.wait -= dt
		# feeling about with its antennae: a little jiggle on the spot
		n.position += (n.basis.x * sin(_t * 30.0) * 0.0002)
		return
	c.d += c.speed * c.dir * dt * (0.6 + 0.8 * absf(sin(_t * 2.0 + c.d * 20.0)))
	if c.d > total or c.d < 0.0:
		c.dir = -c.dir
		c.d = clampf(c.d, 0.0, total)
	if _rng.randf() < dt * 0.4:
		c.wait = _rng.randf_range(0.5, 2.0)
	var d: float = c.d
	for i in pts.size() - 1:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var l := a.distance_to(b)
		if d <= l or i == pts.size() - 2:
			n.position = a.lerp(b, clampf(d / maxf(l, 1e-4), 0.0, 1.0))
			var fwd: Vector3 = (b - a).normalized() * c.dir
			var up: Vector3 = c.n
			n.basis = Basis.looking_at(fwd, up)
			return
		d -= l


func _rat(c: Dictionary, dt: float, bp: Vector3, floating: bool) -> void:
	var n: Node3D = c.node
	if c.state == "idle":
		var h := n.get_node("Head") as Node3D
		h.rotation = Vector3(sin(_t * 2.0 + c.ph) * 0.1, sin(_t * 0.8 + c.ph) * 0.4, 0)
		if bp.distance_to(c.trigger) < c.r:
			c.state = "swim"
			if audio:
				audio.sfx_at("sfx_squeak", n.global_position, -4.0)
				audio.sfx_at("sfx_splash_small", n.global_position, -10.0)
		return
	if c.state == "gone":
		return
	c.dist += 0.16 * dt
	var pts: Array = c.path
	var d: float = c.dist
	for i in pts.size() - 1:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var l := a.distance_to(b)
		if d <= l:
			var p := a.lerp(b, d / maxf(l, 1e-4))
			var dir := (b - a).normalized()
			n.position = p + Vector3(0, sin(_t * 9.0) * 0.002, 0)
			Critters._face(n, Vector3(dir.x, 0, dir.z), Vector3.UP)
			# its bow wave: pushes the boat away, rocks it
			if floating:
				var off := Vector3(bp.x - p.x, 0, bp.z - p.z)
				var dist := off.length()
				if dist < 0.35 and dist > 0.001:
					ctl.ext_accel += off / dist * 0.9 * (1.0 - dist / 0.35)
					ctl.heel_v += sin(_t * 12.0) * 0.6 * dt * 10.0 * (1.0 - dist / 0.35)
			return
		d -= l
	c.state = "gone"
	n.visible = false


func _loop_point(loop: Array, u: float) -> Vector3:
	var n := loop.size()
	var total := 0.0
	for i in n:
		total += (loop[i] as Vector3).distance_to(loop[(i + 1) % n])
	var d := fposmod(u, total)
	for i in n:
		var a: Vector3 = loop[i]
		var b: Vector3 = loop[(i + 1) % n]
		var l := a.distance_to(b)
		if d <= l:
			return a.lerp(b, d / maxf(l, 1e-4))
		d -= l
	return loop[0]


func _duck(c: Dictionary, dt: float, bp: Vector3, floating: bool) -> void:
	var n: Node3D = c.node
	var p: Vector3
	if c.leader >= 0:
		# ducklings: string along behind mum
		var lead: Dictionary = _list[c.leader]
		var lp: Vector3 = (lead.node as Node3D).position
		var want: Vector3 = lp + (lead.node as Node3D).basis.z * (0.35 + c.u)
		want += (lead.node as Node3D).basis.x * sin(_t * 0.9 + c.ph) * 0.12
		p = n.position.lerp(want, 1.0 - exp(-dt * 2.5))
	else:
		var near := Vector2(bp.x - n.position.x, bp.z - n.position.z).length() < 1.0
		if near and floating:
			c.flee = 2.0
		c.flee = maxf(c.flee - dt, 0.0)
		c.u += c.speed * (1.0 + c.flee * 1.2) * dt
		p = _loop_point(c.loop, c.u)
	var vel: Vector3 = (p - n.position) / maxf(dt, 1e-4)
	if vel.length() > 2.0:
		vel = Vector3.ZERO       # first frame, or a reset: it was put there, not swimming
	n.position = Vector3(p.x, p.y + sin(_t * 2.0 + c.ph) * 0.006, p.z)
	if vel.length() > 0.02:
		var cur := -n.basis.z
		var want_dir := Vector3(vel.x, 0, vel.z).normalized()
		Critters._face(n, cur.lerp(want_dir, 1.0 - exp(-dt * 3.0)), Vector3.UP)
	var head := n.get_node_or_null("Head") as Node3D
	if head:
		head.rotation = Vector3(sin(_t * 1.3 + c.ph) * 0.15, sin(_t * 0.6 + c.ph) * 0.3, 0)
	c.quack -= dt
	if c.quack <= 0.0:
		c.quack = _rng.randf_range(5.0, 12.0)
		if audio and c.leader < 0 and bp.distance_to(n.position) < 6.0:
			audio.sfx_at("sfx_quack", n.global_position, -6.0)
	if not floating:
		return
	# the wake: a V of water spreading behind the duck pushes the boat
	var off := Vector3(bp.x - p.x, 0, bp.z - p.z)
	var dist := off.length()
	var size := 0.18 if c.leader < 0 else 0.07
	var reach := size * 4.0 + vel.length() * 1.5
	if dist < reach and dist > 0.001:
		var k := (1.0 - dist / reach)
		ctl.ext_accel += off / dist * k * (0.25 + vel.length() * 1.6) * (1.0 if c.leader < 0 else 0.4)
		ctl.heel_v += sin(_t * 7.0 + c.ph) * k * 0.6 * dt * 10.0
	# bumping into a duck
	if dist < size + BoatController.R and dist > 0.001:
		var nrm := off / dist
		var into := -ctl.vel.dot(nrm) + vel.dot(nrm)
		if into > 0.0:
			ctl.impulse(nrm * into * 1.2, nrm.x * 2.0)
			ctl.pos += nrm * (size + BoatController.R - dist)
			if c.leader < 0:
				c.flee = 2.5
				if audio:
					audio.sfx_at("sfx_quack", n.global_position, -2.0)


func _fold(n: Node3D, folded: bool) -> void:
	for w: String in ["WingL", "WingR"]:
		var p := n.get_node(w) as Node3D
		p.scale = Vector3(0.35, 1, 1.0) if folded else Vector3.ONE
		p.rotation = Vector3(0, (0.25 if w == "WingR" else -0.25) if folded else 0.0, 0)


func _gull(c: Dictionary, dt: float, bp: Vector3, floating: bool) -> void:
	var n: Node3D = c.node
	match c.state:
		"perched":
			_fold(n, true)
			n.rotation.y = c.yaw + sin(_t * 0.5 + c.ph) * 0.3
			if floating and absf(bp.x - (c.home as Vector3).x) < c.tx and bp.x < (c.home as Vector3).x + 0.5:
				c.state = "swoop"
				c.t = 0.0
				c.from = n.position
				c.dip = bp + Vector3(ctl.vel.x, 0, ctl.vel.z) * 1.6 + Vector3(0, 0.35, 0)
				if audio:
					audio.sfx_at("sfx_gull", n.global_position, -2.0)
		"swoop":
			c.t += dt / 2.6
			var t: float = c.t
			var a: Vector3 = c.from
			var mid: Vector3 = c.dip
			var b: Vector3 = c.away
			# a quadratic swoop: down over the boat, then up and away
			var p := a.lerp(mid, t * 2.0) if t < 0.5 else mid.lerp(b, (t - 0.5) * 2.0)
			var u := t * 2.0 if t < 0.5 else (t - 0.5) * 2.0
			if t < 0.5:
				p.y = lerpf(a.y, mid.y, 1.0 - pow(1.0 - u, 2.0))
			else:
				p.y = lerpf(mid.y, b.y, u * u)
			var dir := p - n.position
			n.position = p
			_fold(n, false)
			var flap := sin(_t * 14.0) * (0.25 if t > 0.35 and t < 0.65 else 0.8)
			(n.get_node("WingL") as Node3D).rotation = Vector3(0, 0, flap)
			(n.get_node("WingR") as Node3D).rotation = Vector3(0, 0, -flap)
			if dir.length() > 1e-4:
				Critters._face(n, dir, Vector3.UP)
			# the downdraught as it passes low over the boat
			if floating:
				var off := Vector3(bp.x - p.x, 0, bp.z - p.z)
				var h := p.y - bp.y
				if off.length() < 0.7 and h < 0.7:
					var k := (1.0 - off.length() / 0.7) * (1.0 - h / 0.7)
					var push := off.normalized() if off.length() > 0.01 else Vector3(dir.x, 0, dir.z).normalized()
					ctl.ext_accel += push * k * 2.2
					ctl.heel_v += k * 9.0 * dt * (1.0 if push.dot(Vector3(cos(ctl.heading), 0, -sin(ctl.heading))) > 0 else -1.0)
			if t >= 1.0:
				c.state = "gone"
				n.visible = false


## Fish rise now and then ahead of the boat in the canal.
func _fish(dt: float, bp: Vector3, floating: bool) -> void:
	for i in range(_ripples.size() - 1, -1, -1):
		var r: Dictionary = _ripples[i]
		r.t += dt
		var mi: MeshInstance3D = r.node
		var s: float = 0.05 + r.t * 0.35
		mi.scale = Vector3(s, 1, s)
		mi.transparency = clampf(r.t / 1.6, 0.0, 1.0)
		if floating and r.t < 0.6:
			var off := Vector3(bp.x - mi.position.x, 0, bp.z - mi.position.z)
			var d := off.length()
			if absf(d - s * 0.5) < 0.06 and d > 0.001:
				ctl.ext_accel += off / d * 0.5
		if r.t > 1.6:
			mi.queue_free()
			_ripples.remove_at(i)
	if not floating or course == null or ctl.where == null or ctl.where.reach.name != "canal":
		return
	_fish_t -= dt
	if _fish_t > 0.0:
		return
	_fish_t = _rng.randf_range(3.0, 7.0)
	var w := ctl.where
	var p := w.reach.point(w.s + _rng.randf_range(0.4, 1.6), clampf(w.d + _rng.randf_range(-0.5, 0.5), -1.3, 1.3), 0.003)
	if _ripple_mat == null:
		_ripple_mat = StandardMaterial3D.new()
		var g := GradientTexture2D.new()
		g.fill = GradientTexture2D.FILL_RADIAL
		g.fill_from = Vector2(0.5, 0.5)
		g.fill_to = Vector2(1.0, 0.5)
		var gr := Gradient.new()
		gr.offsets = PackedFloat32Array([0.0, 0.7, 0.82, 0.9, 1.0])
		gr.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 0), Color(1, 1, 1, 0.5), Color(1, 1, 1, 0.1), Color(1, 1, 1, 0)])
		g.gradient = gr
		_ripple_mat.albedo_texture = g
		_ripple_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_ripple_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_ripple_mat.albedo_color = Color(0.8, 0.85, 0.9, 0.6)
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(1, 1)
	mi.mesh = pm
	mi.material_override = _ripple_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = p
	add_child(mi)
	_ripples.append({"node": mi, "t": 0.0})
	if audio:
		audio.sfx_at("sfx_splash_small", p, -16.0)
