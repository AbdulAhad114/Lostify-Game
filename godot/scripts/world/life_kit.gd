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
	var L := 0.26
	var rings: Array = []
	var n := 10
	for i in 13:
		var t := float(i) / 12.0
		var z := lerpf(-L * 0.5, L * 0.5, t)
		var r := 0.032 * pow(sin(PI * clampf(t * 1.05, 0.0, 1.0)), 0.8) + 0.002
		var ring: Array = []
		for k in n:
			var a := TAU * k / n
			ring.append(Vector3(cos(a) * r * 0.55, sin(a) * r, z))
		rings.append(ring)
	for i in 12:
		for k in n:
			var a: Vector3 = rings[i][k]
			var b: Vector3 = rings[i][(k + 1) % n]
			var c: Vector3 = rings[i + 1][(k + 1) % n]
			var d: Vector3 = rings[i + 1][k]
			for v: Vector3 in [a, c, b, a, d, c]:
				var up := clampf(v.y / 0.03, -1.0, 1.0)
				st.set_color(Color(0.78, 0.8, 0.78).lerp(Color(0.24, 0.27, 0.16), smoothstep(-0.1, 0.6, up)))
				st.add_vertex(v)
	# the tail
	var tz := -L * 0.5
	for tri: Array in [[Vector3(0, 0, tz), Vector3(0, 0.035, tz - 0.05), Vector3(0, 0.005, tz - 0.035)],
			[Vector3(0, 0, tz), Vector3(0, -0.005, tz - 0.035), Vector3(0, -0.035, tz - 0.05)]]:
		for v: Vector3 in tri:
			st.set_color(Color(0.3, 0.32, 0.22))
			st.add_vertex(v)
	st.generate_normals()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.metallic = 0.45
	m.roughness = 0.25
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mesh := st.commit()
	mesh.surface_set_material(0, m)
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
			if ch.audio:
				ch.audio.sfx_at("sfx_splash_small", a, -6.0)
		var u: float = l.t / float(l.dur)
		if u >= 1.0:
			if not l.landed:
				l.landed = true
				fish.visible = false
				if ch.audio:
					ch.audio.sfx_at("sfx_splash_small", b, -4.0)
				# did it land on the boat?
				var bp := ch.ctl.pos
				if Vector2(bp.x - b.x, bp.z - b.z).length() < 0.2 and ch.state == "play" and not ch.ctl.invulnerable:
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
	var span := minf(_rng.randf_range(0.5, 0.9), hw * 1.6)
	var a := r.point(w.s + ahead, clampf(d_land - side * span, -hw, hw), 0.0)
	var b := r.point(w.s + ahead + _rng.randf_range(-0.3, 0.3), d_land, 0.0)
	var fish := MeshInstance3D.new()
	fish.mesh = _fish_mesh
	fish.visible = false
	add_child(fish)
	var warn := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.6, 0.6)
	q.orientation = PlaneMesh.FACE_Y
	warn.mesh = q
	warn.material_override = _warn_mat
	warn.position = a + Vector3(0, 0.012, 0)
	add_child(warn)
	_leaps.append({"node": fish, "warn": warn, "a": a, "b": b, "t": -1.3, "dur": 0.85, "h": _rng.randf_range(0.25, 0.4),
		"jumped": false, "landed": false})


func reset() -> void:
	for l: Dictionary in _leaps:
		(l.node as Node3D).queue_free()
		(l.warn as Node3D).queue_free()
	_leaps.clear()
	_fish_t = 5.0
