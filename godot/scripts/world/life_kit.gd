class_name LifeKit
extends Node3D
## Life that moves: fish that leap across the water ahead of the boat, and
## birds wheeling overhead.
##
## Fish give warning: a swirl on the surface where one is about to jump.
## Steer away. If one lands on the boat it knocks it sideways and splashes it
## (wet paper), or capsizes it outright if it was already heeling.

var ch: Chapter1
var fish_reaches: Array = []      # reach names fish live in
var _fish_t := 5.0
var _leaps: Array = []            # [{node, a, b, t, dur, h, warned, landed}]
var _flocks: Array = []           # [{birds: [Node3D], c, r, h, w, ph}]
var _rng := RandomNumberGenerator.new()
var _fish_mesh: Mesh
var _warn_mat: StandardMaterial3D


func setup(chapter: Chapter1, reaches: Array) -> void:
	ch = chapter
	fish_reaches = reaches
	_rng.seed = 909 + chapter.number
	_fish_mesh = _make_fish()
	_warn_mat = StandardMaterial3D.new()
	_warn_mat.albedo_texture = _ring_tex()
	_warn_mat.albedo_color = Color(1, 1, 1, 0.9)
	_warn_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_warn_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED


## The boil a fish makes just under the surface: a dark swirl inside a
## bright broken ring of disturbed water.
static func _ring_tex() -> ImageTexture:
	var n := 64
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var v := Vector2(x + 0.5 - n * 0.5, y + 0.5 - n * 0.5) / (n * 0.5)
			var r := v.length()
			var a := atan2(v.y, v.x)
			var ring := exp(-pow((r - 0.78) / 0.09, 2.0)) * (0.6 + 0.4 * sin(a * 5.0 + r * 9.0))
			var swirl := exp(-pow(r / 0.55, 2.0)) * (0.55 + 0.25 * sin(a * 3.0 - r * 14.0))
			var c := Color(0.07, 0.1, 0.1, swirl * 0.8).blend(Color(0.95, 0.97, 0.97, clampf(ring, 0.0, 1.0)))
			img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)


## A trout-sized fish: a lofted spindle, dark olive back, silver belly, a
## forked tail.
func _make_fish() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var L := 0.46
	var R := 0.058
	var rings: Array = []
	var n := 14
	var stations := 18
	var head_z := L * 0.5
	# the body: a slim tail stock, the deepest point past the middle, a
	# rounded head (z runs tail -> head)
	var radius := func(t: float) -> float:
		if t > 0.6:
			var u := (t - 0.6) / 0.4
			return R * sqrt(maxf(1.0 - u * u * 0.92, 0.0))
		return R * (0.2 + 0.8 * smoothstep(0.0, 0.6, t))
	for i in stations + 1:
		var t := float(i) / stations
		var z := lerpf(-L * 0.5, head_z, t)
		var r: float = radius.call(t)
		var ring: Array = []
		for k in n:
			var a := TAU * k / n
			ring.append(Vector3(cos(a) * r * 0.52, sin(a) * r, z))
		rings.append(ring)
	var body_col := func(v: Vector3, t: float) -> Color:
		var up := clampf(v.y / (R * 0.8), -1.0, 1.0)
		var col := Color(0.94, 0.95, 0.95).lerp(Color(0.16, 0.3, 0.28), smoothstep(0.05, 0.7, up))
		# the pink stripe along the flank and dark spots on the back
		col = col.lerp(Color(0.95, 0.55, 0.5), exp(-pow((up - 0.12) / 0.12, 2.0)) * 0.5)
		if up > 0.45 and fmod(v.z * 97.0 + v.x * 51.0, 1.0) < 0.2:
			col = col.darkened(0.45)
		# the mouth: a dark line across the snout, just under the middle
		if t > 0.93 and up > -0.45 and up < -0.15:
			col = Color(0.08, 0.06, 0.06)
		# gill cover edge
		if absf(t - 0.8) < 0.012:
			col = col.darkened(0.3)
		return col
	for i in stations:
		var t0 := float(i) / stations
		var t1 := float(i + 1) / stations
		for k in n:
			var a: Vector3 = rings[i][k]
			var b: Vector3 = rings[i][(k + 1) % n]
			var c: Vector3 = rings[i + 1][(k + 1) % n]
			var d: Vector3 = rings[i + 1][k]
			for pr: Array in [[a, t0], [c, t1], [b, t0], [a, t0], [d, t1], [c, t1]]:
				st.set_color(body_col.call(pr[0], pr[1]))
				st.add_vertex(pr[0])
	# close the snout
	var tip := Vector3(0, -R * 0.15, head_z + 0.012)
	var last: Array = rings[stations]
	for k in n:
		for v: Vector3 in [last[k], last[(k + 1) % n], tip]:
			st.set_color(Color(0.3, 0.38, 0.36) if v.y > -R * 0.1 else Color(0.85, 0.85, 0.85))
			st.add_vertex(v)
	# the tail: a forked fin with two lobes
	var tz := -L * 0.5 + 0.005
	var tail := [Vector3(0, 0.014, tz), Vector3(0, 0.085, tz - 0.13), Vector3(0, 0.05, tz - 0.12), Vector3(0, 0.0, tz - 0.07),
		Vector3(0, -0.05, tz - 0.12), Vector3(0, -0.085, tz - 0.13), Vector3(0, -0.014, tz)]
	var tc := Vector3(0, 0, tz)
	for k in tail.size() - 1:
		for v: Vector3 in [tc, tail[k], tail[k + 1]]:
			st.set_color(Color(0.28, 0.36, 0.3).lerp(Color(0.55, 0.6, 0.55), clampf((tz - v.z) / 0.13, 0.0, 1.0)))
			st.add_vertex(v)
	# dorsal, anal and the pectoral fins
	var fin_col := Color(0.25, 0.33, 0.28)
	for tri: Array in [[Vector3(0, R * 0.9, 0.05), Vector3(0, R * 1.9, -0.01), Vector3(0, R * 0.7, -0.06)],
			[Vector3(0, -R * 0.55, -0.1), Vector3(0, -R * 1.3, -0.14), Vector3(0, -R * 0.4, -0.15)],
			[Vector3(R * 0.45, -R * 0.4, 0.12), Vector3(R * 1.2, -R * 0.9, 0.06), Vector3(R * 0.45, -R * 0.55, 0.08)],
			[Vector3(-R * 0.45, -R * 0.4, 0.12), Vector3(-R * 1.2, -R * 0.9, 0.06), Vector3(-R * 0.45, -R * 0.55, 0.08)]]:
		for v: Vector3 in tri:
			st.set_color(fin_col)
			st.add_vertex(v)
	# eyes: a gold iris with a black pupil, standing just proud of the head
	var ez := head_z - 0.045
	var ey := R * 0.22
	var ex: float = float(radius.call(0.86)) * 0.52 * cos(asin(clampf(ey / float(radius.call(0.86)), -1.0, 1.0))) + 0.002
	for side: float in [-1.0, 1.0]:
		for disc: Array in [[0.0125, 0.0, Color(0.85, 0.7, 0.25)], [0.0075, 0.0015, Color(0.02, 0.02, 0.02)]]:
			var rad: float = disc[0]
			var c := Vector3(side * (ex + float(disc[1])), ey, ez)
			var m := 12
			for k in m:
				var a0 := TAU * k / m
				var a1 := TAU * (k + 1) / m
				var p0 := c + Vector3(0, sin(a0) * rad, cos(a0) * rad)
				var p1 := c + Vector3(0, sin(a1) * rad, cos(a1) * rad)
				for v: Vector3 in ([c, p0, p1] if side > 0.0 else [c, p1, p0]):
					st.set_color(disc[2])
					st.add_vertex(v)
	st.generate_normals()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.metallic = 0.55
	mat.roughness = 0.2
	mat.rim_enabled = true
	mat.rim = 0.5
	mat.emission_enabled = true
	mat.emission = Color(0.1, 0.11, 0.11)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mesh := st.commit()
	mesh.surface_set_material(0, mat)
	return mesh


## Birds wheeling in a circle round c, radius r, at height h.
func add_flock(c: Vector3, r: float, h: float, count := 5) -> void:
	var birds: Array = []
	for i in count:
		var g := AnimalKit.gull()
		add_child(g)
		birds.append(g)
	_flocks.append({"birds": birds, "c": c, "r": r, "h": h, "w": _rng.randf_range(0.12, 0.2) * (1.0 if _rng.randf() < 0.5 else -1.0), "ph": _rng.randf() * TAU})


func _physics_process(dt: float) -> void:
	if ch == null:
		return
	var t := Time.get_ticks_msec() / 1000.0
	for f: Dictionary in _flocks:
		var birds: Array = f.birds
		for i in birds.size():
			var g: Node3D = birds[i]
			var a: float = f.ph + t * float(f.w) + i * 0.55
			var rr: float = float(f.r) * (1.0 + 0.15 * sin(t * 0.3 + i))
			var c: Vector3 = f.c
			var p := c + Vector3(cos(a) * rr, float(f.h) + sin(t * 0.7 + i * 1.3) * 1.2, sin(a) * rr)
			var tang := Vector3(-sin(a), 0, cos(a)) * signf(float(f.w))
			g.position = p
			g.look_at(p + tang, Vector3.UP)
			g.rotate_object_local(Vector3.FORWARD, -0.35 * signf(float(f.w)))
			var flap := sin(t * 7.0 + i * 2.1) * 0.6 if fmod(t + i * 1.7, 5.0) < 2.0 else 0.05
			var wl := g.get_node_or_null("WingL") as Node3D
			var wr := g.get_node_or_null("WingR") as Node3D
			if wl and wr:
				wl.rotation.z = flap
				wr.rotation.z = -flap
	_step_fish(dt)


func _step_fish(dt: float) -> void:
	for i in range(_leaps.size() - 1, -1, -1):
		var l: Dictionary = _leaps[i]
		l.t += dt
		var warn: MeshInstance3D = l.warn
		var fish: MeshInstance3D = l.node
		var a: Vector3 = l.a
		var b: Vector3 = l.b
		if l.t < 0.0:
			# the swirl before the leap
			warn.visible = true
			var k: float = 1.0 + float(l.t) / 1.3
			warn.scale = Vector3.ONE * (0.6 + 0.6 * k)
			warn.rotation.y += dt * 4.0
			continue
		if not l.jumped:
			l.jumped = true
			warn.visible = false
			fish.visible = true
			_splash(a)
			if ch.audio:
				ch.audio.sfx_at("sfx_splash_small", a, -2.0)
		var u: float = l.t / float(l.dur)
		if u >= 1.0:
			if not l.landed:
				l.landed = true
				fish.visible = false
				_splash(b)
				if ch.audio:
					ch.audio.sfx_at("sfx_splash_small", b, -4.0)
				# did it land on the boat?
				var bp := ch.ctl.pos
				if Vector2(bp.x - b.x, bp.z - b.z).length() < 0.26 and ch.state == "play" and not ch.ctl.invulnerable:
					var push := Vector3(b.x - a.x, 0, b.z - a.z).normalized()
					ch.ctl.vel += push * 0.35
					ch.ctl.wet = minf(ch.ctl.wet + 0.15, 0.97)
					ch.cam.shake = maxf(ch.cam.shake, 0.4)
					ch.hud.say("SPLASH — a fish lands right on the boat!", 2.0)
			if l.t > float(l.dur) + 0.3:
				fish.queue_free()
				warn.queue_free()
				_leaps.remove_at(i)
			continue
		var p := a.lerp(b, u) + Vector3(0, sin(PI * u) * float(l.h), 0)
		var v := (b - a) / float(l.dur) + Vector3(0, cos(PI * u) * PI * float(l.h) / float(l.dur), 0)
		fish.position = p
		if v.length() > 0.01:
			fish.look_at(p + v, Vector3.UP)
			fish.rotate_object_local(Vector3.UP, PI)
		fish.rotate_object_local(Vector3.FORWARD, sin(float(l.t) * 30.0) * 0.15)
	if ch.state != "play" or ch.ctl.where == null:
		return
	var w := ch.ctl.where
	if not fish_reaches.has(w.reach.name) or w.reach.drop and w.s > w.reach.length - 2.0:
		return
	_fish_t -= dt
	if _fish_t > 0.0:
		return
	_fish_t = _rng.randf_range(4.0, 9.0)
	var r := w.reach
	var hw := r.hw(w.s)
	var ahead := _rng.randf_range(1.6, 3.2)
	if w.s + ahead > r.length - 0.5:
		return
	# across the boat's path: from one side, landing near the line it's on
	var side := -1.0 if _rng.randf() < 0.5 else 1.0
	var d_land := clampf(w.d + _rng.randf_range(-0.25, 0.25), -hw * 0.9, hw * 0.9)
	var span := minf(_rng.randf_range(0.7, 1.05), hw * 1.7)
	var a := r.point(w.s + ahead, clampf(d_land - side * span, -hw, hw), 0.0)
	var b := r.point(w.s + ahead + _rng.randf_range(-0.3, 0.3), d_land, 0.0)
	var fish := MeshInstance3D.new()
	fish.mesh = _fish_mesh
	fish.visible = false
	add_child(fish)
	var warn := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.85, 0.85)
	q.orientation = PlaneMesh.FACE_Y
	warn.mesh = q
	warn.material_override = _warn_mat
	warn.position = a + Vector3(0, 0.012, 0)
	add_child(warn)
	warn.add_child(_boil())
	_leaps.append({"node": fish, "warn": warn, "a": a, "b": b, "t": -1.3, "dur": 1.15, "h": _rng.randf_range(0.5, 0.7),
		"jumped": false, "landed": false})


func reset() -> void:
	for l: Dictionary in _leaps:
		(l.node as Node3D).queue_free()
		(l.warn as Node3D).queue_free()
	_leaps.clear()
	_fish_t = 5.0


## A burst of white water where a fish breaks the surface.
func _splash(p: Vector3) -> void:
	var sp := GPUParticles3D.new()
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	pm.emission_ring_axis = Vector3.UP
	pm.emission_ring_radius = 0.06
	pm.emission_ring_inner_radius = 0.02
	pm.emission_ring_height = 0.0
	pm.direction = Vector3.UP
	pm.spread = 30.0
	pm.initial_velocity_min = 0.8
	pm.initial_velocity_max = 1.6
	pm.gravity = Vector3(0, -6.0, 0)
	pm.scale_min = 0.6
	pm.scale_max = 1.3
	sp.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.035, 0.035)
	var m := StandardMaterial3D.new()
	m.albedo_texture = Props.round_tex()
	m.albedo_color = Color(1, 1, 1, 0.85)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	q.material = m
	sp.draw_pass_1 = q
	sp.amount = 40
	sp.lifetime = 0.7
	sp.one_shot = true
	sp.explosiveness = 0.9
	sp.position = p + Vector3(0, 0.01, 0)
	add_child(sp)
	sp.emitting = true
	get_tree().create_timer(1.2).timeout.connect(sp.queue_free)


## The boil over a fish about to jump: white droplets popping up off the
## swirl, easy to see from down at the water.
func _boil() -> GPUParticles3D:
	var sp := GPUParticles3D.new()
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.16
	pm.direction = Vector3.UP
	pm.spread = 25.0
	pm.initial_velocity_min = 0.35
	pm.initial_velocity_max = 0.75
	pm.gravity = Vector3(0, -5.0, 0)
	pm.scale_min = 0.6
	pm.scale_max = 1.2
	sp.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.03, 0.03)
	var m := StandardMaterial3D.new()
	m.albedo_texture = Props.round_tex()
	m.albedo_color = Color(1, 1, 1, 0.9)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	q.material = m
	sp.draw_pass_1 = q
	sp.amount = 36
	sp.lifetime = 0.45
	sp.local_coords = true
	sp.emitting = true
	return sp
