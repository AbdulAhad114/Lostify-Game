class_name Tsunami
extends Node3D
## A wall of water that sweeps down one branch of a split: a flash flood down
## a mountain chute, a calving wave funnelled into a crack in the ice. Take
## that branch and it comes for you from behind: paddle hard and get out of
## the far end before it catches you, or be swamped and sink. On the other
## branch it only rocks you.
##
## The chapter sets it up and calls step() every physics frame.

signal swamped

var ch: Chapter1
var reach_idx := 0
var branch: Callable               # (where: WaterCourse.Where) -> bool: in the risky branch?
var trigger_s := 0.0               # it starts once the boat is in the branch past here
var end_s := 0.0                   # and is spent past here
var speed := 1.0
var d_center := 0.0              # across the reach: the branch it runs down
var gap := 8.0                     # how far behind the boat it starts
var height := 0.4
var width := 4.0
var warn := ""
var state := "idle"                # idle, coming, spent
var s := 0.0
var _mesh: MeshInstance3D
var _roar: AudioStreamPlayer3D
var _spray: GPUParticles3D
var _passed := false


func setup(chapter: Chapter1, idx: int, in_branch: Callable, s_trigger: float, s_end: float, wave_speed: float, wave_height: float, wave_width: float, warning: String) -> void:
	ch = chapter
	reach_idx = idx
	branch = in_branch
	trigger_s = s_trigger
	end_s = s_end
	speed = wave_speed
	height = wave_height
	width = wave_width
	warn = warning
	_mesh = MeshInstance3D.new()
	_mesh.mesh = _wave_mesh()
	_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_mesh)
	_spray = _make_spray()
	add_child(_spray)
	_roar = AudioStreamPlayer3D.new()
	var st := ch.audio.stream("amb_waterfall") if ch.audio else null
	if st:
		var lp := st.duplicate() as AudioStream
		if lp is AudioStreamOggVorbis:
			(lp as AudioStreamOggVorbis).loop = true
		_roar.stream = lp
	_roar.unit_size = 6.0
	_roar.max_distance = 60.0
	_roar.bus = "SFX"
	add_child(_roar)
	reset()


func reset() -> void:
	state = "idle"
	_passed = false
	visible = false
	if _roar:
		_roar.stop()
	if _spray:
		_spray.emitting = false


## The wave: steep in front, a long back, foam along the crest.
func _wave_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nx := 28
	var nz := 30
	var z0 := -height * 9.0        # the long back
	var z1 := height * 1.6         # the steep face
	var pts: Array = []
	for i in nz + 1:
		var row: Array = []
		var z := lerpf(z0, z1, float(i) / nz)
		for j in nx + 1:
			var u := float(j) / nx
			var x := (u - 0.5) * width
			var edge := smoothstep(0.0, 0.12, u) * smoothstep(1.0, 0.88, u)
			var h := 0.0
			if z < 0.0:
				h = exp(-pow(z / (height * 4.0), 2.0))
			else:
				h = exp(-pow(z / (height * 0.9), 2.0))
			var wob := 0.08 * sin(x * 3.1 + z * 1.7) + 0.05 * sin(x * 7.3)
			var y := height * h * edge * (1.0 + wob) - 0.01
			# the lip leans forward over the face
			var zz := z + height * 0.5 * h * h * edge
			row.append(Vector3(x, y, zz))
		pts.append(row)
	for i in nz:
		for j in nx:
			var q := [pts[i][j], pts[i][j + 1], pts[i + 1][j + 1], pts[i + 1][j]]
			for v: Vector3 in [q[0], q[2], q[1], q[0], q[3], q[2]]:
				var crest := smoothstep(0.55, 0.95, v.y / maxf(height, 0.001))
				var face := smoothstep(0.0, height * 1.2, v.z) * 0.6
				var foam := clampf(crest + face, 0.0, 1.0)
				st.set_color(Color(0.16, 0.32, 0.34).lerp(Color(0.92, 0.95, 0.95), foam))
				st.add_vertex(v)
	st.generate_normals()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.08
	m.metallic_specular = 0.8
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(1, 1, 1, 0.93)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.rim_enabled = true
	m.rim = 0.3
	var mesh := st.commit()
	mesh.surface_set_material(0, m)
	return mesh


func _make_spray() -> GPUParticles3D:
	var p := GPUParticles3D.new()
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(width * 0.45, height * 0.1, height * 0.3)
	pm.direction = Vector3(0, 1, 1)
	pm.spread = 35.0
	pm.initial_velocity_min = height * 1.2
	pm.initial_velocity_max = height * 2.6
	pm.gravity = Vector3(0, -6.0, 0)
	pm.scale_min = 0.5
	pm.scale_max = 1.5
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(height * 0.1, height * 0.1)
	var m := StandardMaterial3D.new()
	m.albedo_texture = Props.round_tex()
	m.albedo_color = Color(1, 1, 1, 0.7)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	q.material = m
	p.draw_pass_1 = q
	p.amount = 260
	p.lifetime = 1.2
	p.position = Vector3(0, height, height * 0.6)
	p.emitting = false
	p.local_coords = false
	return p


func step(dt: float) -> void:
	var w := ch.ctl.where if ch.ctl else null
	if w == null:
		return
	var r: WaterCourse.Reach = ch.course.reaches[reach_idx]
	match state:
		"idle":
			if ch.state == "play" and w.idx == reach_idx and w.s > trigger_s and branch.call(w):
				state = "coming"
				s = w.s - gap
				visible = true
				_spray.emitting = true
				if _roar.stream:
					_roar.play()
				ch.hud.say(warn, 4.0)
				ch.cam.shake = maxf(ch.cam.shake, 0.35)
				if OS.has_feature("mobile"):
					Input.vibrate_handheld(200)
		"coming":
			s += speed * dt
			var p := r.point(s, d_center, 0.0)
			global_transform = Transform3D(Basis(Vector3.UP, atan2(r.dir.x, r.dir.y)), p)
			# the ground shakes as it comes
			var bd := s - w.s if w.idx == reach_idx else -99.0
			if bd > -6.0 and bd < 0.0:
				ch.cam.shake = maxf(ch.cam.shake, 0.25 * (1.0 + bd / 6.0))
			if not _passed and w.idx == reach_idx and s >= w.s:
				_passed = true
				if branch.call(w) and ch.state == "play" and not ch.ctl.invulnerable:
					ch.hud.say("The wave breaks right over me…", 3.0)
					ch.audio.sfx("sfx_splash_big", 2.0)
					ch.ctl.wet = 1.0
					swamped.emit()
				else:
					# it only rocks the boat out here
					ch.ctl.wet = minf(ch.ctl.wet + 0.08, 0.95)
					ch.ctl.vel += Vector3(r.dir.x, 0, r.dir.y) * 0.4
					ch.audio.sfx("sfx_splash_small", -2.0)
			if w.idx == reach_idx and w.s > end_s and not _passed and s < w.s:
				# out of the far end in time
				_passed = true
				ch.hud.say("Out! The wave thunders past behind me.", 3.0)
			if s > end_s + 6.0:
				state = "spent"
				visible = false
				_spray.emitting = false
				_roar.stop()
