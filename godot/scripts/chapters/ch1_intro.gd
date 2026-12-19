class_name Ch1Intro
extends Node3D
## Chapter 1 opening: at her bedroom window Mira folds the paper boat from a
## page of her notebook, then (in her yellow wellingtons) carries it out and
## sets it in the gutter outside her door. Skippable at any point.

const ROOM := Vector3(50.0, 0.0, 0.0)     # the bedroom set, away from the street
const SILL_Y := 0.92
const W := 0.148                          # A5 page, folded in half top to bottom
const H := 0.21

var chapter: Chapter1
var indoors := false
var _active := false
var _skipped := false
var _room: Node3D
var _sheet: Node3D
var _pieces := {}           # name -> MeshInstance3D
var _base := {}             # name -> Transform3D at the start of the current fold
var _sill_boat: PaperBoat
var _mira: Node3D
var _boots: Array[Node3D] = []
var _legs: Array[Node3D] = []
var _coat: Node3D
var _paper_mat: StandardMaterial3D


func clear() -> void:
	_active = false
	indoors = false
	if _room:
		_room.queue_free()
		_room = null
	if _mira:
		_mira.queue_free()
		_mira = null
	_boots.clear()
	_legs.clear()


func skip() -> void:
	if not _active or _skipped:
		return
	_skipped = true
	_finish()


func _process(dt: float) -> void:
	if _active and chapter and chapter.state == "intro":
		chapter.cam.follow(dt, chapter.ctl.pos, chapter.ctl.heading, 0)


## Waits `t` seconds; false if the intro was skipped meanwhile.
func _wait(t: float) -> bool:
	await get_tree().create_timer(t).timeout
	return not _skipped and _active


func play() -> void:
	clear()
	_active = true
	_skipped = false
	var ch := chapter
	ch.hud.skip_btn.visible = true
	ch.hud.fade_to(1.0, 0.0)
	ch.boat.visible = false
	ch.ctl.state = "frozen"
	_build_room()
	indoors = true
	ch.set_indoor(true)
	ch._set_beds({"amb_rain_roof": 0.35, "amb_rain_open": 0.2})
	ch.audio.play_music("music_mira", 0.75)
	var sill := ROOM + Vector3(0, SILL_Y, 0)
	ch.cam.shot(sill + Vector3(-0.55, 0.45, 0.75), sill + Vector3(0.05, 0.12, -0.15), 0.0, 44.0)
	ch.hud.fade_to(0.0, 1.6)
	ch.cam.shot(sill + Vector3(-0.35, 0.35, 0.55), sill + Vector3(0.0, 0.05, -0.1), 4.5, 42.0)
	if not await _wait(1.2): return
	ch.hud.say("The harbour lights went out at six. Papa's boat still isn't home.", 4.5)
	if not await _wait(4.4): return
	ch.cam.shot(sill + Vector3(0.02, 0.36, 0.26), sill + Vector3(0.0, 0.0, -0.01), 2.0, 40.0)
	ch.hud.say("Papa showed me how. Fold it in half…", 3.5)
	if not await _wait(1.6): return
	ch.audio.sfx("sfx_fold_1", -2.0)
	await _fold(["B_T", "B_L", "B_R", "B_S"], Vector3(0, 0.0004, 0), Vector3.RIGHT, PI, 1.1)
	if not _active or _skipped: return
	if not await _wait(0.6): return
	ch.hud.say("…corners down to the middle…", 3.0)
	ch.audio.sfx("sfx_fold_2", -2.0)
	await _fold(["A_R", "B_R"], Vector3(0, 0.0013, 0), Vector3(1, 0, 1).normalized(), PI, 0.8)
	if not _active or _skipped: return
	ch.audio.sfx("sfx_fold_2", -3.0)
	await _fold(["A_L", "B_L"], Vector3(0, 0.0016, 0), Vector3(1, 0, -1).normalized(), PI, 0.8)
	if not _active or _skipped: return
	if not await _wait(0.3): return
	ch.hud.say("…brim up. Open it out, pull the ends — and it's a boat.", 4.0)
	ch.audio.sfx("sfx_fold_3", -2.0)
	await _fold(["A_S", "B_S"], Vector3(0, 0.0032, H * 0.5 - (H * 0.5 - W * 0.5)), Vector3.RIGHT, -PI, 0.9)
	if not _active or _skipped: return
	if not await _wait(0.4): return
	# open the hat and pull it into a boat
	ch.audio.sfx("sfx_fold_1", -1.0)
	var tw := create_tween()
	tw.tween_property(_sheet, "rotation:x", -1.2, 0.45).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(_sheet, "position:y", _sheet.position.y + 0.04, 0.45)
	ch.hud.fade_to(0.85, 0.35)
	if not await _wait(0.4): return
	_sheet.visible = false
	_sill_boat.visible = true
	ch.audio.sfx("sfx_fold_3", -3.0)
	ch.hud.fade_to(0.0, 0.5)
	ch.cam.shot(sill + Vector3(0.18, 0.12, 0.22), sill + Vector3(0.0, 0.03, 0.0), 3.0, 40.0)
	if not await _wait(0.8): return
	ch.hud.say("Paper boats always find the sea, he says. And the sea brings the boats home.", 5.0)
	if not await _wait(5.0): return
	ch.hud.fade_to(1.0, 0.8)
	if not await _wait(0.9): return
	# ---- outside: down to the gutter
	indoors = false
	ch.set_indoor(false)
	_room.visible = false
	_build_mira()
	ch._set_beds({"amb_rain_open": 1.0, "amb_gutter": 0.8})
	ch.cam.shot(Vector3(-0.7, 0.1, 0.1), Vector3(1.3, 0.32, 1.25), 0.0, 42.0)
	ch.hud.fade_to(0.0, 0.8)
	_place_mira(Vector3(2.15, StreetKit.CURB_TOP, 1.05), 0.0)
	if not await _wait(0.4): return
	await _walk(Vector3(2.15, StreetKit.CURB_TOP, 1.05), Vector3(0.78, StreetKit.CURB_TOP, 1.15), 4)
	if not _active or _skipped: return
	ch.cam.shot(Vector3(-0.15, 0.06, 0.55), Vector3(0.45, 0.1, 1.2), 1.5, 46.0)
	# crouch, and lower the boat into the water
	var t2 := create_tween()
	t2.tween_property(_coat, "position:y", 0.24, 0.7).set_trans(Tween.TRANS_SINE)
	for l in _legs:
		t2.parallel().tween_property(l, "scale:y", 0.35, 0.7)
	if not await _wait(0.5): return
	var boat := ch.boat
	ch.ctl.place(Chapter1.START, PI * 0.95, 0.08)
	ch.ctl.state = "frozen"
	boat.visible = true
	var water := boat.position
	boat.position = water + Vector3(0.12, 0.42, 0.05)
	boat.rotation = Vector3(0.2, PI * 0.9, 0.15)
	var t3 := create_tween()
	t3.tween_property(boat, "position", water + Vector3(0.02, 0.03, 0.0), 1.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	t3.parallel().tween_property(boat, "rotation", Vector3(0, PI * 0.95, 0), 1.1)
	t3.tween_property(boat, "position", water, 0.35).set_trans(Tween.TRANS_SINE)
	if not await _wait(1.45): return
	ch.audio.sfx_at("sfx_splash_small", water, -4.0)
	ch.ctl.state = "float"
	ch.state = "release"   # the boat drifts on the current while we watch
	if not await _wait(0.3): return
	ch.hud.say("Find the Kestrel, little boat. Bring Papa home.", 4.0)
	if not await _wait(2.2): return
	var t4 := create_tween()
	t4.tween_property(_coat, "position:y", 0.6, 0.8).set_trans(Tween.TRANS_SINE)
	for l in _legs:
		t4.parallel().tween_property(l, "scale:y", 1.0, 0.8)
	ch.cam.shot(ch.ctl.pos + Vector3(-0.12, 0.08, 0.35), ch.ctl.pos, 2.0, 50.0)
	if not await _wait(1.6): return
	ch.hud.title("PAPER SEA", "Chapter 1  —  The Gutters", 3.2)
	if not await _wait(1.8): return
	_finish(false)


func _finish(cut := true) -> void:
	if not _active:
		return
	var ch := chapter
	_active = false
	indoors = false
	ch.set_indoor(false)
	ch.hud.skip_btn.visible = false
	if cut:
		ch.hud.fade_to(1.0, 0.0)
	clear_room_only()
	ch.boat.visible = true
	ch.start_play(0, true, not cut)
	# Mira waves the boat off from the kerb, then goes back in
	if _mira and not cut:
		var m := _mira
		get_tree().create_timer(4.0).timeout.connect(func():
			if is_instance_valid(m):
				m.queue_free())
		_mira = null
	elif _mira:
		_mira.queue_free()
		_mira = null


func clear_room_only() -> void:
	if _room:
		_room.queue_free()
		_room = null


# -------------------------------------------------------------- the fold

func _fold(names: Array, pivot: Vector3, axis: Vector3, angle: float, secs: float) -> void:
	for n: String in names:
		_base[n] = _pieces[n].transform
	var tw := create_tween()
	tw.tween_method(_fold_step.bind(names, pivot, axis, angle), 0.0, 1.0, secs).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tw.finished


func _fold_step(k: float, names: Array, pivot: Vector3, axis: Vector3, angle: float) -> void:
	var rot := Transform3D(Basis(axis, angle * k), Vector3.ZERO)
	var about := Transform3D(Basis.IDENTITY, pivot) * rot * Transform3D(Basis.IDENTITY, -pivot)
	for n: String in names:
		_pieces[n].transform = about * _base[n]


func _piece(name_: String, poly: Array, y: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(1, poly.size() - 1):
		for k: int in [0, i + 1, i]:
			var p: Vector2 = poly[k]
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2((p.x + W * 0.5) / W * 0.7, (p.y + H * 0.5) / H))
			st.add_vertex(Vector3(p.x, y, p.y))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _paper_mat
	_sheet.add_child(mi)
	_pieces[name_] = mi


func _build_sheet() -> void:
	_sheet = Node3D.new()
	_sheet.position = ROOM + Vector3(0, SILL_Y + 0.0008, -0.02)
	_room.add_child(_sheet)
	_paper_mat = StandardMaterial3D.new()
	_paper_mat.albedo_texture = load("res://assets/gen/notebook_paper.png")
	_paper_mat.albedo_color = Color(0.86, 0.85, 0.82)
	_paper_mat.roughness = 0.85
	_paper_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var w2 := W * 0.5
	var h := H * 0.5
	# near half (A, z 0..h) and far half (B, mirrored): each is the hat's
	# centre, two corners and the brim strip
	for layer: String in ["A", "B"]:
		var s := 1.0 if layer == "A" else -1.0
		var y := 0.0 if layer == "A" else 0.0001
		_piece(layer + "_T", [Vector2(0, 0), Vector2(w2, s * w2), Vector2(-w2, s * w2)], y)
		_piece(layer + "_R", [Vector2(0, 0), Vector2(w2, 0), Vector2(w2, s * w2)], y)
		_piece(layer + "_L", [Vector2(0, 0), Vector2(-w2, s * w2), Vector2(-w2, 0)], y)
		_piece(layer + "_S", [Vector2(-w2, s * w2), Vector2(w2, s * w2), Vector2(w2, s * h), Vector2(-w2, s * h)], y)


# -------------------------------------------------------------- bedroom set

func _build_room() -> void:
	_room = Node3D.new()
	_room.name = "Bedroom"
	add_child(_room)
	var b := WorldBuilder.new()
	b.define("plaster_in", Mats.pbr("plaster", 1.2, {"wetness": 0.0, "tint": Color(0.86, 0.8, 0.72)}))
	b.define("sill", Mats.std(Color(0.88, 0.86, 0.81), 0.42))
	b.define("frame", Mats.std(Color(0.9, 0.89, 0.85), 0.45))
	var o := ROOM
	# wall with the window, 0.25 m behind the sill front
	var k := b.k("plaster_in")
	var wz := o.z - 0.22
	var holes := [Rect2(-0.55, SILL_Y, 1.1, 1.15)]
	b.xf = Transform3D(Basis(Vector3(0, 0, -1), Vector3.UP, Vector3(1, 0, 0)), Vector3(o.x, 0, wz))
	b.k("plaster_in").wall_with_holes(-1.6, 1.6, 0.0, 2.6, holes, 0.2)
	b.xf = Transform3D.IDENTITY
	# side wall
	k.face([Vector3(o.x - 1.6, 0, wz), Vector3(o.x - 1.6, 0, o.z + 2), Vector3(o.x - 1.6, 2.6, o.z + 2), Vector3(o.x - 1.6, 2.6, wz)], Vector3.RIGHT)
	# sill and apron
	var s := b.k("sill")
	s.box(Vector3(o.x - 0.65, SILL_Y - 0.035, wz - 0.2), Vector3(o.x + 0.65, SILL_Y, o.z + 0.12), Color(1, 1, 1))
	s.box(Vector3(o.x - 0.6, SILL_Y - 0.2, o.z + 0.06), Vector3(o.x + 0.6, SILL_Y - 0.035, o.z + 0.1), Color(0.95, 0.95, 0.95))
	# window frame and glazing bars
	var f := b.k("frame")
	var gz := wz - 0.12
	f.box(Vector3(o.x - 0.55, SILL_Y, gz - 0.04), Vector3(o.x + 0.55, SILL_Y + 0.06, gz + 0.03))
	f.box(Vector3(o.x - 0.55, SILL_Y + 1.09, gz - 0.04), Vector3(o.x + 0.55, SILL_Y + 1.15, gz + 0.03))
	f.box(Vector3(o.x - 0.55, SILL_Y, gz - 0.04), Vector3(o.x - 0.49, SILL_Y + 1.15, gz + 0.03))
	f.box(Vector3(o.x + 0.49, SILL_Y, gz - 0.04), Vector3(o.x + 0.55, SILL_Y + 1.15, gz + 0.03))
	f.box(Vector3(o.x - 0.02, SILL_Y, gz - 0.03), Vector3(o.x + 0.02, SILL_Y + 1.15, gz + 0.02))
	f.box(Vector3(o.x - 0.55, SILL_Y + 0.56, gz - 0.03), Vector3(o.x + 0.55, SILL_Y + 0.6, gz + 0.02))
	b.flush(_room)
	# rainy glass
	var glass := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(1.0, 1.1)
	glass.mesh = q
	var gm := ShaderMaterial.new()
	gm.shader = load("res://shaders/window_rain.gdshader")
	gm.set_shader_parameter("drops", Mats.noise_tex(FastNoiseLite.TYPE_CELLULAR, 0.05, 256, false, 21))
	glass.material_override = gm
	glass.position = Vector3(o.x, SILL_Y + 0.575, gz)
	_room.add_child(glass)
	# the view: houses across the street, a few windows lit
	var vb := WorldBuilder.new()
	Buildings.define_materials(vb)
	var vrng := RandomNumberGenerator.new()
	vrng.seed = 77
	Buildings.row(vb, Vector3(o.x - 9.0, -3.0, o.z - 9.0), Vector3(1, 0, 0), Vector3(0, 0, -1), [
		{"w": 4.6, "style": "brick"}, {"w": 4.8, "style": "plaster", "tint": Color(0.85, 0.88, 0.9)}, {"w": 5.0, "style": "brick2"}, {"w": 4.4, "style": "plaster"}], vrng, _room)
	vb.flush(_room)
	# grey daylight through the glass
	var day := OmniLight3D.new()
	day.light_color = Color(0.72, 0.8, 0.95)
	day.light_energy = 1.6
	day.omni_range = 3.0
	day.position = o + Vector3(0.1, SILL_Y + 0.7, wz - 0.35)
	_room.add_child(day)
	# a warm desk lamp at the end of the sill
	var lamp := OmniLight3D.new()
	lamp.light_color = Color(1.0, 0.72, 0.45)
	lamp.light_energy = 0.9
	lamp.omni_range = 2.5
	lamp.shadow_enabled = true
	lamp.position = o + Vector3(-0.42, SILL_Y + 0.32, -0.08)
	_room.add_child(lamp)
	var shade := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.05
	cm.bottom_radius = 0.1
	cm.height = 0.11
	cm.cap_bottom = false
	cm.cap_top = false
	shade.mesh = cm
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color(0.85, 0.75, 0.55)
	sm.cull_mode = BaseMaterial3D.CULL_DISABLED
	sm.emission_enabled = true
	sm.emission = Color(1.0, 0.7, 0.4)
	sm.emission_energy_multiplier = 0.6
	shade.material_override = sm
	shade.position = lamp.position + Vector3(0, 0.03, 0)
	_room.add_child(shade)
	var stem := MeshInstance3D.new()
	var stc := CylinderMesh.new()
	stc.top_radius = 0.008
	stc.bottom_radius = 0.008
	stc.height = 0.3
	stem.mesh = stc
	stem.material_override = Mats.std(Color(0.55, 0.45, 0.3), 0.3, 0.8)
	stem.position = o + Vector3(-0.42, SILL_Y + 0.15, -0.08)
	_room.add_child(stem)
	var foot := MeshInstance3D.new()
	var fc := CylinderMesh.new()
	fc.top_radius = 0.05
	fc.bottom_radius = 0.06
	fc.height = 0.015
	foot.mesh = fc
	foot.material_override = stem.material_override
	foot.position = o + Vector3(-0.42, SILL_Y + 0.008, -0.08)
	_room.add_child(foot)
	# her notebook, open, the page torn out; and her three crayons
	var nb := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.3, 0.012, 0.21)
	nb.mesh = bm
	nb.material_override = Mats.textured("res://assets/gen/notebook_paper.png", 0.85)
	nb.position = o + Vector3(0.3, SILL_Y + 0.006, -0.06)
	nb.rotation.y = 0.25
	_room.add_child(nb)
	var cols := [Color(0.12, 0.3, 0.75), Color(0.75, 0.12, 0.1), Color(0.9, 0.7, 0.1)]
	for i in 3:
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/crayon.gdshader")
		m.set_shader_parameter("wax", cols[i])
		m.set_shader_parameter("wrap_tex", load("res://assets/gen/crayon_wrap.png"))
		var cr := Props.mi(Props.crayon_mesh(cols[i]), o + Vector3(0.16 + i * 0.022, SILL_Y + 0.0045, 0.07 + i * 0.01), Vector3(0, 0.3 + i * 0.4, PI * 0.5), Vector3.ONE, m)
		_room.add_child(cr)
	# the page, and the boat it becomes
	_build_sheet()
	_sill_boat = PaperBoat.new()
	_sill_boat.position = _sheet.position + Vector3(0, 0.0, 0.0)
	_sill_boat.rotation.y = 0.5
	_sill_boat.wet = 0.0
	_sill_boat.visible = false
	_room.add_child(_sill_boat)


# -------------------------------------------------------------- Mira

func _build_mira() -> void:
	_mira = Node3D.new()
	_mira.name = "Mira"
	add_child(_mira)
	var rubber := StandardMaterial3D.new()
	rubber.vertex_color_use_as_albedo = true
	rubber.roughness = 0.3
	rubber.clearcoat_enabled = true
	rubber.clearcoat = 0.5
	rubber.clearcoat_roughness = 0.2
	rubber.cull_mode = BaseMaterial3D.CULL_DISABLED
	var denim := Mats.std(Color(0.1, 0.13, 0.22), 0.85)
	var coat := StandardMaterial3D.new()
	coat.albedo_color = Color(0.78, 0.6, 0.12)
	coat.roughness = 0.45
	coat.normal_enabled = true
	coat.normal_texture = Mats.noise_tex(FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 0.02, 256, true, 31, 3.0)
	coat.uv1_scale = Vector3(3, 2, 1)
	coat.cull_mode = BaseMaterial3D.CULL_DISABLED
	for side: float in [-1.0, 1.0]:
		var boot := Node3D.new()
		_mira.add_child(boot)
		var mesh := MeshInstance3D.new()
		mesh.mesh = _boot_mesh(side)
		mesh.material_override = rubber
		boot.add_child(mesh)
		var leg := MeshInstance3D.new()
		var lm := CylinderMesh.new()
		lm.top_radius = 0.052
		lm.bottom_radius = 0.043
		lm.height = 0.4
		leg.mesh = lm
		leg.material_override = denim
		var lpivot := Node3D.new()
		lpivot.position = Vector3(0, 0.24, -0.012)
		lpivot.add_child(leg)
		leg.position = Vector3(0, 0.18, 0)
		boot.add_child(lpivot)
		boot.set_meta("side", side)
		_boots.append(boot)
		_legs.append(lpivot)
	_coat = Node3D.new()
	_mira.add_child(_coat)
	var hem := MeshInstance3D.new()
	var hm := CylinderMesh.new()
	hm.top_radius = 0.17
	hm.bottom_radius = 0.25
	hm.height = 0.5
	hm.cap_bottom = false
	hm.radial_segments = 24
	hem.mesh = hm
	hem.material_override = coat
	hem.position = Vector3(0, 0.25, 0)
	_coat.add_child(hem)
	_coat.position = Vector3(0, 0.6, 0)


func _place_mira(at: Vector3, step_phase: float) -> void:
	_mira.position = at
	for i in _boots.size():
		var side: float = _boots[i].get_meta("side")
		_boots[i].position = Vector3(side * 0.085, 0, 0)


## Walks Mira from a to b in n steps, boots swinging, a footstep each time.
func _walk(a: Vector3, b: Vector3, n: int) -> void:
	var dir := (b - a)
	_mira.rotation.y = atan2(dir.x, dir.z)
	var step_len := dir.length() / n
	for i in n:
		if _skipped or not _active:
			return
		var foot := _boots[i % 2]
		var other := _boots[(i + 1) % 2]
		var from := _mira.position
		var to := a + dir * float(i + 1) / n
		var tw := create_tween()
		tw.tween_property(_mira, "position", to, 0.5).set_trans(Tween.TRANS_SINE)
		tw.parallel().tween_method(_step_anim.bind(foot, other, step_len, 1.0 if i % 2 == 0 else -1.0), 0.0, 1.0, 0.5)
		await tw.finished
		chapter.audio.sfx_at("sfx_boot_%d" % (i % 3 + 1), from, -2.0)
		chapter.audio.sfx_at("sfx_splash_small", to, -18.0)


func _step_anim(k: float, foot: Node3D, other: Node3D, step_len: float, sgn: float) -> void:
	foot.position.y = sin(k * PI) * 0.06
	foot.position.z = lerpf(-step_len * 0.5, step_len * 0.5, k)
	other.position.z = lerpf(step_len * 0.5, -step_len * 0.5, k)
	_coat.rotation.z = sin(k * PI) * 0.04 * sgn


## A child's wellington boot, lofted from a footprint up to a round shaft.
## Origin under the heel/ankle; toe towards +z.
func _boot_mesh(side: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 28
	var levels := [0.0, 0.006, 0.016, 0.02, 0.035, 0.05, 0.065, 0.08, 0.1, 0.13, 0.17, 0.21, 0.245, 0.255]
	var rings: Array = []
	for y: float in levels:
		var k := smoothstep(0.02, 0.1, y)
		var ring: Array = []
		for i in n:
			var a := TAU * i / n
			var dx := sin(a)
			var dz := cos(a)
			# footprint: rounded toe in front, narrower heel, a little asymmetric
			var fx := 0.042 if dz > 0.0 else 0.036
			var fz := 0.118 if dz > 0.0 else 0.062
			var e := 2.6
			var m := pow(pow(absf(dx), e) + pow(absf(dz), e), 1.0 / e)
			var foot := Vector2(dx * fx, dz * fz) / maxf(m, 1e-4)
			foot.x += side * 0.006 * maxf(dz, 0.0)
			foot.y += 0.012
			# the shaft flares slightly towards the top
			var flare := 1.0 + maxf(y - 0.12, 0.0) * 0.5
			var shaft := Vector2(dx * 0.049, dz * 0.056 - 0.012) * flare
			var p := foot.lerp(shaft, k)
			# the welt bulges a touch above the sole
			if y > 0.012 and y < 0.024:
				p *= 1.025
			ring.append(Vector3(p.x, y, p.y))
		rings.append(ring)
	var yellow := Color(0.93, 0.68, 0.05)
	var dark := Color(0.09, 0.08, 0.07)
	for j in rings.size() - 1:
		var col := dark if levels[j + 1] <= 0.016 else yellow
		for i in n:
			var a0: Vector3 = rings[j][i]
			var a1: Vector3 = rings[j][(i + 1) % n]
			var b0: Vector3 = rings[j + 1][i]
			var b1: Vector3 = rings[j + 1][(i + 1) % n]
			for p: Vector3 in [a0, b0, a1, a1, b0, b1]:
				st.set_color(col)
				st.add_vertex(p)
	# sole
	var c := Vector3(0, 0, 0.03)
	for i in n:
		for p: Vector3 in [c, rings[0][(i + 1) % n], rings[0][i]]:
			st.set_color(dark)
			st.add_vertex(p)
	# dark lining just inside the top
	var top: Array = rings[rings.size() - 1]
	for i in n:
		var a0: Vector3 = top[i]
		var a1: Vector3 = top[(i + 1) % n]
		var b0 := Vector3(a0.x * 0.9, a0.y - 0.04, a0.z * 0.9 - 0.001)
		var b1 := Vector3(a1.x * 0.9, a1.y - 0.04, a1.z * 0.9 - 0.001)
		for p: Vector3 in [a0, a1, b0, a1, b1, b0]:
			st.set_color(Color(0.05, 0.05, 0.05))
			st.add_vertex(p)
	st.index()
	st.generate_normals()
	return st.commit()
