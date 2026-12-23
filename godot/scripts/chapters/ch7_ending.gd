class_name Ch7Ending
extends Ch1Intro
## The end of the story. The bell rings, the fleet comes home past the wall
## with the Kestrel last; then, the next night, on the island, Old Nell sets
## the torn paper boat in the lamp-room window, the great lamp is lit again,
## and its beam carries the shape of a little paper boat out across the sky.
## Credits; and after them, at her window, Mira folds a new boat.
## (It extends Ch1Intro for the bedroom set and the folding.)

const LH := Vector3(-150.0, 0.0, 22.0)   # the island lighthouse
const ROCK_TOP := 2.4
const TOWER_H := 15.0
const GLASS_R := 1.4
const BEAM_LEN := 44.0
const BEAM_TILT := 12.0                   # degrees above the horizon
const SPIN := 0.3                         # radians a second
const BOAT_DIR := Vector3(0.41, 0.0, -0.91)
const CREDITS := "PAPER SEA\n\n\nA story in seven chapters\n\nThe Gutters\nThe Kestrel\nHomecoming\nThe Regatta\nThe Lamp\nThe Drowned Village\nThe Last Light\n\n\nMira\nPapa\nOld Nell, keeper of the light\n\nand the crews of the Mary Ann, the Puffin,\nthe Harvest Moon and the Kestrel\n\n\nMade with the Godot Engine\n\nPhoto-scanned materials, skies and props\nfrom Poly Haven (CC0)\n\nPeople shaped from the MakeHuman base mesh (CC0)\n\nMusic and sound synthesised for the game\n\n\nFor everyone who has waited at a window\nfor a boat to come home."

var lit := 0.0                            # 0 dark .. 1 burning
var spin := false
var boat_k := 0.0                         # how squarely a beam is carrying the boat's shadow
var _top := 0.0
var _lamp_mat: StandardMaterial3D
var _lamp_light: OmniLight3D
var _pivot: Node3D
var _beams: Array = []                    # [{cone mat, spot mat, offset}]
var _window_boat: PaperBoat
var _nell_lh: Node3D
var _mira_lh: Node3D
var _credits: Label


func _ch() -> Chapter7:
	return chapter as Chapter7


func lantern_centre() -> Vector3:
	return LH + Vector3(0, _top + 2.4, 0)


func window_spot() -> Vector3:
	return LH + BOAT_DIR * 1.28 + Vector3(0, _top + 1.5, 0)


# --------------------------------------------------------------- the set

func build_lighthouse() -> void:
	_top = ROCK_TOP + TOWER_H
	var root := Node3D.new()
	root.name = "Island"
	add_child(root)
	var b := WorldBuilder.new()
	b.define("lh_rock", Mats.pbr("rock", 2.0, {"wetness": 0.85, "streaks": 0.4, "tint": Color(0.5, 0.5, 0.52)}))
	b.define("lh_white", Mats.pbr("plaster", 1.4, {"wetness": 0.6, "streaks": 0.6, "tint": Color(0.97, 0.96, 0.94)}))
	b.define("lh_iron", Mats.std(Color(0.06, 0.065, 0.07), 0.45, 0.6))
	b.define("lh_dark", Mats.std(Color(0.03, 0.03, 0.035), 0.6))
	var n := FastNoiseLite.new()
	n.seed = 7
	n.frequency = 0.35
	# the island: a hump of black rock, flat on top where the tower stands
	var rings := [[0.0, ROCK_TOP], [2.8, ROCK_TOP], [4.6, ROCK_TOP - 0.3], [6.8, 1.3], [9.5, 0.0], [12.5, -1.6]]
	var segs := 28
	var k := b.k("lh_rock")
	var pts := []
	for ri in rings.size():
		var row := []
		var rr: Array = rings[ri]
		for i in segs:
			var a := TAU * i / segs
			var jit := 1.0 + (0.18 * n.get_noise_2d(cos(a) * 4.0, sin(a) * 4.0 + ri) if ri >= 2 else 0.0)
			var r: float = float(rr[0]) * jit
			var h: float = float(rr[1]) + (0.6 * n.get_noise_2d(cos(a) * 9.0 + ri, sin(a) * 9.0) if ri >= 2 else 0.0)
			row.append(LH + Vector3(cos(a) * r, h, sin(a) * r))
		pts.append(row)
	for ri in rings.size() - 1:
		for i in segs:
			var j := (i + 1) % segs
			var p00: Vector3 = pts[ri][i]
			var p01: Vector3 = pts[ri][j]
			var p10: Vector3 = pts[ri + 1][i]
			var p11: Vector3 = pts[ri + 1][j]
			var nrm := (p10 - p00).cross(p01 - p00)
			if nrm.y < 0.0:
				nrm = -nrm
			k.face([p00, p01, p11, p10], nrm.normalized())
	# scanned boulders at the waterline
	for i in 9:
		var a := TAU * i / 9.0 + 0.3
		Scans.place(root, "coast_land_rocks_03", LH + Vector3(cos(a) * 9.0, -0.6, sin(a) * 9.0), a * 2.3, 0.32 + 0.05 * sin(i * 1.7), 0.3)
	# the tower: whitewashed, tapering
	var tsegs := 22
	var wk := b.k("lh_white")
	for i in tsegs:
		var a0 := TAU * i / tsegs
		var a1 := TAU * (i + 1) / tsegs
		var r0 := 2.2
		var r1 := 1.6
		var y0 := ROCK_TOP - 0.3
		wk.face([LH + Vector3(cos(a0) * r0, y0, sin(a0) * r0), LH + Vector3(cos(a1) * r0, y0, sin(a1) * r0),
			LH + Vector3(cos(a1) * r1, _top, sin(a1) * r1), LH + Vector3(cos(a0) * r1, _top, sin(a0) * r1)],
			Vector3(cos((a0 + a1) * 0.5), 0.04, sin((a0 + a1) * 0.5)))
	# its door, and slit windows up the stair
	var dk := b.k("lh_dark")
	var dd := -BOAT_DIR
	var dside := Vector3(-dd.z, 0, dd.x)
	var dbase := LH + dd * 2.17 + Vector3(0, ROCK_TOP, 0)
	dk.face([dbase - dside * 0.45, dbase + dside * 0.45, dbase + dside * 0.45 + Vector3(0, 2.0, 0), dbase - dside * 0.45 + Vector3(0, 2.0, 0)], dd)
	for wi in 4:
		var wa := atan2(BOAT_DIR.z, BOAT_DIR.x) + 1.2 + wi * 1.9
		var wy := ROCK_TOP + 3.5 + wi * 3.0
		var wr := lerpf(2.2, 1.6, (wy - ROCK_TOP) / TOWER_H) + 0.01
		var wd := Vector3(cos(wa), 0, sin(wa))
		var ws := Vector3(-wd.z, 0, wd.x)
		var wc := LH + wd * wr + Vector3(0, wy, 0)
		dk.face([wc - ws * 0.18, wc + ws * 0.18, wc + ws * 0.18 + Vector3(0, 0.75, 0), wc - ws * 0.18 + Vector3(0, 0.75, 0)], wd)
	# the gallery and its railing
	var ik := b.k("lh_iron")
	var g := LH + Vector3(0, _top, 0)
	ik.cylinder(g, g + Vector3(0, 0.2, 0), 2.35, 24)
	var posts := 18
	for i in posts:
		var a0 := TAU * i / posts
		var a1 := TAU * (i + 1) / posts
		var p0 := g + Vector3(cos(a0) * 2.28, 0.2, sin(a0) * 2.28)
		var p1 := g + Vector3(cos(a1) * 2.28, 0.2, sin(a1) * 2.28)
		ik.cylinder(p0, p0 + Vector3(0, 1.05, 0), 0.025, 5)
		ik.cylinder(p0 + Vector3(0, 1.05, 0), p1 + Vector3(0, 1.05, 0), 0.025, 5)
		ik.cylinder(p0 + Vector3(0, 0.55, 0), p1 + Vector3(0, 0.55, 0), 0.015, 4)
	# the lantern: a solid base with the floor on top, a low wall and its
	# sill inside, the glazing, the cornice, the domed roof and its ball
	wk.cylinder(g + Vector3(0, 0.2, 0), g + Vector3(0, 0.9, 0), 1.5, 22)
	wk.cylinder(g + Vector3(0, 0.9, 0), g + Vector3(0, 1.5, 0), GLASS_R + 0.03, 22, Color.WHITE, false)
	for i in tsegs:
		var a0 := TAU * i / tsegs
		var a1 := TAU * (i + 1) / tsegs
		var y := _top + 1.5
		wk.face([LH + Vector3(cos(a0) * (GLASS_R + 0.03), y, sin(a0) * (GLASS_R + 0.03)), LH + Vector3(cos(a1) * (GLASS_R + 0.03), y, sin(a1) * (GLASS_R + 0.03)),
			LH + Vector3(cos(a1) * 1.12, y, sin(a1) * 1.12), LH + Vector3(cos(a0) * 1.12, y, sin(a0) * 1.12)], Vector3.UP)
	var mull := 10
	for i in mull:
		var a := TAU * (i + 0.5) / mull
		var p := g + Vector3(cos(a) * GLASS_R, 1.5, sin(a) * GLASS_R)
		ik.cylinder(p, p + Vector3(0, 1.9, 0), 0.035, 5)
	for hy: float in [1.5, 2.45]:
		for i in mull:
			var a0 := TAU * i / mull
			var a1 := TAU * (i + 1) / mull
			ik.cylinder(g + Vector3(cos(a0) * GLASS_R, hy, sin(a0) * GLASS_R), g + Vector3(cos(a1) * GLASS_R, hy, sin(a1) * GLASS_R), 0.02, 4)
	ik.cylinder(g + Vector3(0, 3.4, 0), g + Vector3(0, 3.55, 0), 1.6, 22)
	b.flush(root)
	var roof := MeshInstance3D.new()
	var rc := CylinderMesh.new()
	rc.top_radius = 0.12
	rc.bottom_radius = 1.62
	rc.height = 0.95
	rc.radial_segments = 22
	roof.mesh = rc
	roof.material_override = Mats.std(Color(0.2, 0.36, 0.3), 0.5, 0.4)
	roof.position = g + Vector3(0, 4.02, 0)
	root.add_child(roof)
	var ball := MeshInstance3D.new()
	var bs := SphereMesh.new()
	bs.radius = 0.2
	bs.height = 0.4
	ball.mesh = bs
	ball.material_override = roof.material_override
	ball.position = g + Vector3(0, 4.6, 0)
	root.add_child(ball)
	var glass := MeshInstance3D.new()
	var gc := CylinderMesh.new()
	gc.top_radius = GLASS_R - 0.01
	gc.bottom_radius = GLASS_R - 0.01
	gc.height = 1.9
	gc.radial_segments = 30
	gc.cap_top = false
	gc.cap_bottom = false
	glass.mesh = gc
	var gm := StandardMaterial3D.new()
	gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gm.albedo_color = Color(0.75, 0.85, 0.9, 0.1)
	gm.roughness = 0.05
	gm.metallic_specular = 0.9
	glass.material_override = gm
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glass.position = g + Vector3(0, 2.45, 0)
	root.add_child(glass)
	# the great lamp: a brass column and the lens on top of it
	var col := MeshInstance3D.new()
	var cc := CylinderMesh.new()
	cc.top_radius = 0.18
	cc.bottom_radius = 0.28
	cc.height = 0.95
	col.mesh = cc
	col.material_override = Mats.std(Color(0.6, 0.45, 0.2), 0.35, 0.8)
	col.position = g + Vector3(0, 1.38, 0)
	root.add_child(col)
	var lens := MeshInstance3D.new()
	var lc := CylinderMesh.new()
	lc.top_radius = 0.42
	lc.bottom_radius = 0.42
	lc.height = 1.05
	lc.radial_segments = 16
	lens.mesh = lc
	_lamp_mat = StandardMaterial3D.new()
	_lamp_mat.albedo_color = Color(0.55, 0.6, 0.55)
	_lamp_mat.roughness = 0.1
	_lamp_mat.metallic = 0.3
	_lamp_mat.emission_enabled = true
	_lamp_mat.emission = Color(1.0, 0.88, 0.65)
	lens.material_override = _lamp_mat
	lens.position = lantern_centre()
	root.add_child(lens)
	_lamp_light = OmniLight3D.new()
	_lamp_light.light_color = Color(1.0, 0.88, 0.66)
	_lamp_light.omni_range = 28.0
	_lamp_light.position = lantern_centre() + Vector3(0, 0.7, 0)
	root.add_child(_lamp_light)
	# the beams: one each side of the lens, raised a little, each ending in a
	# pool of light on the cloud
	_pivot = Node3D.new()
	_pivot.position = lantern_centre()
	root.add_child(_pivot)
	var bsh: Shader = load("res://shaders/beam.gdshader")
	var ssh: Shader = load("res://shaders/beam_spot.gdshader")
	for side in 2:
		var arm := Node3D.new()
		arm.rotation = Vector3(deg_to_rad(BEAM_TILT), PI * side, 0)
		_pivot.add_child(arm)
		var cone := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.42
		cm.bottom_radius = 5.4
		cm.height = BEAM_LEN
		cm.radial_segments = 24
		cm.cap_top = false
		cm.cap_bottom = false
		cone.mesh = cm
		var mat := ShaderMaterial.new()
		mat.shader = bsh
		mat.set_shader_parameter("half_len", BEAM_LEN * 0.5)
		cone.material_override = mat
		cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cone.rotation.x = PI * 0.5
		cone.position = Vector3(0, 0, -BEAM_LEN * 0.5)
		arm.add_child(cone)
		var spot := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(12.5, 12.5)
		spot.mesh = qm
		var smat := ShaderMaterial.new()
		smat.shader = ssh
		spot.material_override = smat
		spot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		spot.position = Vector3(0, 0, -BEAM_LEN)
		arm.add_child(spot)
		_beams.append({"cone": mat, "spot": smat, "off": PI * side})
	# the boat for the window (out of sight until Nell puts it there)
	_window_boat = PaperBoat.new()
	_window_boat.wet = 0.55
	_window_boat.visible = false
	root.add_child(_window_boat)
	_window_boat.position = window_spot()
	_window_boat.rotation.y = atan2(BOAT_DIR.x, BOAT_DIR.z) + PI * 0.5
	set_lit(0.0)


## Back to how it was before the ending: the sea back, the bedroom gone.
func reset() -> void:
	clear()
	spin = false
	set_lit(0.0)
	if _window_boat:
		_window_boat.visible = false
	if _credits:
		_credits.queue_free()
		_credits = null
	var ch := _ch()
	for n: Node3D in ch._sea_meshes:
		n.visible = true
	ch.set_indoor(false)


## How bright the great lamp is: 0 dark, 1 burning.
func set_lit(k: float) -> void:
	lit = k
	if _lamp_mat:
		_lamp_mat.emission_energy_multiplier = 7.0 * k
		_lamp_light.light_energy = 4.0 * k
		_lamp_light.visible = k > 0.01
	for bm: Dictionary in _beams:
		(bm.cone as ShaderMaterial).set_shader_parameter("energy", 0.22 * k)
		(bm.spot as ShaderMaterial).set_shader_parameter("energy", 0.55 * k if _window_boat and _window_boat.visible else 0.0)
	if _pivot:
		_pivot.visible = k > 0.01


func _process(dt: float) -> void:
	super(dt)
	if _pivot == null:
		return
	if spin:
		_pivot.rotation.y = wrapf(_pivot.rotation.y + SPIN * dt, -PI, PI)
	# the boat's shadow in the beam that's passing the window
	var boat_yaw := atan2(-BOAT_DIR.x, -BOAT_DIR.z)
	boat_k = 0.0
	for bm: Dictionary in _beams:
		var yaw: float = _pivot.rotation.y + float(bm.off)
		var off := absf(angle_difference(yaw, boat_yaw))
		var k := smoothstep(0.6, 0.12, off) if _window_boat.visible else 0.0
		boat_k = maxf(boat_k, k)
		var sm := bm.spot as ShaderMaterial
		sm.set_shader_parameter("boat", k)
		# the pool of light on the cloud only shows while it carries the boat
		sm.set_shader_parameter("energy", 0.6 * lit * smoothstep(0.0, 0.6, k))


## Turn the beam so it reaches the window in `secs` seconds.
func aim_beam(secs: float) -> void:
	_pivot.rotation.y = atan2(-BOAT_DIR.x, -BOAT_DIR.z) - SPIN * secs


func _place_people() -> void:
	var side := Vector3(-BOAT_DIR.z, 0, BOAT_DIR.x)
	var floor_y := _top + 0.9
	if _nell_lh == null:
		_nell_lh = PersonKit.make("nell")
		_nell_lh.name = "NellLamp"
		add_child(_nell_lh)
		_mira_lh = PersonKit.make("mira")
		_mira_lh.name = "MiraLamp"
		add_child(_mira_lh)
	var face := atan2(BOAT_DIR.x, BOAT_DIR.z)
	_nell_lh.position = Vector3(LH.x, floor_y, LH.z) + side * 0.5 + BOAT_DIR * 0.45
	_nell_lh.rotation.y = face - 0.5
	PersonKit.pose(_nell_lh, "work")
	_mira_lh.position = Vector3(LH.x, floor_y, LH.z) - side * 0.62 + BOAT_DIR * 0.4
	_mira_lh.rotation.y = face + 0.5
	PersonKit.pose(_mira_lh, "stand")


# ------------------------------------------------------------- sequence

func _cut(t: float) -> bool:
	await get_tree().create_timer(t).timeout
	var ch := _ch()
	return is_instance_valid(ch) and ch.state == "outro"


func play_outro() -> void:
	var ch := _ch()
	var C := Chapter7
	ch.audio.zone_music("home", 0.6)
	# the bell, still swinging, high in the dark of the tower
	var tr: WaterCourse.Reach = ch.course.reaches[C.R6_TOWER]
	var low := tr.point(C.BELL_S - 0.9, 0.35, 0.5)
	ch.cam.shot(low, ch._bell.global_position if ch._bell else low + Vector3(0, 10, 0), 1.2, 60.0)
	ch.hud.say("Four times the old bell of Saltmere rings out over the storm, the way it did fifty years ago.", 5.0)
	ch._bell_swing = 0.5
	if not await _cut(5.2):
		return
	# out beyond the wall: the masthead lights come by, one after another
	ch.place_fleet_for_outro()
	ch.boat.visible = false
	var L := C.LAUNCH
	ch.cam.shot(L + Vector3(-4.5, 2.6, 1.5), Vector3(4.0, 2.0, C.FLEET_Z), 0.0, 52.0)
	ch.cam.shot(L + Vector3(-4.0, 2.4, 2.5), Vector3(-2.0, 2.0, C.FLEET_Z), 7.0, 52.0)
	ch._flash = 1.0
	ch.hud.say("Out in the dark the masthead lights come, one after another, turning south along the coast and clear of the rocks: the Mary Ann. The Puffin. The Harvest Moon.", 7.0)
	if not await _cut(7.2):
		return
	# and last of all, the Kestrel
	var kn: Node3D = ch._fleet[C.RINGS - 1].node
	ch.cam.shot(L + Vector3(-2.5, 2.2, -1.0), kn.global_position.lerp(C.KES_STOP, 0.3) + Vector3(0, 1.8, 0), 0.0, 46.0)
	ch.cam.shot(L + Vector3(-2.0, 2.0, -0.5), C.KES_STOP + Vector3(4.0, 1.8, 0), 6.0, 44.0)
	ch.hud.say("And last of all, the Kestrel. She turns in under the wall, her lamp finds the launch — and there's Papa in the wheelhouse door.", 6.0)
	if not await _cut(6.0):
		return
	if ch._papa7:
		PersonKit.pose(ch._papa7, "wave")
	PersonKit.pose(ch.mira, "wave")
	var kp: Vector3 = (ch._fleet[C.RINGS - 1].node as Node3D).global_position
	ch.cam.shot(kp + Vector3(-5.5, 2.4, -4.5), kp + Vector3(0, 1.8, 0), 2.0, 38.0)
	ch.hud.say("Mira is waving with both arms. Papa waves back. Nobody says anything at all.", 5.0)
	if not await _cut(5.2):
		return
	ch.hud.fade_to(1.0, 1.8)
	if not await _cut(2.0):
		return
	await play_lighthouse()


## The next night, on the island.
func play_lighthouse() -> void:
	var ch := _ch()
	ch.weather.set_kind("clearing")
	ch.ctl.rain_scale = 0.0
	ch.env.fog_density = 0.006
	ch.boat.visible = false
	for f: Dictionary in ch._fleet:
		(f.node as Node3D).visible = false
	_place_people()
	set_lit(0.0)
	spin = false
	ch.audio.play_music("music_light", 0.6)
	ch._set_beds({"amb_sea": 0.5, "amb_wind": 0.2})
	var c := lantern_centre()
	ch.cam.shot(LH + Vector3(20.0, 4.0, 12.0), c + Vector3(0, -3.0, 0), 0.0, 44.0)
	ch.cam.shot(LH + Vector3(17.0, 5.0, 11.0), c + Vector3(0, -2.0, 0), 9.0, 42.0)
	ch.hud.fade_to(0.0, 2.0)
	ch.hud.say("By morning the storm had blown itself out. Mira found the little boat at the foot of the tower, still caught in the bell rope, soaked through and torn — but whole.", 6.5)
	if not await _cut(6.8):
		return
	ch.hud.say("The next evening the power came back on the island, and Old Nell climbed the hundred and nine steps to the lamp room with the paper boat in her hands.", 6.0)
	if not await _cut(6.2):
		return
	# at the window
	var w := window_spot()
	var side := Vector3(-BOAT_DIR.z, 0, BOAT_DIR.x)
	ch.cam.shot(LH + BOAT_DIR * 3.6 + side * 0.4 + Vector3(0, _top + 1.95, 0), w + Vector3(0, 0.55, 0) - BOAT_DIR * 0.6, 0.0, 40.0)
	ch.cam.shot(LH + BOAT_DIR * 3.0 + side * 0.3 + Vector3(0, _top + 1.8, 0), w + Vector3(0, 0.4, 0) - BOAT_DIR * 0.5, 6.0, 38.0)
	_window_boat.visible = true
	_window_boat.position = w - BOAT_DIR * 0.4 + Vector3(0, 0.3, 0)
	var t := create_tween()
	t.tween_property(_window_boat, "position", w, 2.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	ch.hud.say("\"Paper boats always find the sea,\" she says. \"And the sea brings the boats home.\" She sets it in the window, facing out.", 6.5)
	if not await _cut(3.0):
		return
	PersonKit.pose(_nell_lh, "stand")
	if not await _cut(3.6):
		return
	# the lamp
	ch.cam.shot(LH + BOAT_DIR * 2.6 + side * 2.0 + Vector3(0, _top + 2.6, 0), c + Vector3(0, -0.3, 0), 2.0, 46.0)
	var tl := create_tween()
	tl.tween_method(set_lit, 0.0, 1.0, 2.5).set_trans(Tween.TRANS_SINE)
	aim_beam(8.5)
	spin = true
	ch.hud.say("She throws the switch. The great lamp hums, and blazes.", 3.5)
	if not await _cut(3.8):
		return
	# out over the sea and the sky
	ch.cam.shot(LH + Vector3(24.0, 4.5, 14.0), LH + Vector3(9.0, 19.0, -14.0), 0.0, 62.0)
	ch.cam.shot(LH + Vector3(25.0, 4.0, 15.0), LH + Vector3(11.0, 20.0, -17.0), 9.0, 60.0)
	ch.hud.say("The beam swings out over the water, all the way to the islands — and riding in the light, out across the low cloud, sails a little paper boat.", 8.0)
	if not await _cut(9.0):
		return
	ch.hud.title("PAPER SEA", "The End", 5.0)
	if not await _cut(5.5):
		return
	await _roll_credits()
	if not await _cut(0.1):
		return
	await play_coda()


func _roll_credits() -> void:
	var ch := _ch()
	ch.hud.fade_to(0.55, 2.0)
	_credits = ch.hud._label(CREDITS, 24, Color(1, 1, 1, 0.95))
	_credits.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ch.hud.fade.get_parent().add_child(_credits)
	var vp := ch.get_viewport().get_visible_rect().size
	_credits.size = Vector2(vp.x, 0)
	_credits.position = Vector2(0, vp.y)
	await get_tree().process_frame
	var h := _credits.get_combined_minimum_size().y
	var tw := create_tween()
	tw.tween_property(_credits, "position:y", -h, 30.0)
	await get_tree().create_timer(30.0).timeout
	if is_instance_valid(_credits):
		_credits.queue_free()
	_credits = null


## A week later: Mira at her window, folding a new boat.
func play_coda() -> void:
	var ch := _ch()
	ch.hud.fade_to(1.0, 1.5)
	if not await _cut(1.6):
		return
	spin = false
	_active = true
	_skipped = false
	for n: Node3D in ch._sea_meshes:
		n.visible = false
	_build_room()
	indoors = true
	ch.set_indoor(true)
	ch.audio.play_music("music_mira", 0.7)
	ch._set_beds({"amb_rain_roof": 0.2})
	var sill := ROOM + Vector3(0, SILL_Y, 0)
	ch.cam.shot(sill + Vector3(-0.35, 0.35, 0.55), sill + Vector3(0.0, 0.05, -0.1), 0.0, 42.0)
	ch.hud.fade_to(0.0, 1.6)
	ch.hud.say("A week later. Rain on the window again, and a new page from the back of her notebook.", 4.5)
	if not await _cut(4.4):
		return
	ch.cam.shot(sill + Vector3(0.02, 0.36, 0.26), sill + Vector3(0.0, 0.0, -0.01), 2.0, 40.0)
	ch.audio.sfx("sfx_fold_1", -2.0)
	await _fold(["B_T", "B_L", "B_R", "B_S"], Vector3(0, 0.0004, 0), Vector3.RIGHT, PI, 1.1)
	ch.audio.sfx("sfx_fold_2", -2.0)
	await _fold(["A_R", "B_R"], Vector3(0, 0.0013, 0), Vector3(1, 0, 1).normalized(), PI, 0.8)
	ch.audio.sfx("sfx_fold_2", -3.0)
	await _fold(["A_L", "B_L"], Vector3(0, 0.0016, 0), Vector3(1, 0, -1).normalized(), PI, 0.8)
	ch.hud.say("Fold it in half. Corners down to the middle. Brim up…", 3.5)
	ch.audio.sfx("sfx_fold_3", -2.0)
	await _fold(["A_S", "B_S"], Vector3(0, 0.0032, H * 0.5 - (H * 0.5 - W * 0.5)), Vector3.RIGHT, -PI, 0.9)
	if not await _cut(0.4):
		return
	ch.hud.fade_to(0.85, 0.35)
	if not await _cut(0.4):
		return
	_sheet.visible = false
	_sill_boat.visible = true
	ch.audio.sfx("sfx_fold_3", -3.0)
	ch.hud.fade_to(0.0, 0.5)
	ch.cam.shot(sill + Vector3(0.18, 0.12, 0.22), sill + Vector3(0.0, 0.03, 0.0), 3.0, 40.0)
	ch.hud.say("…open it out, pull the ends — and it's a boat. For the next storm.", 5.0)
	if not await _cut(5.5):
		return
	ch.hud.fade_to(0.6, 1.5)
	if not await _cut(1.5):
		return
	_active = false
	ch.finish_chapter()
