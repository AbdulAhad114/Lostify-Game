class_name PaperRun
extends Chapter2
## Paper Run: the endless sea.
##
## The water is laid down a stretch at a time ahead of the boat and cleared
## away behind it, so the run never ends. The further out the boat gets, the
## faster the tide runs, the closer the hazards crowd and the bigger the
## swell. Rocks, storm wreckage, buoys and gulls block the way; trails of
## lucky stars lead through them. Two finds help for a while:
##   a stub of candle wax  seals the paper: no soaking, no creasing, no capsize
##   a fridge magnet        pulls in every lucky star nearby
## Score: metres travelled + 10 for each lucky star. When the boat goes down
## the run is over, though once a run you may spend banked stars to keep going.

const AHEAD := 60.0              # water laid ahead of the boat, metres
const BEHIND := 18.0             # hazards cleared once this far behind
const RAMP := 1200.0             # metres to reach the hardest sea
const PICK_R := 0.14
const MAGNET_R := 1.4
const WAX_T := 10.0
const MAGNET_T := 12.0
const CONTINUE_COST := 5
const MILESTONE := 250.0
const WRECKAGE := [
	# id, scale, collider radius, lies on its side
	["wooden_crate_01", 1.0, 0.36, false],
	["Barrel_01", 0.8, 0.3, true],
	["plastic_jerrycan", 0.9, 0.2, true],
	["old_tyre", 0.9, 0.28, false],
	["cardboard_box_01", 0.9, 0.27, false],
	["plastic_crate_01", 1.1, 0.24, false],
]
const STAR_COLS := [Color(1.0, 0.45, 0.55), Color(0.35, 0.65, 1.0), Color(1.0, 0.8, 0.2), Color(0.5, 0.9, 0.5), Color(0.8, 0.55, 1.0), Color(1.0, 0.6, 0.25)]

var distance := 0.0
var stars_got := 0
var _gen := RandomNumberGenerator.new()
var _dir_a := 0.0
var _chunks: Array = []          # one per reach: what was laid out on it
var _world: Node3D
var _props: Node3D
var _sea: MeshInstance3D
var _far: MeshInstance3D
var _pickups: Array = []         # [{node, pos, kind, got}]
var _wax := 0.0
var _magnet := 0.0
var _continued := false
var _over := false
var _booted := false
var _next_mark := MILESTONE
var _banked_stars := 0
var _banked_m := 0
var _star_n := 0
var _glow := 0.16
var _scene_n := 0                # landmarks laid so far (they take turns)
var first_loss_m := -1.0         # where the boat first went down (tests)
var _meter: Label                # the big distance counter


func _init() -> void:
	number = 0
	title_text = "Paper Run"
	checkpoints = [{"idx": 0, "s": 1.0, "name": "Paper Run"}]
	cp_beats = {}
	pars = []
	_route = []


func _make_intro() -> Ch1Intro:
	return Ch1Intro.new()


func start_pos() -> Vector3:
	return course.reaches[0].point(1.0, 0.0)


# ------------------------------------------------------------------ course

func _build_course() -> void:
	course.reaches.clear()
	course.total_length = 0.0
	_dir_a = 0.0
	var r := course.add("run", Vector2(0, 0), Vector2(0, -16), SEA_Y, SEA_Y, 1.8, 0.45)
	_dress(r, 0.0)
	while course.total_length < AHEAD:
		_extend()


func _dress(r: WaterCourse.Reach, lv: float) -> void:
	r.open = true
	r.cam_scale = 2.4
	r.cam_left = 3.0
	r.cam_right = 3.0
	r.bank = 1.0
	r.wind = lerpf(0.8, 1.0, lv)
	r.eddy = lerpf(0.8, 1.6, lv)
	r.rain = 1.0


## Lay down the next stretch of sea: a slow wander left and right, never
## doubling back.
func _extend() -> WaterCourse.Reach:
	var last: WaterCourse.Reach = course.reaches[course.reaches.size() - 1]
	var lv := clampf(course.total_length / RAMP, 0.0, 1.0)
	_dir_a = clampf(_dir_a + _gen.randf_range(-0.5, 0.5), -0.7, 0.7)
	var d := Vector2(sin(_dir_a), -cos(_dir_a))
	var L := _gen.randf_range(12.0, 18.0)
	var hw := _gen.randf_range(1.6, 2.4) * lerpf(1.0, 0.72, lv)
	var r := course.add("run", last.b, last.b + d * L, SEA_Y, SEA_Y, hw, lerpf(0.5, 0.95, lv))
	_dress(r, lv)
	return r


func _swell_for(idx: int) -> Vector2:
	var lv := 0.0
	if idx >= 0 and idx < course.reaches.size():
		lv = clampf(course.reaches[idx].start_s / RAMP, 0.0, 1.0)
	return Vector2(lerpf(0.018, 0.05, lv), lerpf(1.9, 2.6, lv))


# ------------------------------------------------------------------ world

func _build_world() -> void:
	critters = Critters.new()
	critters.name = "Critters"
	add_child(critters)
	wildlife = Wildlife.new()
	wildlife.name = "Wildlife"
	wildlife.course = course
	add_child(wildlife)
	traffic = BoatTraffic.new()
	traffic.name = "Boats"
	traffic.colliders = colliders
	traffic.wildlife = wildlife
	add_child(traffic)
	_world = Node3D.new()
	_world.name = "World"
	add_child(_world)
	_build_water(_world)


## A sea that travels with the boat: a finely divided patch around it (the
## water shader works in world space, so moving it shows no seam) and a flat
## sea out to the horizon, sunk below the deepest trough.
func _build_water(world: Node3D) -> void:
	var m := Mats.water(1.0, Vector2(0.06, -0.12), Color(0.05, 0.1, 0.12))
	m.set_shader_parameter("wave_tile", 0.9)
	m.set_shader_parameter("wave_strength", 0.35)
	m.set_shader_parameter("absorb", Vector3(3.0, 1.6, 1.2))
	m.set_shader_parameter("streaks", 0.15)
	var near := PlaneMesh.new()
	near.size = Vector2(64, 96)
	near.subdivide_width = 104
	near.subdivide_depth = 156
	_sea = MeshInstance3D.new()
	_sea.mesh = near
	_sea.material_override = m
	_sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sea.name = "Water_sea"
	world.add_child(_sea)
	var far := PlaneMesh.new()
	far.size = Vector2(1400, 1400)
	_far = MeshInstance3D.new()
	_far.mesh = far
	_far.material_override = m
	_far.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_far.name = "Water_far"
	world.add_child(_far)
	_follow_sea(Vector3.ZERO)


func _follow_sea(p: Vector3) -> void:
	# snap to the grid spacing so the vertices never swim
	var g := 64.0 / 104.0
	var at := Vector3(snappedf(p.x, g), SEA_Y, snappedf(p.z - 20.0, g))
	if _sea:
		_sea.position = at
	if _far:
		_far.position = Vector3(at.x, SEA_Y - 0.09, at.z)


# --------------------------------------------------------------- gameplay

func _build_systems() -> void:
	super()
	_meter = Label.new()
	_meter.add_theme_font_size_override("font_size", 40)
	_meter.add_theme_color_override("font_color", Color(1, 1, 1, 0.95))
	_meter.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.5))
	_meter.add_theme_constant_override("shadow_offset_y", 2)
	_meter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_meter.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_meter.anchor_left = 0.3
	_meter.anchor_right = 0.7
	_meter.offset_left = 0
	_meter.offset_right = 0
	_meter.offset_top = 52
	_meter.offset_bottom = 104
	_meter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(_meter)


func _build_gameplay() -> void:
	_props = Node3D.new()
	_props.name = "Props"
	add_child(_props)
	debris = DebrisField.new()
	debris.name = "Debris"
	add_child(debris)
	debris.setup(course, colliders, 7)
	for i in course.reaches.size():
		_populate(i)


## Lay out one reach's hazards, stars and finds. Every row leaves a way
## through: a pair of hazards is always at least a boat's width apart.
func _populate(i: int) -> void:
	var r: WaterCourse.Reach = course.reaches[i]
	var ch := {"idx": i, "nodes": [], "shapes": [], "stars": [], "float": [], "boats": [], "gulls": [], "pickups": []}
	_chunks.append(ch)
	var hw := r.hw(0.0)
	if i == 0:
		_star_trail(ch, r, 5.0, 0.0, 6, [])
		return
	var lv := clampf(r.start_s / RAMP, 0.0, 1.0)
	var taken: Array = []
	var s := 1.5
	while s < r.length - 1.0:
		var d1 := _gen.randf_range(-hw + 0.35, hw - 0.35)
		_hazard(ch, r, s, d1, lv, taken)
		if _gen.randf() < 0.2 + 0.4 * lv:
			var d2 := d1 + (1.0 if d1 < 0.0 else -1.0) * _gen.randf_range(1.6, 2.0)
			if absf(d2) < hw - 0.3:
				_hazard(ch, r, s + _gen.randf_range(-0.3, 0.3), d2, lv, taken)
		s += _gen.randf_range(2.2, 3.2) * lerpf(1.0, 0.75, lv)
	_star_trail(ch, r, _gen.randf_range(1.0, 4.0), _gen.randf_range(-hw * 0.6, hw * 0.6), _gen.randi_range(5, 8), taken)
	if i % 5 == 3:
		_pickup(ch, r, taken, "wax" if _gen.randf() < 0.5 else "magnet")
	if i % 6 == 4:
		# a fishing boat moored off the edge of the way: scenery, and a wall
		var side := -1.0 if _gen.randf() < 0.5 else 1.0
		var fb := BoatKit.fishing_boat(_gen.randf_range(7.0, 8.0), [Color(0.12, 0.28, 0.5), Color(0.55, 0.12, 0.1), Color(0.15, 0.35, 0.25)][i % 3], i)
		ch.boats.append(traffic.add_moored(fb, r.point(r.length * 0.5, side * (hw + 2.2)), atan2(r.dir.x, r.dir.y), 1.3))
	var filming := OS.get_cmdline_user_args().has("--only=scenery")
	if (i % 5 == 2 and i % 6 != 4) or (filming and i % 6 != 4):
		# a landmark from a chapter you've finished, off to one side
		var sets := RunScenery.unlocked(autotest or filming)
		if not sets.is_empty():
			var st: Array = sets[_scene_n % sets.size()]
			_scene_n += 1
			var off := {"pier": 4.8, "kestrel": 5.5, "ice": 6.5, "regatta": 3.2, "stack": 7.0, "spire": 6.5, "light": 7.5}
			var sd := -1.0 if _scene_n % 2 == 0 else 1.0      # (not from _gen: the hazards stay as they were)
			var at := r.point(r.length * 0.5, sd * (hw + float(off.get(st[1], 6.0))), 0.0)
			ch.landmark_node = RunScenery.build(self, String(st[1]), at, atan2(r.dir.x, r.dir.y), ch)
			ch.landmark_id = String(st[1])
			ch.landmark = String(st[2])
	if i % 4 == 2:
		# a gull riding the swell: it takes off as the boat comes near, and
		# the downdraught of its wings heels the boat
		var gp := r.point(_gen.randf_range(3.0, r.length - 3.0), _gen.randf_range(-hw * 0.5, hw * 0.5), 0.0)
		ch.gulls.append(wildlife.add_gull(gp, _gen.randf() * TAU, gp + Vector3(_gen.randf_range(-8, 8), 6.0, _gen.randf_range(-12, -4)), 1.4, gp))


func _hazard(ch: Dictionary, r: WaterCourse.Reach, s: float, d: float, lv: float, taken: Array) -> void:
	var p := r.point(s, d)
	var c2 := Vector2(p.x, p.z)
	var yaw := _gen.randf() * TAU
	var roll := _gen.randf()
	var rad := 0.3
	if roll < 0.28 + 0.12 * lv:
		# a rock awash: a scanned shore rock bedded in the sea floor
		var sc := _gen.randf_range(0.06, 0.085)
		var n := Scans.place(_world, "coast_land_rocks_03", p, yaw, sc, 0.4)
		ch.nodes.append(n)
		var ax := Vector2(cos(yaw), -sin(yaw))
		var half := 3.4 * sc
		ch.shapes.append(colliders.capsule(c2 - ax * half, c2 + ax * half, 2.2 * sc, 1.0, "rock"))
		rad = half + 2.2 * sc
	elif roll < 0.42:
		# a channel marker, leaning and bobbing
		var hold := Node3D.new()
		_world.add_child(hold)
		var m := Scans.make("lateral_sea_marker", 0.3)
		hold.add_child(m)
		m.position.y = -0.45
		ch.nodes.append(hold)
		var f := {"node": hold, "pos": p, "yaw": yaw, "ph": _gen.randf() * 10.0}
		_floating.append(f)
		ch.float.append(f)
		ch.shapes.append(colliders.circle(c2, 0.32, 1.0, "buoy"))
		rad = 0.32
	else:
		# storm wreckage riding the swell
		var w: Array = WRECKAGE[_gen.randi() % WRECKAGE.size()]
		var hold := Node3D.new()
		_world.add_child(hold)
		var m := Scans.make(String(w[0]), float(w[1]), false)
		hold.add_child(m)
		var b := Scans.bounds(m)
		if w[3]:
			m.rotation.z = PI * 0.5
			m.position.y = -b.size.x * float(w[1]) * 0.25
		else:
			m.position.y = -b.position.y * float(w[1]) - b.size.y * float(w[1]) * 0.4
		ch.nodes.append(hold)
		var f := {"node": hold, "pos": p, "yaw": yaw, "ph": _gen.randf() * 10.0}
		_floating.append(f)
		ch.float.append(f)
		ch.shapes.append(colliders.circle(c2, float(w[2]), 0.8, "wreck"))
		rad = float(w[2])
	taken.append([Vector2(s, d), rad])


func _clear_of(taken: Array, s: float, d: float, gap: float) -> bool:
	for t: Array in taken:
		if (t[0] as Vector2).distance_to(Vector2(s, d)) < float(t[1]) + gap:
			return false
	return true


## A line of lucky stars weaving across the water, skipping any that would
## sit on a hazard.
func _star_trail(ch: Dictionary, r: WaterCourse.Reach, s0: float, d0: float, n: int, taken: Array) -> void:
	var hw := r.hw(0.0)
	var amp := _gen.randf_range(0.0, 0.7)
	var ph := _gen.randf() * TAU
	var col: Color = STAR_COLS[_gen.randi() % STAR_COLS.size()]
	for k in n:
		var s := s0 + k * 0.55
		if s > r.length - 0.3:
			break
		var d := clampf(d0 + sin(ph + k * 0.6) * amp, -hw + 0.25, hw - 0.25)
		if not _clear_of(taken, s, d, 0.18):
			continue
		_star_n += 1
		_lucky_star(_props, r.point(s, d, 0.0), col, "run%d" % _star_n)
		var c: Dictionary = crayons[crayons.size() - 1]
		var sn := c.node as MeshInstance3D
		sn.scale = Vector3.ONE * 3.2     # big enough to steer for at speed
		c.base_y += 0.006
		var sm := (sn.material_override as StandardMaterial3D)
		sm.emission_energy_multiplier = 0.9
		ch.stars.append(c)


func _pickup(ch: Dictionary, r: WaterCourse.Reach, taken: Array, kind: String) -> void:
	var s := r.length * 0.5
	var d := 0.0
	for k in 8:
		s = _gen.randf_range(2.0, r.length - 2.0)
		d = _gen.randf_range(-r.hw(s) * 0.6, r.hw(s) * 0.6)
		if _clear_of(taken, s, d, 0.3):
			break
	var p := r.point(s, d, 0.0)
	var n := Node3D.new()
	n.name = "Find_" + kind
	_props.add_child(n)
	n.position = p
	var mi := MeshInstance3D.new()
	var mat := StandardMaterial3D.new()
	mat.emission_enabled = true
	if kind == "wax":
		var cm := CylinderMesh.new()
		cm.top_radius = 0.018
		cm.bottom_radius = 0.02
		cm.height = 0.04
		mi.mesh = cm
		mi.position.y = 0.012
		mat.albedo_color = Color(0.96, 0.92, 0.8)
		mat.emission = Color(1.0, 0.85, 0.55)
		mat.emission_energy_multiplier = 0.5
		mat.roughness = 0.35
		var wick := MeshInstance3D.new()
		var wm := CylinderMesh.new()
		wm.top_radius = 0.0015
		wm.bottom_radius = 0.0015
		wm.height = 0.01
		wick.mesh = wm
		wick.position.y = 0.037
		wick.material_override = Mats.std(Color(0.08, 0.06, 0.05), 0.9)
		n.add_child(wick)
	else:
		var tm := TorusMesh.new()
		tm.inner_radius = 0.012
		tm.outer_radius = 0.026
		mi.mesh = tm
		mi.rotation.x = PI * 0.5
		mi.position.y = 0.022
		mat.albedo_color = Color(0.85, 0.1, 0.08)
		mat.emission = Color(1.0, 0.25, 0.2)
		mat.emission_energy_multiplier = 0.45
		mat.metallic = 0.3
		mat.roughness = 0.3
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(mi)
	var pk := {"node": n, "pos": p, "kind": kind, "got": false}
	_pickups.append(pk)
	ch.pickups.append(pk)


## Lay water ahead and clear what is far behind.
func _stream() -> void:
	while course.total_length < distance + AHEAD:
		_extend()
		_populate(course.reaches.size() - 1)
	for ch: Dictionary in _chunks:
		if ch.has("gone"):
			continue
		var r: WaterCourse.Reach = course.reaches[ch.idx]
		if r.start_s + r.length < distance - BEHIND:
			_free_chunk(ch)


func _free_chunk(ch: Dictionary) -> void:
	ch.gone = true
	for n: Node3D in ch.nodes:
		n.queue_free()
	for shp in ch.shapes:
		colliders.shapes.erase(shp)
	for c: Dictionary in ch.stars:
		crayons.erase(c)
		(c.node as Node3D).queue_free()
	for f: Dictionary in ch.float:
		_floating.erase(f)
	for b: Dictionary in ch.boats:
		traffic.remove(b)
	for g: Node3D in ch.gulls:
		wildlife.forget(g)
	for pk: Dictionary in ch.pickups:
		_pickups.erase(pk)
		(pk.node as Node3D).queue_free()
	ch.nodes = []
	ch.shapes = []
	ch.stars = []
	ch.float = []
	ch.boats = []
	ch.gulls = []
	ch.pickups = []


## A fresh sea for a new run.
func _new_sea() -> void:
	for ch: Dictionary in _chunks:
		if not ch.has("gone"):
			_free_chunk(ch)
	_chunks.clear()
	colliders.shapes.clear()
	traffic.clear()
	wildlife.clear()
	crayons.clear()
	_floating.clear()
	_pickups.clear()
	_gen.seed = 77 if autotest else int(Time.get_unix_time_from_system()) ^ randi()
	_build_course()
	for i in course.reaches.size():
		_populate(i)


# ------------------------------------------------------------------ flow

func enter_menu() -> void:
	if not _booted:
		# made to be played: main starts the run as soon as it is loaded
		_booted = true
		state = "menu"
		hud.menu_panel.visible = false
		return
	_bank()
	Engine.time_scale = 1.0
	get_tree().paused = false
	var back: int = SaveGame.get_value("progress", "chapter", 1)
	switch_chapter.emit(back if back > 0 else 1, "menu")


func start_intro() -> void:
	hud.menu_panel.visible = false
	hud.title("", "", 0.0)
	start_play(0, true)


func start_daily() -> void:
	start_intro()


func continue_journey() -> void:
	start_intro()


func start_play(cp := 0, reset_run := false, keep_pos := false) -> void:
	if reset_run:
		_new_sea()
		distance = 0.0
		stars_got = 0
		_banked_stars = 0
		_banked_m = 0
		_banked_caps = 0
		_continued = false
		_over = false
		_wax = 0.0
		_magnet = 0.0
		_next_mark = MILESTONE
		Swell.reset()
		# the run has its own sky: bright spells and passing showers
		weather.set_kind("changing")
	super(cp, reset_run, keep_pos)
	_glow = float(Rewards.paper().get("glow", 0.16))
	hud.progress_bar.visible = false
	hud.end_heading.text = "Paper Run"
	audio.play_music("music_dawn", 0.45)
	if not benchmark:
		hud.title("Paper Run", "As far as the sea will carry you", 2.5)


func _respawn(_from_menu := false) -> void:
	if state != "play":
		return
	_bank()
	start_play(0, true)


func _on_reach_changed(_idx: int) -> void:
	pass


func _star_count() -> int:
	return stars_got


func _star_total() -> int:
	return stars_got


func score() -> int:
	return int(distance) + stars_got * 10


## Bank what this run has earned since the last time: its lucky stars and a
## star for every 100 m.
func _bank() -> int:
	var m := int(distance / 100.0)
	var n := (stars_got - _banked_stars) + (m - _banked_m)
	_banked_stars = stars_got
	_banked_m = m
	if not benchmark:
		Rewards.add_bank(n)
		# and a bottle cap for every 4 m
		var cm := int(distance / 4.0)
		Rewards.add_caps(cm - _banked_caps)
		_banked_caps = cm
	return n


var _banked_caps := 0


func _on_sank(reason: String) -> void:
	if state != "play" or _over:
		return
	_over = true
	audio.sfx_at("sfx_tear", ctl.pos, -4.0)
	match reason:
		"capsized":
			hud.say("A gust rolled it over.", 3.0)
		"wrecked":
			hud.say("Too many knocks — the folds split.", 3.0)
		_:
			hud.say("Soaked through.", 3.0)
	if autotest:
		# the test keeps going, to see how far the sea runs
		if first_loss_m < 0.0:
			first_loss_m = distance
		await get_tree().create_timer(0.8).timeout
		sinks += 1
		_keep_going()
		return
	await get_tree().create_timer(1.6).timeout
	if state != "play":
		return
	state = "end"
	var sc := score()
	var best := int(SaveGame.get_value("record", "run_best", 0))
	var new_best := sc > best
	if new_best:
		SaveGame.set_value("record", "run_best", sc, false)
	SaveGame.set_value("record", "run_far", maxi(int(SaveGame.get_value("record", "run_far", 0)), int(distance)), false)
	var banked := _bank()
	hud.fade_to(0.6, 0.8)
	var lines := "%d m     ·     %d lucky stars\n\nScore  %d     %s\n\n+%d lucky stars banked  (%d in all)" % [int(distance), stars_got, sc, "New best!" if new_best else "Best  %d" % best, banked, Rewards.bank()]
	var can := not _continued and Rewards.bank() >= CONTINUE_COST
	if not _continued and not can:
		lines += "\n\nBank %d lucky stars to buy a second chance next time." % CONTINUE_COST
	hud.show_end(lines)
	hud.end_heading.text = "Paper Run"
	hud.next_btn.text = "Keep going  —  %d ★" % CONTINUE_COST
	hud.next_btn.visible = can


## The end card's first button: spend banked stars for a second chance.
func _on_next() -> void:
	if Rewards.spend(CONTINUE_COST):
		_continued = true
		_keep_going()


func _keep_going() -> void:
	var w := ctl.where
	var r: WaterCourse.Reach = w.reach
	var s := minf(w.s + 0.6, r.length - 0.1)
	ctl.place(r.point(s, 0.0), atan2(r.dir.x, r.dir.y), minf(ctl.wet, 0.25), minf(ctl.damage, 0.2))
	state = "play"
	_over = false
	_wax = maxf(_wax, 3.0)
	hud.end_panel.visible = false
	hud.set_play_ui(not benchmark)
	hud.progress_bar.visible = false
	hud.fade_to(0.0, 0.5)
	cam.snap_behind(ctl.pos, ctl.heading)


# ----------------------------------------------------------------- frame

func _process(dt: float) -> void:
	super(dt)
	if ctl:
		_follow_sea(ctl.pos)


func _check_world_events(dt: float) -> void:
	var w := ctl.where
	if w == null:
		return
	distance = maxf(distance, w.progress)
	_stream()
	var bp := Vector2(ctl.pos.x, ctl.pos.z)
	# stars, and the magnet drawing them in
	for c: Dictionary in crayons:
		if c.got:
			continue
		var cp := Vector2(c.pos.x, c.pos.z)
		var dist := bp.distance_to(cp)
		if _magnet > 0.0 and dist < MAGNET_R:
			var q := cp.lerp(bp, minf(1.0, dt * 5.0))
			c.pos = Vector3(q.x, c.pos.y, q.y)
			(c.node as Node3D).position.x = q.x
			(c.node as Node3D).position.z = q.y
			dist = bp.distance_to(q)
		if dist < PICK_R:
			c.got = true
			(c.node as Node3D).visible = false
			stars_got += 1
			audio.sfx("sfx_pickup", -9.0, 0.03)
	for pk: Dictionary in _pickups:
		if pk.got:
			continue
		var n: Node3D = pk.node
		n.rotation.y += dt * 1.5
		n.position.y = pk.pos.y + Swell.at(pk.pos.x, pk.pos.z).x + sin(_t * 2.0) * 0.004
		if bp.distance_to(Vector2(pk.pos.x, pk.pos.z)) < PICK_R + 0.04:
			pk.got = true
			n.visible = false
			audio.sfx("sfx_pickup", -3.0, 0.0)
			if pk.kind == "wax":
				_wax = WAX_T
				ctl.wet = maxf(ctl.wet - 0.2, 0.06)
				hud.flash("Candle wax — the paper is sealed for a while", 2.5)
			else:
				_magnet = MAGNET_T
				hud.flash("A fridge magnet — lucky stars fly to you", 2.5)
	# finds wear off
	_wax = maxf(_wax - dt, 0.0)
	_magnet = maxf(_magnet - dt, 0.0)
	ctl.invulnerable = _wax > 0.0
	boat.material.set_shader_parameter("glow", _glow + (0.25 + 0.15 * sin(_t * 8.0) if _wax > 0.0 else 0.0))
	ctl.sheltered = false
	# a landmark from the story, as you pass it
	for ch: Dictionary in _chunks:
		if ch.idx == w.idx and ch.has("landmark") and not ch.has("named"):
			ch.named = true
			if not benchmark:
				hud.flash(String(ch.landmark), 2.5)
	if distance >= _next_mark:
		hud.flash("%d m — the sea is quickening" % int(_next_mark), 2.5)
		audio.sfx("sfx_pickup", -6.0, 0.0)
		_next_mark += MILESTONE
	_update_crayon_label()


func _update_crayon_label() -> void:
	if _meter:
		_meter.text = "%d m" % int(distance)
		_meter.visible = state == "play" and not benchmark
	var t := "%d m     ★ %d     Score %d     Best %d" % [int(distance), stars_got, score(), int(SaveGame.get_value("record", "run_best", 0))]
	if _wax > 0.0:
		t += "\nWax  %d s" % ceili(_wax)
	if _magnet > 0.0:
		t += "\nMagnet  %d s" % ceili(_magnet)
	hud.crayon_label.text = t


func _audio_zones() -> void:
	if state == "menu":
		return
	_set_beds({"amb_sea": 1.0, "amb_rain_open": 0.8 * weather.rain})
	if state == "play" and not benchmark:
		var track := "dawn" if distance < 600.0 else "harbour"
		if weather.storminess > 0.75:
			track = "storm"
		audio.zone_music(track, 0.3)
	audio.echo(false)


## Autopilot for tests: look a few metres ahead and pick the clearest line
## across the water, leaning towards stars.
func _autopilot_dir() -> Vector3:
	var w := ctl.where
	if w == null:
		return Vector3.ZERO
	var r := w.reach
	var hw := r.hw(w.s)
	var bp := Vector2(ctl.pos.x, ctl.pos.z)
	var near: Array = []
	for shp in colliders.shapes:
		if bp.distance_to((shp.a + shp.b) * 0.5) < 5.0:
			near.append(shp)
	var best_d := w.d
	var best_v := -INF
	for k in 11:
		var d := lerpf(-hw + 0.3, hw - 0.3, k / 10.0)
		var v := -absf(d - w.d) * 0.4 - absf(d) * 0.1
		for sa: float in [0.3, 0.7, 1.2, 1.8, 2.6, 3.4]:
			var p3 := r.point(w.s + sa, lerpf(w.d, d, minf(sa / 1.2, 1.0)))
			var p := Vector2(p3.x, p3.z)
			for shp in near:
				var gap: float = p.distance_to(Colliders.closest_on_segment(p, shp.a, shp.b)) - shp.r
				if gap < 0.16:
					v -= 12.0 / (0.5 + sa)
				elif gap < 0.35:
					v -= 1.0 / (0.5 + sa)
		if v > best_v:
			best_v = v
			best_d = d
	var lat := clampf((best_d - w.d) * 6.0, -1.0, 1.0)
	var v3 := Vector3(r.right.x, 0, r.right.y) * lat + Vector3(r.dir.x, 0, r.dir.y) * 0.7
	return v3.limit_length(1.0)


func _life_spec() -> Array:
	return [[], []]
