class_name Chapter7
extends Chapter6
## Chapter 7 — The Last Light.
## The worst storm in fifty years. Lightning takes out the island's great
## lamp with the whole fleet still at sea: the Mary Ann, the Puffin, the
## Harvest Moon and the Kestrel, with Papa aboard. Without the light nobody
## can find the way in between the rocks. Old Nell remembers her father's
## letter ("I'm going to ring the bell"): fifty years ago the bell of
## Saltmere brought the boats home. She and Mira take the launch up the coast
## in the dark. The storm has pushed the sea up over the doorsteps of the
## drowned village; the launch can't get in. Mira's first paper boat, the one
## Papa taught her to fold, torn and taped, goes in one more time.
##
## The new idea: the bell rope. In the tower the rope's tail lies in the
## water now. Catch it, then paddle back down the aisle to haul on it: the
## bell swings and rings, and the rope drags you back. Each ring turns one
## boat for home; the Kestrel comes last.

const STORM_Y := 0.05            # the storm surge: up over the doorsteps
const RINGS := 4
const HOOK_D := 0.32             # how close to the rope's tail to catch it
const SLACK := 0.8               # free rope before it starts to pull back
const RING_D := 2.3              # haul it this far and the bell swings over
const REARM_D := 1.4             # back in under the bell, ready to haul again
const ROPE_K := 0.16             # m/s^2 per metre of stretch
const FLEET := [["MARY ANN", Color(0.55, 0.12, 0.1), 8.5, 4], ["PUFFIN", Color(0.15, 0.35, 0.25), 7.0, 6],
	["HARVEST MOON", Color(0.62, 0.5, 0.18), 7.5, 8], ["KESTREL", Color(0.1, 0.3, 0.45), 8.0, 40]]
const FLEET_Z := 30.0             # where they pass, out beyond the wall
const KES_STOP := Vector3(11.0, 0.0, 12.5)
const LAUNCH := Vector3(4.2, 0.0, 3.4)

var rings := 0
var _hooked := false
var _armed := true
var _yank_t := 0.0
var _rope_tail: MeshInstance3D
var _bell_rope: Node3D
var _surges: Array = []           # forces that slosh in and out through the breach
var _surge_t := 0.0
var _fleet: Array = []            # [{node, x, z, go, speed}]
var _papa7: Node3D
var keeper7: Node3D
var _search: SpotLight3D
var ending: Ch7Ending


func _init() -> void:
	number = 7
	title_text = "Chapter 7 — The Last Light"
	checkpoints = [
		{"idx": R6_SEA, "s": C6_START_S, "name": "The sea wall"},
		{"idx": R6_HIGH, "s": 0.4, "name": "The high street"},
		{"idx": R6_LANES, "s": 0.4, "name": "The lanes"},
		{"idx": R6_SQUARE, "s": 0.4, "name": "The square"},
		{"idx": R6_NAVE, "s": 0.4, "name": "The church"},
		{"idx": R6_TOWER, "s": 0.2, "name": "The bell rope"},
	]
	pars = [50, 80, 85, 50, 40, 100]
	cp_beats = {1: ["wall"], 2: ["street"], 3: ["lanes"], 4: ["square"], 5: ["church", "tower"]}
	_route = [
		[R6_SEA, 0.0, 30.0, 0.0],
		[R6_HIGH, 0.0, 40.0, 0.0],
		[R6_LANES, 0.0, 2.5, -1.2], [R6_LANES, 2.5, 28.0, -2.3], [R6_LANES, 28.0, 40.0, -0.8],
		[R6_SQUARE, 0.0, 3.0, 0.0], [R6_SQUARE, 3.0, 10.5, 1.4], [R6_SQUARE, 10.5, 20.0, 0.0],
		[R6_NAVE, 0.0, 20.0, 0.0], [R6_TOWER, 0.0, 10.0, 0.0],
	]


func _build_systems() -> void:
	super()
	# a full gale off the sea, rain in sheets, and the paper never dries
	weather.cycle = [["storm", 999.0]]
	weather.set_kind("storm")
	ctl.rain_scale = 0.4
	ctl.air_dry = 0.0
	audio.add_bed("amb_rain_open")


## It's always the storm, and always night.
func _apply_option(key: String, value: String, store := true) -> void:
	super(key, value, store)
	if key == "weather":
		weather.set_kind("storm")
	if key == "time" and not night:
		set_night(true)


func _make_intro() -> Ch1Intro:
	return Ch7Intro.new()


func _swell_for(idx: int) -> Vector2:
	match idx:
		R6_SEA: return Vector2(0.05, 2.4)
		R6_HIGH, R6_LANES: return Vector2(0.016, 1.8)
		R6_SQUARE: return Vector2(0.024, 2.0)
		_: return Vector2(0.005, 1.4)


func _build_course() -> void:
	super()
	# the sea surges in through the breach and drains out again: a push one
	# way, then the other, up the high street, along the lanes, round the square
	_surges.clear()
	var R := course.reaches
	for spec: Array in [[R6_SEA, 22.0, 0.12], [R6_HIGH, 6.0, 0.14], [R6_HIGH, 20.0, 0.14], [R6_HIGH, 33.0, 0.12],
			[R6_LANES, 10.0, 0.1], [R6_LANES, 22.0, 0.1], [R6_SQUARE, 8.0, 0.08]]:
		var rr: WaterCourse.Reach = R[spec[0]]
		var f := course.add_force(_xz(rr.point(spec[1], 0.0)), 5.0, Vector2.ZERO)
		f.set_meta("dir", rr.dir * float(spec[2]))
		f.set_meta("lag", float(spec[1]) * 0.06 + float(spec[0]) * 0.8)
		_surges.append(f)
	# the gale: the wall and the houses keep the worst of it off
	R[R6_SEA].wind = 0.32
	R[R6_HIGH].wind = 0.22
	R[R6_SQUARE].wind = 0.3
	# no ebb or flood pushing about the back lanes tonight
	for f: WaterCourse.Force in _flood:
		f.set_meta("push", Vector2.ZERO)


func _build_environment() -> void:
	super()
	_base_fog = 0.016
	env.fog_density = _base_fog
	env.fog_light_color = Color(0.1, 0.12, 0.16)
	env.adjustment_saturation = 0.6


## A storm night: no moon, only lightning, the launch's lamp, and lit windows.
func set_night(on: bool) -> void:
	super(on)
	if on:
		# what light the moon gets through the cloud, low behind the boat
		sun.rotation_degrees = Vector3(-38, 175, 0)
		sun.light_color = Color(0.62, 0.7, 0.9)
		sun.light_energy = _sun_energy()
		env.ambient_light_energy = 0.6
		env.ambient_light_color = Color(0.5, 0.56, 0.68)
		env.tonemap_exposure = 2.0
	# nobody has lived in Saltmere for fifty years: no lit windows
	if Buildings._interior:
		Buildings._interior.emission_energy_multiplier = 0.05


func _sun_energy() -> float:
	return 0.55 if night else _base_sun


func _sky_energy() -> float:
	return 0.3 if night else 1.0


func _menu_audio() -> void:
	audio.play_music("music_lastlight", 0.45)
	_set_beds({"amb_sea": 0.8, "amb_wind": 0.7, "amb_rain_open": 0.6})


func _menu_camera(_dt: float) -> void:
	var a := _menu_t * 0.04
	cam.shot(LAUNCH + Vector3(-4.0 + sin(a) * 1.5, 2.6, 6.5), Vector3(8.0, 3.0, -60.0), 0.0, 50.0)


# ------------------------------------------------------------------ world

func _build_world() -> void:
	super()
	# Nell keeps the tin; there's nothing on the end of the rope tonight but rope
	if _rope:
		_rope.visible = false
	if _tin:
		_tin.queue_free()
	_tin = null
	_rope = null
	if _bell:
		_bell_rope = _bell.get_node_or_null("Rope")
	_rope_tail = MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.022
	cm.bottom_radius = 0.022
	cm.height = 1.0
	cm.radial_segments = 6
	cm.rings = 1
	_rope_tail.mesh = cm
	_rope_tail.material_override = Mats.std(Color(0.66, 0.57, 0.42), 0.9)
	_rope_tail.visible = false
	add_child(_rope_tail)
	var tw: WaterCourse.Reach = course.reaches[R6_TOWER]
	var door := _xz(tw.point(tw.length - 0.15, 0.0))
	var rt := Vector2(tw.right.x, tw.right.y)
	colliders.capsule(door - rt * 1.4, door + rt * 1.4, 0.12, 1.0, "door")
	# storm water: churned grey-green, not black
	for m: ShaderMaterial in Mats.waters:
		m.set_shader_parameter("murk", Color(0.2, 0.25, 0.26))
	var wm: Material = Mats.waters.back()
	var outer := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(840.0, 560.0)
	outer.mesh = pm
	outer.material_override = wm
	outer.position = Vector3(20.0, TIDE_LOW, 320.0)
	outer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	outer.name = "Water_outer"
	add_child(outer)
	_sea_meshes.append(outer)
	_build_fleet()
	ending = Ch7Ending.new()
	ending.name = "Ending"
	ending.chapter = self
	add_child(ending)
	ending.build_lighthouse()
	_set_tide(STORM_Y)


## Nell's launch at anchor outside the breach, her lamp on the gap in the wall.
func _build_kestrel6(world: Node3D) -> void:
	kestrel = BoatKit.launch(Color(0.82, 0.8, 0.72), Color(0.45, 0.22, 0.1), 4, false)
	world.add_child(kestrel)
	_kes_yaw = 0.25
	kestrel.position = LAUNCH
	kestrel.rotation.y = _kes_yaw
	keeper7 = BoatKit.keeper()
	kestrel.add_child(keeper7)
	keeper7.position = Vector3(0.25, 0.0, 1.55)
	keeper7.rotation.y = PI
	var ll := keeper7.find_child("LanternLight", true, false) as OmniLight3D
	if ll:
		ll.light_energy = 0.5
	mira = PersonKit.make("mira")
	mira.name = "Mira"
	kestrel.add_child(mira)
	mira.position = Vector3(-0.35, 0.0, 0.35)
	mira.rotation.y = PI
	PersonKit.pose(mira, "stand")
	papa = null
	# the launch's searchlight, on the cuddy roof, trained on the breach
	_search = SpotLight3D.new()
	_search.position = Vector3(0.0, 0.95, -0.6)
	_search.light_color = Color(1.0, 0.93, 0.8)
	_search.light_energy = 5.0
	_search.spot_range = 45.0
	_search.spot_angle = 16.0
	_search.spot_attenuation = 0.6
	_search.shadow_enabled = true
	kestrel.add_child(_search)
	var lamp := MeshInstance3D.new()
	var lc := CylinderMesh.new()
	lc.top_radius = 0.09
	lc.bottom_radius = 0.11
	lc.height = 0.16
	lamp.mesh = lc
	var lm := StandardMaterial3D.new()
	lm.albedo_color = Color(0.2, 0.2, 0.2)
	lm.emission_enabled = true
	lm.emission = Color(1.0, 0.92, 0.75)
	lm.emission_energy_multiplier = 0.8
	lamp.material_override = lm
	lamp.position = Vector3(0.0, 0.9, -0.6)
	lamp.rotation.x = PI * 0.5
	kestrel.add_child(lamp)
	colliders.capsule(_xz(LAUNCH) + Vector2(sin(_kes_yaw), cos(_kes_yaw)) * 2.4, _xz(LAUNCH) - Vector2(sin(_kes_yaw), cos(_kes_yaw)) * 2.4, 0.9, 0.6, "launch")


func _aim_search() -> void:
	if _search == null:
		return
	var at := course.reaches[R6_SEA].point(26.0, 0.0, 0.0)
	if ctl and ctl.where and ctl.where.idx == R6_SEA and state == "play":
		at = ctl.pos
	var from := _search.global_position
	if from.distance_to(at) > 0.5:
		_search.look_at(at, Vector3.UP)


func _build_fleet() -> void:
	_fleet.clear()
	for i in FLEET.size():
		var spec: Array = FLEET[i]
		var n: Node3D
		if i == RINGS - 1:
			n = make_kestrel()
			_papa7 = n.get_node("Papa")
			_papa7.position = Vector3(0.55, 0.74, 0.6)
			_papa7.rotation.y = PI
			PersonKit.pose(_papa7, "stand")
		else:
			n = BoatKit.fishing_boat(spec[2], spec[1], spec[3])
			BoatKit.name_boat(n, spec[0], spec[2], spec[1])
		n.name = "Fleet%d" % i
		add_child(n)
		n.visible = false
		# masthead and deck lights, and the red and green running lights
		for l: Array in [[Vector3(0, 4.2, -0.9), Color(1, 0.95, 0.85), 2.5, 9.0], [Vector3(-1.3, 1.15, -0.8), Color(1.0, 0.1, 0.05), 0.6, 2.0], [Vector3(1.3, 1.15, -0.8), Color(0.1, 1.0, 0.3), 0.6, 2.0]]:
			var bulb := MeshInstance3D.new()
			var bs := SphereMesh.new()
			bs.radius = 0.07
			bs.height = 0.14
			bulb.mesh = bs
			var m := StandardMaterial3D.new()
			m.albedo_color = l[1]
			m.emission_enabled = true
			m.emission = l[1]
			m.emission_energy_multiplier = 6.0
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			bulb.material_override = m
			bulb.position = l[0]
			n.add_child(bulb)
			var ol := OmniLight3D.new()
			ol.position = l[0]
			ol.light_color = l[1]
			ol.light_energy = l[2]
			ol.omni_range = l[3]
			n.add_child(ol)
		_fleet.append({"node": n, "x": 140.0, "z": FLEET_Z + i * 1.5, "go": false, "speed": 4.0, "stop": i == RINGS - 1})


func _step_fleet(dt: float) -> void:
	for f: Dictionary in _fleet:
		if not f.go:
			continue
		var n: Node3D = f.node
		var p := Vector3(f.x, 0.0, f.z)
		var yaw := PI * 0.5
		if f.stop and f.x < KES_STOP.x + 40.0:
			# the Kestrel turns in under the wall to the launch
			var to := KES_STOP - p
			to.y = 0.0
			var d := to.length()
			var sp: float = f.speed * clampf(d / 10.0, 0.0, 1.0)
			if d > 0.05:
				p += to / d * minf(sp * dt, d)
				yaw = lerp_angle(n.rotation.y, atan2(-to.x, -to.z), 1.0 - exp(-dt * 0.8))
			else:
				yaw = n.rotation.y
			f.x = p.x
			f.z = p.z
		else:
			f.x = float(f.x) - float(f.speed) * dt
			p.x = f.x
		var s3 := Swell.at(p.x, p.z)
		n.visible = f.x > -170.0
		n.position = Vector3(p.x, tide + s3.x * 0.8, p.z)
		n.rotation = Vector3(atan(s3.z) * 0.5, yaw, -atan(s3.y) * 0.5)


# --------------------------------------------------------------- gameplay

func _build_gameplay() -> void:
	var R := course.reaches
	var props := Node3D.new()
	props.name = "Props"
	add_child(props)
	var star_cols := [Color(1.0, 0.45, 0.55), Color(0.35, 0.65, 1.0), Color(1.0, 0.8, 0.2), Color(0.5, 0.9, 0.5), Color(0.8, 0.55, 1.0), Color(1.0, 0.6, 0.25)]
	var spots := [[R6_SEA, 12.0, -0.8], [R6_SEA, 24.0, 0.6], [R6_HIGH, 9.0, 0.9], [R6_HIGH, 21.0, -0.9], [R6_HIGH, 31.0, 0.5],
		[R6_LANES, 12.0, -2.3], [R6_LANES, 25.0, -2.0], [R6_SQUARE, 6.0, 2.6], [R6_SQUARE, 14.0, -1.8], [R6_NAVE, 6.0, 0.6], [R6_NAVE, 11.0, -0.5]]
	for i in spots.size():
		var sp: Array = spots[i]
		var rr: WaterCourse.Reach = R[sp[0]]
		_lucky_star(props, rr.point(sp[1], sp[2], 0.0), star_cols[i % star_cols.size()], "c7star%d" % (i + 1))
	# storm wrack: twigs, weed and splinters washed in through the breach
	debris = DebrisField.new()
	debris.name = "Debris"
	add_child(debris)
	debris.setup(course, colliders, 22)
	debris.add_floater(Props.twig_mesh(), 0.05, 0.007, R6_SEA, R6_SQUARE, 0.003, Vector3(0.5, 0.5, 0.1))


func _duck_spec() -> Array:
	return []                 # every duck on the coast has more sense than to be out tonight


func _sea_tide() -> Array:
	return []


func _set_tide(y: float) -> void:
	super(y)
	for f: Dictionary in _fleet:
		var n: Node3D = f.node
		n.position.y = y


func _tide_for_cp(_cp: int) -> void:
	rising = false
	rise_t = 0.0
	_tin_hooked = true
	_apply_rise()


func _apply_rise() -> void:
	_set_tide(STORM_Y)
	for f: WaterCourse.Force in _flood:
		f.push = Vector2.ZERO


# ------------------------------------------------------------------ frame

func start_play(cp := 0, reset_run := false, keep_pos := false) -> void:
	super(cp, reset_run, keep_pos)
	if not night:
		set_night(true)
	if weather.kind != "storm":
		weather.set_kind("storm")
	if ending and not keep_pos:
		ending.reset()
	_hooked = false
	_armed = true
	_yank_t = 0.0
	_rope_tail.visible = false
	if reset_run or cp < 5:
		rings = 0
		for f: Dictionary in _fleet:
			f.go = false
			f.x = 140.0
			(f.node as Node3D).visible = false
	_update_crayon_label()


func _physics_process(dt: float) -> void:
	super(dt)
	# the surge: in through the breach, and out again
	_surge_t += dt
	for f: WaterCourse.Force in _surges:
		var ph := _surge_t * TAU / 9.0 - float(f.get_meta("lag"))
		var k := sin(ph)
		k = signf(k) * pow(absf(k), 0.6)
		f.push = (f.get_meta("dir") as Vector2) * k
	if state != "play" or ctl.where == null:
		return
	var w := ctl.where
	var anchor := _rope_anchor()
	var to := anchor - ctl.pos
	to.y = 0.0
	var dist := to.length()
	if not _hooked:
		if w.idx == R6_TOWER and dist < HOOK_D:
			_hook()
		return
	if rings >= RINGS:
		return
	# the rope: slack under the bell, then it pulls you back to it
	if dist > SLACK:
		var pull := minf(ROPE_K * (dist - SLACK), 0.45)
		ctl.ext_accel += to / dist * pull
	if _yank_t > 0.0:
		_yank_t -= dt
		if dist > 0.15:
			ctl.ext_accel += to / dist * 1.4
	if _armed and dist > RING_D:
		_ring()
	elif not _armed and dist < REARM_D:
		_armed = true
		if not benchmark and rings < RINGS:
			hud.flash("Under the bell again — now haul!", 1.6)


## On the rope: haul back down the aisle, then let it drag you in again.
func _autopilot_dir() -> Vector3:
	if _hooked and rings < RINGS:
		var tr: WaterCourse.Reach = course.reaches[R6_TOWER]
		var back := Vector3(-tr.dir.x, 0, -tr.dir.y)
		if not _armed:
			return Vector3.ZERO
		var lat := Vector3(tr.right.x, 0, tr.right.y) * clampf(-ctl.where.d * 10.0, -0.6, 0.6) if ctl.where else Vector3.ZERO
		return (back + lat).limit_length(1.0)
	return super()


func _rope_anchor() -> Vector3:
	var tr: WaterCourse.Reach = course.reaches[R6_TOWER]
	return tr.point(BELL_S, 0.0, 0.0)


func _hook() -> void:
	_hooked = true
	_armed = true
	audio.sfx("sfx_squeak", -8.0, 0.1)
	if benchmark:
		return
	hud.title("The bell rope", "Paddle away to haul on it", 3.0)
	hud.say("The rope's tail is floating in the water, and the paper boat's bow catches in it. Paddle back down the aisle and haul — the old bell's heavy, and it will pull you back each time.", 6.0)


func _ring() -> void:
	_armed = false
	_yank_t = 1.1
	rings += 1
	_bell_swing = 0.55
	audio.sfx("sfx_bell", 0.0, 0.0)
	get_tree().create_timer(1.6).timeout.connect(func(): audio.sfx("sfx_bell", -9.0, 0.0))
	ctl.impulse(Vector3.ZERO, 0.6)
	var f: Dictionary = _fleet[rings - 1]
	f.go = true
	f.x = 90.0
	_update_crayon_label()
	if benchmark:
		print("  bell: ring %d at %.1f s" % [rings, play_time])
	else:
		var names := ["the Mary Ann", "the Puffin", "the Harvest Moon", "the Kestrel"]
		if rings < RINGS:
			hud.title("Ring!", "%d of %d" % [rings, RINGS], 2.0)
			hud.flash("Far out in the dark a masthead light turns for home — %s." % names[rings - 1], 3.0)
		else:
			hud.title("Ring!", "4 of 4", 2.0)
			hud.flash("And last of all — the Kestrel!", 3.0)
	if rings >= RINGS:
		get_tree().create_timer(2.2).timeout.connect(func():
			if state == "play":
				_begin_outro())


func _process(dt: float) -> void:
	super(dt)
	_step_fleet(dt)
	_aim_search()
	# the rope's tail, from where it hangs down the shaft to the boat's bow
	if _rope_tail:
		var show := _hooked and (state == "play" or state == "outro")
		_rope_tail.visible = show
		if show:
			var a := _rope_anchor()
			var top := Vector3(a.x, tide + 1.0, a.z)
			var b := ctl.pos + Vector3(sin(ctl.heading), 0.0, cos(ctl.heading)) * 0.05 + Vector3(0, 0.03, 0)
			var mid := (top + b) * 0.5
			var len_ := top.distance_to(b)
			_rope_tail.position = mid
			var up := (top - b).normalized()
			var side := up.cross(Vector3.FORWARD)
			if side.length() < 0.01:
				side = up.cross(Vector3.RIGHT)
			side = side.normalized()
			_rope_tail.basis = Basis(side, up * len_, side.cross(up).normalized())


func _check_world_events(_dt: float) -> void:
	var w := ctl.where
	if w == null:
		return
	for c: Dictionary in crayons:
		if not c.got and Vector2(ctl.pos.x, ctl.pos.z).distance_to(Vector2(c.pos.x, c.pos.z)) < 0.16:
			c.got = true
			c.node.visible = false
			audio.sfx("sfx_pickup", -7.0, 0.02)
			if not benchmark:
				hud.flash("A lucky star — %d of %d" % [_star_count(), _star_total()], 2.0)
	ctl.sheltered = in_tunnel()
	_update_crayon_label()
	_beat("wall", w.idx == R6_SEA and w.s > 12.0, "The gap in the sea wall. Nell keeps the launch's lamp on it, and the sea comes surging through — in, and out again. Ride it in.")
	_beat("street", w.idx == R6_HIGH and w.s > 3.0, "The high street, deep tonight: the storm has pushed the sea right over the doorsteps. Every wave that comes through the breach runs up the street, then drains back.")
	_beat("lanes", w.idx == R6_LANES and w.s > 1.0, "Fish Lane. The water's over the cobbles tonight — keep left of the ropewalk, out of the wind.")
	_beat("square", w.idx == R6_SQUARE and w.s > 1.5, "The square. The market cross is a black shape in the lightning, and the church door stands open.")
	_beat("church", w.idx == R6_NAVE and w.s > 1.0, "Inside the church at last, out of the wind. The rain roars on the roof. Down the aisle to the tower.")
	_beat("tower", w.idx == R6_TOWER and w.s > 0.1, "The tower. Up in the dark the bell, and the rope coming down the shaft — its tail lying in the water. Catch it!")


func in_tunnel() -> bool:
	if ctl == null or ctl.where == null:
		return false
	var i := ctl.where.idx
	return i == R6_NAVE or i == R6_TOWER


func _update_crayon_label() -> void:
	if hud == null or hud.crayon_label == null:
		return
	hud.crayon_label.text = "Stars  %d / %d     Bell  %d / %d" % [_star_count(), _star_total(), rings, RINGS]


func journey() -> float:
	if ctl.where == null:
		return 0.0
	var tr: WaterCourse.Reach = course.reaches[R6_TOWER]
	return clampf(ctl.where.progress / (tr.start_s + BELL_S), 0.0, 1.0)


func _cp_journey() -> float:
	var c: Dictionary = checkpoints[_cp]
	var r: WaterCourse.Reach = course.reaches[c.idx]
	var tr: WaterCourse.Reach = course.reaches[R6_TOWER]
	return clampf((r.start_s + c.s) / (tr.start_s + BELL_S), 0.0, 1.0)


func _audio_zones() -> void:
	if state == "menu":
		return
	var n := course.reaches[ctl.hint].name if ctl.hint >= 0 else "sea"
	var v := {}
	match n:
		"sea":
			v = {"amb_sea": 1.0, "amb_wind": 0.8, "amb_rain_open": 0.8}
		"highstreet", "lanes", "square":
			v = {"amb_sea": 0.55, "amb_wind": 0.6, "amb_rain_open": 0.9, "amb_brook": 0.3}
		"nave", "tower":
			v = {"amb_channel": 0.6, "amb_sea": 0.25, "amb_rain_open": 0.35}
	_set_beds(v)
	if state == "play" and not benchmark:
		audio.zone_music("lastlight", 0.3)
	audio.echo(in_tunnel())


# ------------------------------------------------------------------ ending

func _begin_outro() -> void:
	_rate_stretch(_cp)
	state = "outro"
	ctl.invulnerable = true
	ctl.state = "frozen"
	hud.set_play_ui(false)
	SaveGame.clear_progress()
	if benchmark:
		print("  bell: rung %d times, the fleet is home" % rings)
	ending.play_outro()


## Called by the ending once the credits and the coda are done.
func finish_chapter() -> void:
	state = "end"
	var mins := int(play_time) / 60
	var secs := int(play_time) % 60
	var best: float = SaveGame.get_value("record", "best_time_7", 0.0)
	var new_best := best <= 0.0 or play_time < best
	if new_best and not benchmark:
		SaveGame.set_value("record", "best_time_7", play_time, false)
	SaveGame.set_value("record", "chapters", maxi(int(SaveGame.get_value("record", "chapters", 0)), 7), false)
	SaveGame.set_value("record", "finished", true, false)
	SaveGame.set_value("record", "stars_best_7", maxi(int(SaveGame.get_value("record", "stars_best_7", 0)), _star_count()))
	hud.show_end("The fleet is home%s\n\nTime  %d:%02d     Paper  %d%%     Lucky stars  %d / %d\n\n%s\n\nThe End.  Thank you for playing Paper Sea." % [
		"  (best time)" if new_best else "", mins, secs, int((1.0 - ctl.wet) * 100.0), _star_count(), _star_total(), _bank_run()])
	if benchmark:
		_show_bench()


## The fleet as it comes home past the wall: spaced out along the coast for
## the outro, the Kestrel last of all.
func place_fleet_for_outro() -> void:
	for i in _fleet.size():
		var f: Dictionary = _fleet[i]
		f.go = true
		f.x = -26.0 + i * 17.0 if i < RINGS - 1 else 62.0
		f.z = FLEET_Z + i * 1.5
		f.speed = 3.2 if i < RINGS - 1 else 4.5
	_step_fleet(0.0)
