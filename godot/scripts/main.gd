extends Node
## Entry point: the title screen is Chapter 1's own street, live behind the
## menu. Command-line modes (after `--`):
##   --autotest      autopilot runs the whole chapter headless; exit code 0 = reached the harbour
##   --shots=DIR     renders a fixed set of review screenshots into DIR
##   --controltest   drives the boat through the real input path (keys and a
##                   touch drag) and checks it answers; also wind, walls, capsize

var chapter: Chapter1


func _ready() -> void:
	var first := 1
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--chapter="):
			first = int(a.substr(10))
	load_chapter(first)
	var shots := ""
	var auto := false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			shots = a.substr(8)
		elif a == "--autotest":
			auto = true
		elif a.begins_with("--view="):
			_view(a.substr(7))
		elif a.begins_with("--spot="):
			_spot(a.substr(7))
			return
		elif a == "--controltest":
			_controltest()
			return
		elif a.begins_with("--zoo="):
			_zoo(a.substr(6))
			return
		elif a.begins_with("--boats="):
			boats_mode = true
			people_mode = true
			_zoo(a.substr(8))
			return
		elif a.begins_with("--people="):
			_people(a.substr(9))
			return
		elif a == "--camprobe":
			_camprobe()
			return
	if auto:
		_autotest()
	elif shots != "":
		_shots(shots)


## Swap in another chapter. mode: "menu" (its title screen), "play" (straight
## into it, as when the last one ends) or "continue" (from its saved checkpoint).
func load_chapter(n: int, mode := "menu") -> void:
	if chapter:
		chapter.queue_free()
		await get_tree().process_frame
		Mats.reset()
	match n:
		0: chapter = PaperRun.new()
		2: chapter = Chapter2.new()
		3: chapter = Chapter3.new()
		4: chapter = Chapter4.new()
		5: chapter = Chapter5.new()
		6: chapter = Chapter6.new()
		7: chapter = Chapter7.new()
		_: chapter = Chapter1.new()
	chapter.name = "Chapter%d" % n
	add_child(chapter)
	chapter.switch_chapter.connect(func(num: int, m: String): load_chapter(num, m))
	match mode:
		"play":
			chapter.start_intro()
		"continue":
			chapter.continue_journey()
		"daily":
			chapter.start_daily()


func _autotest() -> void:
	print("AUTOTEST: %s, autopilot" % ("Paper Run" if chapter is PaperRun else "chapter %d" % chapter.number))
	chapter.audio.set_enabled(false)
	chapter.autopilot = true
	chapter.benchmark = true
	chapter.start_play(0, true)
	chapter.ctl.invulnerable = false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--weather="):
			chapter.weather.set_kind(a.substr(10))
		elif a.begins_with("--difficulty="):
			chapter.ctl.set_difficulty(a.substr(13))
	print("  weather %s, difficulty %s" % [chapter.weather.kind, chapter.ctl.difficulty])
	Engine.time_scale = 4.0
	var t0 := Time.get_ticks_msec()
	var sim := 0.0
	var last_print := -10.0
	var bumps := [0]
	chapter.ctl.bumped.connect(func(_s, tag): bumps[0] += 1; print("  bump: %s at %.1f m" % [tag, chapter.ctl.where.progress]))
	chapter.ctl.sank.connect(func(reason): print("  SANK: %s at %.1f m (wet %.2f, hull %.2f)" % [reason, chapter.ctl.where.progress, chapter.ctl.wet, chapter.ctl.damage]))
	while sim < (1500.0 if chapter is PaperRun else 900.0):
		await get_tree().physics_frame
		sim += get_physics_process_delta_time()
		var w := chapter.ctl.where
		if w and sim - last_print > 10.0:
			last_print = sim
			print("  t=%5.1fs  %-7s s=%5.2f d=%+.3f  progress %5.1f / %.1f m  wet %.2f  hull %.2f  wind %.1f  %s" % [sim, w.reach.name, w.s, w.d, w.progress, chapter.course.total_length, chapter.ctl.wet, chapter.ctl.damage, chapter.ctl.wind_here.length(), chapter.weather.current])
		if chapter is PaperRun:
			var run := chapter as PaperRun
			if run.distance >= 800.0:
				# the sea must go on (and be cleared behind), and the start must be fair
				var ok := run.first_loss_m < 0.0 or run.first_loss_m >= 250.0
				ok = ok and run.colliders.shapes.size() < 200
				print("AUTOTEST %s: Paper Run reached %.0f m in %.1f s (score %d, %d stars, %d sinks, first at %.0f m, %d bumps, %d reaches, %d colliders live, %d ms wall)" % ["PASS" if ok else "FAIL", run.distance, sim, run.score(), run.stars_got, run.sinks, run.first_loss_m, bumps[0], run.course.reaches.size(), run.colliders.shapes.size(), Time.get_ticks_msec() - t0])
				get_tree().quit(0 if ok else 1)
				return
			continue
		if chapter.state == "outro" or chapter.state == "end":
			print("AUTOTEST PASS: reached the end in %.1f s of game time (%d bumps, paper %.0f%%, hull %.0f%%, %d ms wall)" % [sim, bumps[0], (1.0 - chapter.ctl.wet) * 100.0, (1.0 - chapter.ctl.damage) * 100.0, Time.get_ticks_msec() - t0])
			print("  caps: %d of %d picked up on the easy line" % [chapter.caps_run, chapter.caps.size()])
			get_tree().quit(0)
			return
	print("AUTOTEST FAIL: did not reach the harbour (stuck at %s)" % chapter.ctl.where.reach.name)
	get_tree().quit(1)


# ------------------------------------------------------------ control test

var _ct_fail := 0


func _key(code: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	e.pressed = down
	Input.parse_input_event(e)


func _touch(pos: Vector2, down: bool, idx := 0) -> void:
	var e := InputEventScreenTouch.new()
	e.index = idx
	e.position = get_viewport().get_final_transform() * pos   # window coordinates
	e.pressed = down
	get_viewport().push_input(e)


func _drag(pos: Vector2, rel: Vector2, idx := 0) -> void:
	var e := InputEventScreenDrag.new()
	e.index = idx
	e.position = get_viewport().get_final_transform() * pos
	e.relative = get_viewport().get_final_transform().basis_xform(rel)
	get_viewport().push_input(e)


func _check(name_: String, ok: bool, detail: String) -> void:
	print("  %s  %-44s %s" % ["PASS" if ok else "FAIL", name_, detail])
	if not ok:
		_ct_fail += 1


## Runs the boat from a spot for `secs` with the given key held (or none) and
## returns where it ended up.
func _ct_run(idx: int, s: float, d: float, secs: float, key: Key = KEY_NONE, weather := "clearing") -> WaterCourse.Where:
	var c := chapter
	var r: WaterCourse.Reach = c.course.reaches[idx]
	c.weather.set_kind(weather)
	c.state = "play"
	c.autopilot = false
	c.hud.set_play_ui(true)
	c.ctl.place(r.point(s, d), atan2(r.dir.x, r.dir.y), 0.1, 0.0)
	c.ctl.time = 0.0
	c.ctl.invulnerable = false
	c.cam.release(0.0)
	c.cam.set_mode("chase")
	c.cam.snap_behind(c.ctl.pos, c.ctl.heading)
	c.cam.yaw_off = 0.0
	await get_tree().physics_frame
	if key != KEY_NONE:
		_key(key, true)
	var t := 0.0
	while t < secs:
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
	if key != KEY_NONE:
		_key(key, false)
	return c.ctl.where


func _controltest() -> void:
	print("CONTROLTEST: does the boat do what the player asks?")
	chapter.audio.set_enabled(false)
	chapter.ctl.set_difficulty("normal")
	await _wait(0.3)
	var c := chapter
	# 1. steering across the current, keyboard: the canal is wide enough to show it
	var base := await _ct_run(9, 11.8, 0.15, 2.5)
	var base_d := base.d
	var base_s := base.s
	var right := await _ct_run(9, 11.8, 0.15, 2.5, KEY_D)
	var right_d := right.d
	var left := await _ct_run(9, 11.8, 0.15, 2.5, KEY_A)
	var left_d := left.d
	_check("steer right (D) moves the boat right", right_d - base_d > 0.12, "d %.2f vs %.2f drifting" % [right_d, base_d])
	_check("steer left (A) moves the boat left", base_d - left_d > 0.12, "d %.2f vs %.2f drifting" % [left_d, base_d])
	# 2. ahead and back against the current
	var ahead := await _ct_run(9, 8.0, 0.0, 3.0, KEY_W)
	var ahead_s := ahead.s
	var back := await _ct_run(9, 8.0, 0.0, 3.0, KEY_S)
	var back_s := back.s
	base = await _ct_run(9, 8.0, 0.0, 3.0)
	_check("forward (W) is faster than the current alone", ahead_s - base.s > 0.25, "+%.2f m in 3 s" % (ahead_s - base.s))
	_check("back (S) holds against the current", base.s - back_s > 0.4, "-%.2f m in 3 s" % (base.s - back_s))
	# 3. the hull turns to the steering: heading follows within a second or so
	await _ct_run(9, 8.0, 0.0, 1.2, KEY_D)
	var r9: WaterCourse.Reach = c.course.reaches[9]
	var turn := absf(wrapf(c.ctl.heading - atan2(r9.dir.x, r9.dir.y), -PI, PI))
	_check("the bow turns towards the steering", turn > 0.35, "%.0f° off the stream" % rad_to_deg(turn))
	# 4. touch: a drag on the left half of the screen is the stick
	var vp := get_viewport().get_visible_rect().size
	var r0: WaterCourse.Reach = c.course.reaches[9]
	c.ctl.place(r0.point(8.0, 0.0), atan2(r0.dir.x, r0.dir.y), 0.1, 0.0)
	c.cam.snap_behind(c.ctl.pos, c.ctl.heading)
	var o := Vector2(vp.x * 0.2, vp.y * 0.7)
	_touch(o, true)
	_drag(o + Vector2(60, 0), Vector2(60, 0))
	var t := 0.0
	var d0 := c.ctl.where.d
	while t < 2.5:
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
	print("    stick during the drag: ", c.hud.controls.stick)
	_touch(o + Vector2(60, 0), false)
	_check("touch stick drag to the right steers right", c.ctl.where.d - d0 > 0.12, "d %+.2f" % (c.ctl.where.d - d0))
	# 5. weather: a storm wind pushes the boat about; a calm one hardly does
	var calm := await _ct_run(9, 8.0, 0.0, 4.0, KEY_NONE, "clearing")
	var calm_pos := c.ctl.pos
	var calm_off := Vector2(calm.s, calm.d)
	var stormy := await _ct_run(9, 8.0, 0.0, 4.0, KEY_NONE, "storm")
	var drift := Vector2(stormy.s, stormy.d).distance_to(calm_off)
	_check("storm wind blows the boat off its line", drift > 0.15, "%.2f m away from the calm run" % drift)
	print("    wind felt in the storm: %.1f m/s" % c.ctl.wind_here.length())
	var _u := calm_pos
	# 6. shelter: no wind under cover
	await _ct_run(8, 2.0, 0.0, 1.0, KEY_NONE, "storm")
	_check("no wind inside the culvert", c.ctl.wind_here.length() < 0.01, "%.2f m/s" % c.ctl.wind_here.length())
	# 7. hitting a wall hard creases the hull
	c.weather.set_kind("clearing")
	# bow first, as a gust would drive it
	var toward := Vector3(r9.right.x, 0, r9.right.y)
	c.ctl.place(r9.point(8.0, 1.3), atan2(toward.x, toward.z), 0.1, 0.0)
	c.ctl.vel = toward * 0.8
	t = 0.0
	while t < 1.0:
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
	_check("a hard knock on the quay wall damages the hull", c.ctl.damage > 0.1, "hull damage %.2f (d %.2f, state %s)" % [c.ctl.damage, c.ctl.where.d, c.ctl.state])
	# 8. a big shove sideways in a gale rolls it over
	c.ctl.place(r9.point(8.0, 0.0), atan2(r9.dir.x, r9.dir.y), 0.6, 0.0)
	var sank := [""]
	c.ctl.sank.connect(func(why): sank[0] = why, CONNECT_ONE_SHOT)
	c.ctl.heel_v = 9.0
	t = 0.0
	while t < 1.0:
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
	_check("rolled hard enough, it capsizes and sinks", sank[0] == "capsized", "reason '%s'" % sank[0])
	# 9. a gentle rock rights itself
	c.ctl.place(r9.point(8.0, 0.0), atan2(r9.dir.x, r9.dir.y), 0.1, 0.0)
	c.ctl.heel_v = 2.0
	t = 0.0
	while t < 2.0:
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
	_check("a small rock rights itself", absf(c.ctl.heel) < 0.15 and c.ctl.state == "float", "heel %.2f" % c.ctl.heel)
	print("CONTROLTEST %s (%d failed)" % ["PASS" if _ct_fail == 0 else "FAIL", _ct_fail])
	get_tree().quit(0 if _ct_fail == 0 else 1)


func _snap(dir: String, name_: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_jpg("%s/%s.jpg" % [dir, name_], 0.88)
	print("shot: ", name_)


func _wait(t: float) -> void:
	await get_tree().create_timer(t).timeout


## Puts the boat somewhere on the course and lets the camera settle.
func _at(idx: int, s: float, d: float, yaw_off := 0.0, settle := 1.2) -> void:
	var r: WaterCourse.Reach = chapter.course.reaches[idx]
	chapter.state = "play"
	chapter.hud.menu_panel.visible = false
	chapter.hud.title("", "", 0.0)
	chapter.hud.set_play_ui(true)
	chapter.hud.fade_to(0.0, 0.0)
	chapter.ctl.place(r.point(s, d), atan2(r.dir.x, r.dir.y), 0.25)
	chapter.ctl.invulnerable = true
	chapter.cam.release(0.0)
	chapter.cam.snap_behind(chapter.ctl.pos, chapter.ctl.heading)
	chapter.cam.yaw_off = yaw_off
	chapter.cam.look_idle = -100.0
	await _wait(settle)


## Chapter 1: over the culvert lip into the town canal and down it.
func _shots1_canal(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	await _at(8, 7.8, 0.0, 0.0, 0.3)
	chapter.state = "play"
	chapter.ctl.invulnerable = true
	await _wait(1.2)
	await _snap(dir, "22_waterfall")
	await _wait(6.5)
	await _snap(dir, "23_town_arrival")
	await _at(9, 5.0, -0.5, 0.0)
	await _snap(dir, "23a_baulk")
	await _at(9, 9.5, 0.4, 0.3)
	await _snap(dir, "23b_town_dinghy")
	await _at(9, 13.0, 0.85, 0.0)
	await _snap(dir, "23b1_flotsam")
	await _at(9, 17.0, 0.85, 0.0)
	await _snap(dir, "23b2_narrowboat")
	await _at(9, 27.0, -0.3, 0.0)
	await _snap(dir, "23b3_drum")


## Paper Run: the run itself on autopilot, a find, the camera modes, and the
## end card when the boat goes down.
func _shots_run(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	var run := chapter as PaperRun
	run.audio.set_enabled(false)
	await _wait(1.0)
	run.autopilot = true
	run.start_play(0, true)
	await _wait(3.0)
	await _snap(dir, "run_00_start")
	if OS.get_cmdline_user_args().has("--only=scenery"):
		run.cam.dof_enabled = false
		# the story's landmarks (one beside every stretch while filming),
		# each filmed from the middle of the way a little before it
		var seen := {}
		for pass_n in 3:
			for ch: Dictionary in run._chunks:
				if not ch.has("landmark") or ch.has("gone") or seen.has(ch.landmark):
					continue
				seen[ch.landmark] = true
				var n: Node3D = ch.landmark_node
				var r: WaterCourse.Reach = run.course.reaches[ch.idx]
				var lp := n.global_position
				var mid := r.point(r.length * 0.5, 0.0, 0.0)
				var h: float = {"light": 5.5, "spire": 4.5, "kestrel": 1.5, "ice": 1.2}.get(ch.landmark_id, 1.0)
				var back := 14.0 if h > 4.0 else 9.0
				var from := mid - Vector3(r.dir.x, 0, r.dir.y) * back + Vector3(0, 1.6, 0)
				run.cam.shot(from, lp + Vector3(0, h, 0), 0.0, 55.0)
				await _wait(0.6)
				await _snap(dir, "run_s%d_%s" % [seen.size(), ch.landmark_id])
			if seen.size() >= RunScenery.SETS.size():
				break
			run._new_sea()
			await _wait(0.5)
		get_tree().quit(0)
		return
	for k in 4:
		await _wait(9.0)
		await _snap(dir, "run_%02d_sea" % (k + 1))
	for m: String in ["high", "wide", "side"]:
		run.cam.set_mode(m)
		await _wait(2.0)
		await _snap(dir, "run_10_cam_" + m)
	run.cam.set_mode("chase")
	run._wax = 8.0
	await _wait(1.0)
	await _snap(dir, "run_11_wax")
	run.weather.set_kind("storm")
	await _wait(6.0)
	await _snap(dir, "run_12_squall")
	run._wax = 0.0
	run.autopilot = false
	run.ctl.wet = 1.0
	await _wait(4.5)
	await _snap(dir, "run_20_over")
	get_tree().quit(0)


func _shots(dir: String) -> void:
	if chapter is PaperRun:
		await _shots_run(dir)
		return
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = a.substr(7)
	if (only == "ui" or only == "fish") and chapter.number == 2:
		await _shots_ui(dir, only == "fish")
		return
	if chapter.number == 7:
		await _shots7(dir, only)
		return
	if chapter.number == 6:
		await _shots6(dir, only)
		return
	if chapter.number == 5:
		await _shots5(dir, only)
		return
	if chapter.number == 4:
		await _shots4(dir, only)
		return
	if chapter.number == 3:
		await _shots3(dir, only)
		return
	if chapter.number == 2:
		await _shots2(dir, only)
		return
	DirAccess.make_dir_recursive_absolute(dir)
	chapter.audio.set_enabled(false)
	chapter.weather.set_kind("rain")
	await _wait(2.5)
	if only == "canal":
		await _shots1_canal(dir)
		return
	await _snap(dir, "00_title")
	chapter.start_intro()
	await _wait(3.0)
	await _snap(dir, "01_intro_window")
	await _wait(7.0)
	await _snap(dir, "02_intro_fold")
	await _wait(6.0)
	await _snap(dir, "03_intro_boat")
	await _wait(9.0)
	await _snap(dir, "04_intro_boots")
	await _wait(4.0)
	await _snap(dir, "05_intro_release")
	chapter.intro.skip()
	await _wait(0.5)
	await _at(0, 1.0, 0.0)
	await _snap(dir, "10_street_start")
	await _at(0, 5.0, 0.0, 0.5)
	await _snap(dir, "11_outlet")
	await _at(0, 10.5, -0.02, -0.4)
	await _snap(dir, "12_can_crayon")
	await _at(0, 16.5, 0.06)
	await _snap(dir, "13_newspaper")
	await _at(0, 21.0, 0.07, 0.3)
	await _snap(dir, "14_grate")
	await _at(0, 27.2, 0.0)
	await _snap(dir, "15_slot")
	# the street from a grown-up's height: the viaduct arches and the shops
	chapter.cam.shot(Vector3(1.5, 1.6, 4.5), Vector3(-7.0, 2.6, -10.0), 0.0, 62.0)
	await _wait(1.0)
	await _snap(dir, "15b_street_viaduct")
	chapter.cam.shot(Vector3(-5.5, 1.5, -3.0), Vector3(2.6, 2.2, -14.0), 0.0, 62.0)
	await _wait(1.0)
	await _snap(dir, "15c_street_shops")
	chapter.cam.release(0.0)
	await _at(2, 1.2, 0.0)
	await _snap(dir, "16_lane")
	await _at(3, 2.0, 0.0)
	await _snap(dir, "17_bend")
	await _at(5, 1.6, 0.0, 0.6)
	await _snap(dir, "18_shed")
	await _at(5, 3.2, 0.0, -1.2)
	await _snap(dir, "19_shed_buoy")
	var coat := chapter.find_child("Oilskin", true, false) as Node3D
	if coat:
		var cp := coat.global_transform * Vector3(0.05, -0.45, 1.25)
		chapter.cam.shot(cp, coat.global_transform * Vector3(0.12, -0.45, 0.0), 0.0, 50.0)
		await _wait(1.0)
		await _snap(dir, "19b_oilskin")
		chapter.cam.release(0.0)
	await _at(7, 0.6, 0.0)
	await _snap(dir, "20_screen")
	await _at(8, 1.0, 0.0)
	await _snap(dir, "21_pipe")
	await _at(8, 3.6, 0.0, 0.0, 1.5)
	await _snap(dir, "21b_pipe_lamps")
	var pr: WaterCourse.Reach = chapter.course.reaches[8]
	chapter.cam.shot(pr.point(3.75, 0.06, 0.1), pr.point(4.3, -0.02, 0.24), 0.0, 60.0)
	await _wait(1.0)
	await _snap(dir, "21c_pipe_moths")
	chapter.cam.shot(pr.point(5.6, 0.1, 0.06), pr.point(6.4, -0.14, 0.05), 0.0, 58.0)
	await _wait(1.0)
	await _snap(dir, "21d_pipe_wildlife")
	chapter.cam.release(0.0)
	await _shots1_canal(dir)
	chapter.cam.shot(Vector3(10.0, 0.2, -56.5), Vector3(20.0, -1.9, -58.6), 0.0, 55.0)
	await _wait(1.0)
	await _snap(dir, "23b3_narrowboat_quay")
	chapter.cam.release(0.0)
	await _at(9, 30.0, -0.3, 0.2)
	await _snap(dir, "23b4_rower")
	await _at(9, 13.5, 0.0, -0.4)
	await _snap(dir, "23c_town_bridge")
	await _at(9, 6.5, 0.1, -0.6)
	await _snap(dir, "23d_town_ducks")
	chapter.cam.shot(Vector3(21.5, 2.6, -57.0), Vector3(12.0, -0.6, -57.8), 0.0, 55.0)
	await _wait(1.0)
	await _snap(dir, "23e_town_from_bridge")
	chapter.cam.release(0.0)
	# the camera views the player can pick
	for m: String in ["close", "high", "side", "bow", "wide"]:
		chapter.cam.set_mode(m)
		await _at(9, 15.0, 0.0, chapter.cam.yaw_off, 1.5)
		await _snap(dir, "24_cam_%s" % m)
	chapter.cam.set_mode("chase")
	# weather: a storm in the canal
	chapter.weather.set_kind("storm")
	await _at(9, 24.0, 0.0, 0.3, 3.0)
	await _snap(dir, "25_storm_canal")
	chapter.weather.set_kind("rain")
	# night
	chapter.set_night(true)
	await _at(0, 5.0, 0.0, 0.5, 2.0)
	await _snap(dir, "26_night_street")
	chapter.cam.shot(Vector3(1.5, 1.6, 4.5), Vector3(-7.0, 2.6, -10.0), 0.0, 62.0)
	await _wait(1.0)
	await _snap(dir, "26b_night_viaduct")
	chapter.cam.release(0.0)
	await _at(8, 3.6, 0.0, 0.0, 1.5)
	await _snap(dir, "26c_night_pipe")
	await _at(9, 13.5, 0.0, -0.4, 1.5)
	await _snap(dir, "26d_night_town")
	chapter.cam.shot(Vector3(21.5, 2.6, -57.0), Vector3(12.0, -0.6, -57.8), 0.0, 55.0)
	await _wait(1.0)
	await _snap(dir, "26e_night_town_bridge")
	chapter.cam.release(0.0)
	chapter.set_night(false)
	# the harbour fairway: fishing boats, the pier, the crossing launch
	await _at(10, 4.0, 0.95, 0.0)
	await _snap(dir, "27_harbour")
	chapter.cam.shot(Vector3(38.0, 1.0, -55.0), Vector3(48.0, -1.9, -61.5), 0.0, 58.0)
	await _wait(1.0)
	await _snap(dir, "27b_harbour_boats")
	chapter.cam.release(0.0)
	await _at(10, 13.5, 0.6, 0.3, 2.0)
	await _snap(dir, "27c_launch")
	# the ending: Papa's mooring, Old Nell, the lighthouse lit
	var hr: WaterCourse.Reach = chapter.course.reaches[10]
	await _at(10, hr.length - 1.5, 0.0, 0.0, 0.3)
	chapter.state = "play"
	chapter.ctl.invulnerable = true
	await _wait(3.6)
	await _snap(dir, "28_mooring")
	await _wait(5.0)
	await _snap(dir, "28b_nell")
	await _wait(6.5)
	await _snap(dir, "28c_note")
	await _wait(13.5)
	await _snap(dir, "29_lighthouse_lit")
	await _wait(12.0)
	await _snap(dir, "29b_end")
	get_tree().quit()


## Chapter 3's review screenshots (--chapter=3 --shots=DIR): the intro in
## the fog, each stretch with the Kestrel astern, and the homecoming.
func _shots3(dir: String, only := "") -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	var c := chapter as Chapter3
	c.audio.set_enabled(false)
	await _wait(2.5)
	if only == "":
		await _snap(dir, "c3_00_title")
		c.start_intro()
		await _wait(2.0)
		await _snap(dir, "c3_01_intro_ice")
		await _wait(5.0)
		await _snap(dir, "c3_02_intro_papa")
		await _wait(5.0)
		await _snap(dir, "c3_03_intro_launch")
	else:
		c.start_intro()
		await _wait(0.5)
	c.intro.skip()
	await _wait(0.5)
	var C := Chapter3
	for spec: Array in [[C.W_LAGOON, 9.0, -1.0, 0.0, "c3_04_lagoon"], [C.W_LAGOON, 11.0, -2.6, 0.5, "c3_05_bergs"],
			[C.W_LAGOON, 16.0, C.CRACK_D, 0.0, "c3_06_crack"], [C.W_LAGOON, 30.0, -0.6, 2.6, "c3_07_lagoon_end"],
			[C.W_OUTLET, 6.0, -0.5, 0.0, "c3_08_outlet"], [C.W_OUTLET, 18.0, 0.0, -0.6, "c3_09_basalt"],
			[C.W_CANAL, 6.0, 0.0, 0.0, "c3_40_canal"], [C.W_POND, 4.0, -2.0, 0.3, "c3_41_pond"],
			[C.W_POND, 10.0, 3.4, 0.0, "c3_42_backwater"], [C.W_WOODS, 12.0, 0.0, 0.0, "c3_43_woods"],
			[C.W_BASIN, 8.0, 0.0, 0.0, "c3_44_basin"], [C.W_BASIN, 32.0, 0.0, 0.0, "c3_45_fog_in"],
			[C.W_FOG, 6.0, 0.0, 0.0, "c3_10_fog"], [C.W_FOG, 20.0, 0.0, 2.6, "c3_11_kestrel_astern"], [C.W_SKERRY, 1.0, -1.0, 0.0, "c3_12_skerries"],
			[C.W_SKERRY, 3.0, -1.6, 0.4, "c3_13_gap"], [C.W_SKERRY, 9.0, 1.0, -0.5, "c3_14_reef"], [C.W_KELP, 2.0, -1.2, 0.0, "c3_15_kelp"],
			[C.W_KELP, 8.5, 1.4, 0.5, "c3_16_kelp_side"], [C.W_MOUTH, 1.5, 0.0, 0.0, "c3_17_bell"], [C.W_MOUTH, 9.0, 0.0, -0.4, "c3_18_lighthouse"],
			[C.W_HARB, 4.0, 0.0, 0.0, "c3_19_inside"], [C.W_SLIP, 10.0, 0.0, 0.0, "c3_20_harbour"]]:
		if only != "" and not String(spec[4]).begins_with(only):
			continue
		Swell.amp = c._swell_for(spec[0]).x
		Swell.length = c._swell_for(spec[0]).y
		await _at(spec[0], spec[1], spec[2], spec[3], 0.2)
		c._place_kestrel_behind()
		c.k_hits = 0
		c._k_cool = 999.0
		var rr: WaterCourse.Reach = c.course.reaches[spec[0]]
		c.env.fog_density = c._fog_for(rr.name, spec[1] / rr.length)
		c._fog_target = c.env.fog_density
		await _wait(1.8)
		await _snap(dir, spec[4])
	c.cam.shot(Vector3(30.0, 9.0, -80.0), Vector3(22.0, 0.0, -72.0), 0.0, 55.0)
	await _wait(1.0)
	await _snap(dir, "c3_21_reef_above")
	# the homecoming
	c.cam.release(0.0)
	c.cam.yaw_off = 0.0
	if only != "":
		get_tree().quit()
		return
	var sl: WaterCourse.Reach = c.course.reaches[C.W_SLIP]
	await _at(C.W_SLIP, sl.length - 2.0, 0.0, 0.0, 0.2)
	c._place_kestrel_behind()
	c.ctl.invulnerable = false
	await _wait(3.0)
	await _snap(dir, "c3_30_mira")
	await _wait(5.0)
	await _snap(dir, "c3_31_lift")
	await _wait(5.5)
	await _snap(dir, "c3_32_kestrel_in")
	await _wait(5.0)
	await _snap(dir, "c3_33_papa")
	await _wait(5.0)
	await _snap(dir, "c3_34_lighthouse")
	await _wait(8.0)
	await _snap(dir, "c3_35_end")
	get_tree().quit(0)


## Chapter 4's review screenshots: the start, every stretch of the race
## with the rivals round the boat, and the finish.
func _shots4(dir: String, only := "") -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	var c := chapter as Chapter4
	c.audio.set_enabled(false)
	await _wait(2.5)
	if only == "":
		await _snap(dir, "c4_00_title")
		c.start_intro()
		await _wait(2.0)
		await _snap(dir, "c4_01_intro_reservoir")
		await _wait(6.5)
		await _snap(dir, "c4_02_intro_rivals")
		await _wait(4.6)
		await _snap(dir, "c4_03_intro_mira")
	else:
		c.start_intro()
		await _wait(0.5)
	c.intro.skip()
	await _wait(0.5)
	c._go = true
	var C := Chapter4
	for spec: Array in [[C.R4_RES, 4.6, 0.0, 0.0, "c4_04_start"], [C.R4_RES, 24.0, 0.0, 0.0, "c4_05_dam_lip"],
			[C.R4_TAIL, 4.0, 0.0, 0.0, "c4_06_basin"], [C.R4_TAIL, 10.5, 0.0, 0.0, "c4_07_road"],
			[C.R4_MEAD, 6.0, 0.2, 0.0, "c4_08_meadow"], [C.R4_MEAD, 26.0, -0.4, 0.6, "c4_09_willows"],
			[C.R4_MILL, 0.5, -0.3, 0.0, "c4_10_mill_split"], [C.R4_MILL, 9.0, -1.75, 0.0, "c4_11_millrace"],
			[C.R4_MILL, 12.0, 1.75, 0.0, "c4_12_weir"], [C.R4_MILL, 19.5, -1.75, -0.6, "c4_13_wheel"],
			[C.R4_GORGE, 3.0, 0.0, 0.0, "c4_14_gorge"], [C.R4_GORGE, 12.5, 0.0, 0.0, "c4_15_pillar"],
			[C.R4_GORGE, 18.0, -1.15, 0.0, "c4_16_gut"], [C.R4_GORGE, 33.0, 0.0, 0.0, "c4_17_needle"],
			[C.R4_BEND, 4.0, 0.0, 0.0, "c4_18_bend"], [C.R4_TOWN, 6.0, 0.3, 0.0, "c4_19_town"],
			[C.R4_TOWN, 30.0, 0.3, 0.5, "c4_20_lanterns"], [C.R4_FIN, 1.5, 0.0, 0.0, "c4_21_finish"]]:
		if only != "" and not String(spec[4]).begins_with(only):
			continue
		await _at(spec[0], spec[1], spec[2], spec[3], 0.2)
		var rr: WaterCourse.Reach = c.course.reaches[spec[0]]
		c.race.running = false
		var offs := [0.9, 1.6, 2.4, 3.3, 4.4]
		for k in c.race.rivals.size():
			var rv: Dictionary = c.race.rivals[k]
			c.race.place(rv, rr.start_s + float(spec[1]) + float(offs[k]), clampf(float(spec[2]) + (-0.45 if k % 2 == 0 else 0.45), -rr.hw(float(spec[1])) + 0.2, rr.hw(float(spec[1])) - 0.2))
		c.ctl.state = "frozen"
		await _wait(2.5)
		await _snap(dir, spec[4])
	# the valley from above
	if only == "" or only == "c4_3":
		c.cam.shot(Vector3(-14.0, 22.0, 10.0), Vector3(6.0, 2.0, -60.0), 0.0, 60.0)
		await _wait(1.5)
		await _snap(dir, "c4_30_valley")
		c.cam.shot(Vector3(28.0, 9.0, -140.0), Vector3(36.0, 1.0, -172.0), 0.0, 55.0)
		await _wait(1.5)
		await _snap(dir, "c4_31_gorge_above")
		c.cam.shot(Vector3(50.0, 7.0, -168.0), Vector3(85.0, 1.5, -179.0), 0.0, 55.0)
		await _wait(1.5)
		await _snap(dir, "c4_32_town_above")
		c.cam.shot(Vector3(-2.0, 9.0, -48.0), Vector3(0.0, 4.0, -30.0), 0.0, 55.0)
		await _wait(1.5)
		await _snap(dir, "c4_33_dam")
	c.cam.release(0.0)
	if only != "":
		get_tree().quit()
		return
	var fn: WaterCourse.Reach = c.course.reaches[C.R4_FIN]
	await _at(C.R4_FIN, C.FINISH_S - 1.5, 0.0, 0.0, 0.2)
	c.ctl.state = "float"
	c.race.running = true
	await _wait(4.0)
	await _snap(dir, "c4_40_line")
	await _wait(4.0)
	await _snap(dir, "c4_41_mira")
	await _wait(5.0)
	await _snap(dir, "c4_42_bridge")
	await _wait(8.0)
	await _snap(dir, "c4_43_end")
	var _u := fn
	get_tree().quit(0)


## Chapter 5's review screenshots: the intro, every stretch at night, the
## island from above, and the ending.
func _shots7(dir: String, only := "") -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	var c := chapter as Chapter7
	c.audio.set_enabled(false)
	await _wait(2.5)
	if only == "" or only == "intro":
		await _snap(dir, "c7_00_title")
		c.start_intro()
		await _wait(3.0)
		await _snap(dir, "c7_01_intro_light")
		await _wait(6.5)
		await _snap(dir, "c7_02_intro_struck")
		await _wait(5.0)
		await _snap(dir, "c7_03_intro_launch")
		await _wait(7.0)
		await _snap(dir, "c7_04_intro_mira")
		c.intro.skip()
	else:
		c.start_intro()
		await _wait(0.5)
		c.intro.skip()
	await _wait(0.5)
	var C := Chapter6
	if only == "" or only == "play":
		for spec: Array in [[C.R6_SEA, 6.0, 0.0, "c7_10_start"], [C.R6_SEA, 17.0, 0.0, "c7_11_breach"], [C.R6_HIGH, 5.0, 0.0, "c7_12_high"],
				[C.R6_LANES, 10.0, -2.3, "c7_13_lanes"], [C.R6_SQUARE, 3.0, 0.0, "c7_14_square"], [C.R6_NAVE, 3.0, 0.0, "c7_15_nave"],
				[C.R6_TOWER, 0.3, 0.0, "c7_16_tower"]]:
			await _at(spec[0], spec[1], spec[2], 0.0, 0.2)
			c.ctl.state = "frozen"
			await _wait(2.5)
			await _snap(dir, spec[3])
		# hook the rope and haul
		await _at(C.R6_TOWER, C.BELL_S - 0.1, 0.0, 0.0, 0.2)
		c.ctl.state = "float"
		await _wait(0.8)
		await _at(C.R6_NAVE, c.course.reaches[C.R6_NAVE].length - 0.3, 0.0, 0.0, 0.2)
		c.ctl.state = "frozen"
		c.cam.shot(c.ctl.pos + Vector3(-0.9, 0.45, 0.6), c.ctl.pos + Vector3(1.2, 0.5, 0.0), 0.0, 55.0)
		await _wait(0.6)
		await _snap(dir, "c7_17_rope")
		c.cam.release(0.0)
		c.ctl.state = "float"
	if only == "" or only == "end":
		c.rings = Chapter7.RINGS - 1
		c._hooked = true
		c._armed = true
		await _at(C.R6_NAVE, c.course.reaches[C.R6_NAVE].length - 1.0, 0.0, PI, 0.2)
		c.ctl.state = "float"
		await _wait(0.2)
		c._ring()
		await _wait(3.2)
		await _snap(dir, "c7_20_bell")
		await _wait(5.5)
		await _snap(dir, "c7_21_fleet")
		await _wait(7.0)
		await _snap(dir, "c7_22_kestrel")
		await _wait(6.5)
		await _snap(dir, "c7_23_papa")
		await _wait(8.0)
		await _snap(dir, "c7_24_lighthouse")
		var e := c.ending
		while not e._window_boat.visible:
			await _wait(0.2)
		await _wait(4.0)
		await _snap(dir, "c7_25_window")
		while e.lit < 0.99:
			await _wait(0.2)
		await _wait(0.5)
		await _snap(dir, "c7_26_lamp")
		while e.boat_k < 0.95:
			await _wait(0.1)
		await _snap(dir, "c7_27_beam_boat")
		await _wait(1.0)
		await _snap(dir, "c7_28_beam_boat2")
		await _wait(5.0)
		await _snap(dir, "c7_29_the_end")
		await _wait(14.0)
		await _snap(dir, "c7_30_credits")
		await _wait(24.0)
		await _snap(dir, "c7_31_coda")
		await _wait(9.0)
		await _snap(dir, "c7_32_new_boat")
		await _wait(9.0)
		await _snap(dir, "c7_33_end_card")
	get_tree().quit()


func _shots6(dir: String, only := "") -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	var c := chapter as Chapter6
	c.audio.set_enabled(false)
	await _wait(2.5)
	if only == "":
		await _snap(dir, "c6_00_title")
		c.start_intro()
		await _wait(2.0)
		await _snap(dir, "c6_01_intro_village")
		await _wait(5.5)
		await _snap(dir, "c6_02_intro_spire")
		await _wait(6.0)
		await _snap(dir, "c6_03_intro_mira")
	else:
		c.start_intro()
		await _wait(0.5)
	c.intro.skip()
	await _wait(0.5)
	var C := Chapter6
	# [idx, s, d, yaw, name, seconds the tide has been rising (-1: low)]
	for spec: Array in [[C.R6_SEA, 4.0, 0.0, 0.0, "c6_04_start", -1.0], [C.R6_SEA, 16.0, 0.0, 0.0, "c6_05_breach", -1.0],
			[C.R6_HIGH, 4.0, 0.0, 0.0, "c6_06_high", -1.0], [C.R6_HIGH, 17.0, -0.3, 0.0, "c6_07_high_shoals", -1.0],
			[C.R6_LANES, 1.5, -0.6, 0.0, "c6_08_split", -1.0], [C.R6_LANES, 10.0, -2.3, 0.0, "c6_09_fishlane", -1.0], [C.R6_LANES, 14.0, 2.0, 0.0, "c6_10_chapelrow", -1.0],
			[C.R6_SQUARE, 1.5, 0.0, 0.0, "c6_11_square", -1.0], [C.R6_SQUARE, 9.0, 1.6, 0.0, "c6_12_cross", -1.0],
			[C.R6_NAVE, 1.0, 0.0, 0.0, "c6_13_nave", -1.0], [C.R6_NAVE, 8.0, 0.0, 0.0, "c6_14_nave_end", -1.0], [C.R6_TOWER, 0.3, 0.0, 0.0, "c6_15_tower", -1.0],
			[C.R6_YARD, 1.5, 0.0, 0.0, "c6_16_yard", 12.0], [C.R6_GATE, 1.0, 0.0, 0.0, "c6_17_gate", 25.0],
			[C.R6_BACK, 6.0, 0.0, 0.0, "c6_18_back", 45.0], [C.R6_BACK, 30.0, 0.0, 0.0, "c6_19_back_late", 75.0],
			[C.R6_GARDENS, 2.0, 0.0, 0.0, "c6_20_gardens", 90.0], [C.R6_GARDENS, 28.0, 0.0, 0.0, "c6_21_over_wall", 130.0], [C.R6_OUT, 6.0, 0.0, 0.0, "c6_22_out", 130.0]]:
		if only != "" and not String(spec[4]).begins_with(only):
			continue
		c.rising = spec[5] >= 0.0
		c.rise_t = maxf(spec[5], 0.0)
		c._tin_hooked = c.rising
		c._apply_rise()
		await _at(spec[0], spec[1], spec[2], spec[3], 0.2)
		c.ctl.state = "frozen"
		await _wait(2.5)
		await _snap(dir, spec[4])
	if only == "" or only == "c6_3":
		c.rising = false
		c._tin_hooked = false
		c._apply_rise()
		c.cam.shot(Vector3(-20.0, 22.0, 6.0), Vector3(14.0, 0.0, -60.0), 0.0, 60.0)
		await _wait(1.5)
		await _snap(dir, "c6_30_village_above")
		c.cam.shot(Vector3(11.0, 4.0, -93.0), Vector3(30.0, 8.0, -100.0), 0.0, 55.0)
		await _wait(1.5)
		await _snap(dir, "c6_31_church")
		c.cam.shot(Vector3(31.2, -0.2, -100.6), Vector3(31.9, 10.0, -100.0), 0.0, 60.0)
		await _wait(1.5)
		await _snap(dir, "c6_32_bell")
		c.rising = true
		c.rise_t = 200.0
		c._tin_hooked = true
		c._apply_rise()
		c.cam.shot(Vector3(-20.0, 22.0, 6.0), Vector3(14.0, 0.0, -60.0), 0.0, 60.0)
		await _wait(1.5)
		await _snap(dir, "c6_33_high_tide")
	c.cam.release(0.0)
	if only != "":
		get_tree().quit()
		return
	c.rising = false
	c.rise_t = 0.0
	c._tin_hooked = false
	c._apply_rise()
	await _at(C.R6_TOWER, C.BELL_S - 0.8, 0.0, 0.0, 0.2)
	c.ctl.state = "float"
	await _wait(2.0)
	await _snap(dir, "c6_40_tin")
	c.rise_t = 120.0
	await _at(C.R6_OUT, 18.0, 0.0, 0.0, 0.2)
	c.ctl.state = "float"
	await _wait(5.0)
	await _snap(dir, "c6_41_home")
	await _wait(5.5)
	await _snap(dir, "c6_42_tin_lid")
	await _wait(6.0)
	await _snap(dir, "c6_43_village")
	await _wait(6.5)
	await _snap(dir, "c6_44_end")
	get_tree().quit(0)


func _shots5(dir: String, only := "") -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	var c := chapter as Chapter5
	c.audio.set_enabled(false)
	await _wait(2.5)
	if only == "":
		await _snap(dir, "c5_00_title")
		c.start_intro()
		await _wait(2.0)
		await _snap(dir, "c5_01_intro_harbour")
		await _wait(5.5)
		await _snap(dir, "c5_02_intro_island")
		await _wait(5.0)
		await _snap(dir, "c5_03_intro_mira")
	else:
		c.start_intro()
		await _wait(0.5)
	c.intro.skip()
	await _wait(0.5)
	var C := Chapter5
	for spec: Array in [[C.R5_BAY, 4.0, 0.0, 0.0, "c5_04_start"], [C.R5_BAY, 18.0, 0.3, 2.8, "c5_05_look_back"], [C.R5_BAY, 34.0, 0.0, 0.0, "c5_06_bay"],
			[C.R5_RACE, 4.0, 0.6, 0.0, "c5_07_race"], [C.R5_RACE, 8.5, -0.6, 0.0, "c5_08_whirl"], [C.R5_RACE, 30.0, 1.9, 0.0, "c5_09_race_late"],
			[C.R5_REEF, 2.0, -0.8, 0.0, "c5_10_reef_split"], [C.R5_REEF, 9.0, -3.4, 0.0, "c5_11_teeth"], [C.R5_REEF, 12.0, 2.9, 0.0, "c5_12_backdoor"],
			[C.R5_COVE, 3.0, 0.0, 0.0, "c5_13_cove"], [C.R5_COVE, 16.0, 0.0, 0.0, "c5_14_cove_end"],
			[C.R5_CAVE, 5.0, 0.0, 0.0, "c5_15_cave"], [C.R5_HOUSE, 1.0, 0.0, 0.0, "c5_16_boathouse"]]:
		if only != "" and not String(spec[4]).begins_with(only):
			continue
		await _at(spec[0], spec[1], spec[2], spec[3], 0.2)
		c.ctl.state = "frozen"
		await _wait(2.5)
		await _snap(dir, spec[4])
	if only == "" or only == "c5_3":
		c.cam.shot(Vector3(40.0, 18.0, -150.0), Vector3(10.0, 2.0, -205.0), 0.0, 60.0)
		await _wait(1.5)
		await _snap(dir, "c5_30_island")
		c.cam.shot(Vector3(-6.0, 14.0, -70.0), Vector3(20.0, 0.0, -130.0), 0.0, 60.0)
		await _wait(1.5)
		await _snap(dir, "c5_31_race_above")
		c.cam.shot(Vector3(36.0, 10.0, -140.0), Vector3(24.0, 0.0, -150.0), 0.0, 60.0)
		await _wait(1.5)
		await _snap(dir, "c5_32_reef_above")
	c.cam.release(0.0)
	if only != "":
		get_tree().quit()
		return
	await _at(C.R5_HOUSE, C.BOX_S - 1.5, 0.0, 0.0, 0.2)
	c.ctl.state = "float"
	await _wait(3.0)
	await _snap(dir, "c5_40_box")
	await _wait(6.0)
	await _snap(dir, "c5_41_pull")
	await _wait(9.0)
	await _snap(dir, "c5_42_lamp")
	await _wait(6.5)
	await _snap(dir, "c5_43_mira")
	await _wait(8.0)
	await _snap(dir, "c5_44_end")
	get_tree().quit(0)


## Chapter 2's review screenshots (--chapter=2 --shots=DIR).
func _shots2(dir: String, only := "") -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	var c := chapter as Chapter2
	c.audio.set_enabled(false)
	c.weather.set_kind("clearing")
	await _wait(2.5)
	if only == "":
		await _snap(dir, "c2_00_title")
		c.start_intro()
		await _wait(2.0)
		await _snap(dir, "c2_01_intro_harbour")
		await _wait(4.5)
		await _snap(dir, "c2_02_intro_lighthouse")
		await _wait(5.0)
		await _snap(dir, "c2_03_intro_nell")
		await _wait(5.0)
		await _snap(dir, "c2_04_launch")
	c.state = "play"
	var C := Chapter2
	var tour := [[0, 6.0, 0.0, 0.0, "c2_10_harbour"], [1, 6.0, -0.3, 0.0, "c2_12_mouth"],
			[2, 12.0, -0.4, 0.7, "c2_15_rocks"], [3, 6.0, 0.0, 0.0, "c2_18_arch"],
			[C.R_LOCH, 3.0, 0.4, 0.0, "c2_40_loch"], [C.R_LOCH, 20.0, 0.0, 0.0, "c2_41_loch_lock"], [C.R_LOCK, 3.0, 0.0, 0.0, "c2_42_lock_in"],
			[C.R_SUMMIT, 2.0, 0.0, 0.0, "c2_43_summit"], [C.R_SUMMIT, 8.0, 0.0, 2.6, "c2_44_summit_view"], [C.R_BURN, 3.0, -0.2, 0.0, "c2_45_burn"],
			[C.R_FORK, 3.5, -0.4, 0.0, "c2_46_fork"], [C.R_FORK, 10.0, -1.25, 0.0, "c2_47_chute"], [C.R_FORK, 10.0, 1.3, 0.0, "c2_48_pools"],
			[C.R_FALLS, 4.0, 0.0, 0.0, "c2_49_falls"], [C.R_WADI, 4.0, 0.0, 0.0, "c2_50_wadi"], [C.R_WADI, 18.0, 0.0, 0.0, "c2_51_wadi_end"],
			[C.R_FALAJ, 6.0, 0.0, 0.0, "c2_52_falaj"], [C.R_CANAL, 2.0, 0.0, 0.0, "c2_53_canal"], [C.R_CANAL, 14.0, -1.4, 0.0, "c2_54_souk"],
			[C.R_CANAL, 14.0, 1.45, 0.0, "c2_55_promenade"], [C.R_CANAL, 14.0, 1.45, -1.3, "c2_56_road"], [C.R_CANAL, 28.0, 0.8, 0.0, "c2_57_bridge"],
			[C.R_CREEK, 4.0, 0.0, 0.0, "c2_58_creek"], [C.R_CREEK, 16.0, 0.0, 0.0, "c2_59_abra"],
			[C.R_OPEN, 3.0, -0.8, 0.0, "c2_19_open"], [C.R_OPEN, 30.0, 0.0, 0.0, "c2_22_wreck"], [C.R_KES, 4.0, 0.0, 0.0, "c2_23_kestrel"]]
	for spec: Array in tour:
		if only != "" and not String(spec[4]).contains(only):
			continue
		Swell.amp = c._swell_for(spec[0]).x
		Swell.length = c._swell_for(spec[0]).y
		await _at(spec[0], spec[1], spec[2], spec[3], 2.0)
		await _snap(dir, spec[4])
	if only != "":
		get_tree().quit()
		return
	for m: String in ["close", "high", "wide"]:
		c.cam.set_mode(m)
		await _at(C.R_FORK, 8.0, -1.2, c.cam.yaw_off, 1.5)
		await _snap(dir, "c2_24_cam_%s" % m)
	c.cam.set_mode("chase")
	for ov: Array in [[Vector3(30.0, 22.0, -60.0), Vector3(60.0, 4.0, -100.0), "c2_60_over_loch"], [Vector3(70.0, 16.0, -88.0), Vector3(95.0, 2.0, -130.0), "c2_61_over_burn"],
			[Vector3(100.0, 18.0, -150.0), Vector3(132.0, 2.0, -210.0), "c2_62_over_town"], [Vector3(160.0, 30.0, -190.0), Vector3(128.0, 4.0, -210.0), "c2_63_over_towers"],
			[Vector3(-10.0, 40.0, -40.0), Vector3(80.0, 10.0, -130.0), "c2_64_over_range"]]:
		c.cam.shot(ov[0], ov[1], 0.0, 55.0)
		await _wait(1.0)
		await _snap(dir, ov[2])
	# the lock at work
	await _at(C.R_LOCK, C.LOCK_S1 - 3.0, 0.0, 0.0, 0.5)
	c.ctl.invulnerable = true
	c._work_lock()
	await _wait(2.0)
	await _snap(dir, "c2_65_lock_gates")
	await _wait(5.0)
	await _snap(dir, "c2_66_lock_fill")
	await _wait(6.0)
	await _snap(dir, "c2_67_lock_full")
	await _wait(6.0)
	c.cam.release(0.0)
	c.set_night(true)
	await _at(1, 4.0, 0.0, 0.4, 1.5)
	await _snap(dir, "c2_27_night_lighthouse")
	c.set_night(false)
	c.weather.set_kind("storm")
	await _at(C.R_OPEN, 14.0, 0.0, 0.0, 3.0)
	await _snap(dir, "c2_28_storm_sea")
	c.weather.set_kind("clearing")
	var kr: WaterCourse.Reach = c.course.reaches[C.R_KES]
	await _at(C.R_KES, kr.length - 1.6, 0.0, 0.0, 0.3)
	c.state = "play"
	c.ctl.invulnerable = true
	await _wait(3.0)
	await _snap(dir, "c2_30_outro_kestrel")
	await _wait(4.5)
	await _snap(dir, "c2_31_outro_papa")
	await _wait(5.0)
	await _snap(dir, "c2_32_outro_note")
	await _wait(5.5)
	await _snap(dir, "c2_33_outro_light")
	await _wait(9.5)
	await _snap(dir, "c2_34_outro_home")
	await _wait(8.0)
	await _snap(dir, "c2_35_end")
	get_tree().quit()


func _camprobe() -> void:
	chapter.audio.set_enabled(false)
	for spec: Array in [[0, 5.0], [2, 1.2], [5, 1.6], [8, 2.5]]:
		await _at(spec[0], spec[1], 0.0, 0.0, 0.0)
		for i in 6:
			await _wait(0.25)
			var c := chapter.cam.global_position
			var b := chapter.ctl.pos
			print("reach %d  boat (%.2f %.3f %.2f)  cam (%.2f %.3f %.2f)  dist %.2f  hint %d" % [spec[0], b.x, b.y, b.z, c.x, c.y, c.z, c.distance_to(b), chapter.ctl.hint])
	get_tree().quit()


## --view=DIR:fx,fy,fz,tx,ty,tz[;...]  free camera views of the world
func _view(spec: String) -> void:
	var dir := spec.split(":")[0]
	DirAccess.make_dir_recursive_absolute(dir)
	chapter.audio.set_enabled(false)
	await _wait(0.5)
	await _at(0, 1.0, 0.0)
	var i := 0
	for v in spec.split(":")[1].split(";"):
		var f := v.split_floats(",")
		chapter.cam.shot(Vector3(f[0], f[1], f[2]), Vector3(f[3], f[4], f[5]), 0.0, 62.0)
		await _wait(1.0)
		await _snap(dir, "view_%d" % i)
		i += 1
	get_tree().quit()


## --spot=DIR:idx,s,d,yaw[;idx,s,d,yaw...]  quick single views for debugging
func _spot(spec: String) -> void:
	var dir := spec.split(":")[0]
	DirAccess.make_dir_recursive_absolute(dir)
	chapter.audio.set_enabled(false)
	await _wait(0.5)
	var i := 0
	for v in spec.split(":")[1].split(";"):
		var f := v.split_floats(",")
		if f[0] < -2.5:
			# -3: Papa's oilskin
			await _at(5, 2.0, 0.0, 0.0, 1.0)
			var coat := chapter.find_child("Oilskin", true, false) as Node3D
			chapter.cam.shot(coat.global_transform * Vector3(0.05, -0.45, 1.25), coat.global_transform * Vector3(0.12, -0.45, 0.0), 0.0, 50.0)
			await _wait(1.0)
		elif f[0] < -1.5:
			# -2: switch to night for the views after it
			chapter.set_night(true)
			continue
		elif f[0] < 0.0:
			# -1,fx,fy,fz,tx,ty,tz: a fixed camera
			await _at(9, 5.0, 0.0, 0.0, 1.0)
			chapter.cam.shot(Vector3(f[1], f[2], f[3]), Vector3(f[4], f[5], f[6]), 0.0, 60.0)
			await _wait(1.0)
		else:
			await _at(int(f[0]), f[1], f[2], f[3] if f.size() > 3 else 0.0, 1.0)
		await _snap(dir, "spot_%d" % i)
		print("sun ", chapter.sun.light_energy, " under ", chapter._underground(), " amb ", chapter.env.ambient_light_energy, " src ", chapter.env.ambient_light_source, " sky ", chapter.env.background_energy_multiplier)
		print("boat ", chapter.boat.global_position, " vis ", chapter.boat.is_visible_in_tree(), " cam ", chapter.cam.global_position, " fwd ", -chapter.cam.global_basis.z)
		for wn in chapter.find_children("Water_*", "", true, false):
			wn.visible = false
		await _snap(dir, "spot_%d_nw" % i)
		for wn in chapter.find_children("Water_*", "", true, false):
			wn.visible = true
		i += 1
	get_tree().quit()


## --zoo=DIR  every animal model lined up on a grey card, close up, for review
var people_mode := false
var boats_mode := false             # --boats=DIR: every boat and the traffic cone, close up
func _people(dir: String) -> void:
	people_mode = true
	await _zoo(dir)


func _zoo(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	chapter.audio.set_enabled(false)
	await _wait(0.5)
	await _at(0, 2.0, 0.0, 0.0, 0.5)
	chapter.hud.visible = false
	chapter.env.fog_enabled = false
	chapter.env.volumetric_fog_enabled = false
	var base := Vector3(300, 50, 300)
	var card := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(4, 4)
	card.mesh = pm
	card.material_override = Mats.std(Color(0.42, 0.42, 0.4), 0.8)
	card.position = base
	chapter.add_child(card)
	var back := MeshInstance3D.new()
	back.mesh = pm
	back.material_override = Mats.std(Color(0.35, 0.36, 0.37), 0.9)
	back.position = base + Vector3(0, 1, -1.0)
	back.rotation = Vector3(PI * 0.5, 0, 0)
	chapter.add_child(back)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-40, -35, 0)
	key.light_energy = 1.4
	key.shadow_enabled = true
	chapter.add_child(key)
	var sets := [
		["birds", 1.3, [AnimalKit.mallard(true), AnimalKit.mallard(false), AnimalKit.duckling(), AnimalKit.gull()], [Vector3(-0.45, 0, 0), Vector3(0.05, 0, 0.05), Vector3(0.45, 0, 0.1), Vector3(-0.05, 0.14, -0.45)]],
		["small", 0.32, [AnimalKit.rodent("rat"), AnimalKit.rodent("mouse"), AnimalKit.frog(), Critters.bat_model(3)], [Vector3(-0.1, 0, 0), Vector3(0.05, 0, 0.02), Vector3(0.13, 0, 0.0), Vector3(0.0, 0.06, -0.06)]],
		["tiny", 0.09, [AnimalKit.roach(), AnimalKit.spider(), AnimalKit.moth()], [Vector3(-0.03, 0, 0.0), Vector3(0.005, 0, 0.012), Vector3(0.03, 0.008, -0.01)]],
	]
	if people_mode:
		var who := ["mira", "papa", "nell", "rower"]
		var poses := ["stand", "stand", "lantern", "row_catch"]
		var ns: Array = []
		for i in who.size():
			var pp := PersonKit.make(who[i])
			PersonKit.pose(pp, poses[i])
			ns.append(pp)
		sets = [["people", 4.2, ns, [Vector3(-1.2, 0, 0), Vector3(-0.4, 0.45, 0), Vector3(0.4, 0.45, 0), Vector3(1.2, 0, 0)]]]
		var faces: Array = []
		for i in who.size():
			faces.append(PersonKit.make(who[i]))
		sets.append(["faces", 0.9, faces, [Vector3(-0.6, -1.2, 0), Vector3(-0.2, -1.2, 0), Vector3(0.2, -1.2, 0), Vector3(0.6, -1.2, 0)]])
		sets.append(["rowing", 6.0, [BoatKit.rowing_boat(Color(0.62, 0.16, 0.1), Color(0.92, 0.88, 0.76), 7)], [Vector3.ZERO]])
		sets.append(["launch", 9.0, [BoatKit.launch(Color(0.82, 0.8, 0.72), Color(0.12, 0.25, 0.45), 12)], [Vector3.ZERO]])
		sets.append(["fishing", 13.0, [BoatKit.fishing_boat(7.5, Color(0.12, 0.28, 0.5), 3, true)], [Vector3.ZERO]])
		pm.size = Vector2(30, 30)
	if boats_mode:
		sets = [
			["rowing", 3.6, [BoatKit.rowing_boat(Color(0.62, 0.16, 0.1), Color(0.92, 0.88, 0.76), 7)], [Vector3.ZERO]],
			["launch", 5.5, [BoatKit.launch(Color(0.82, 0.8, 0.72), Color(0.12, 0.25, 0.45), 12)], [Vector3.ZERO]],
			["fishing", 7.5, [BoatKit.fishing_boat(7.5, Color(0.12, 0.28, 0.5), 3, true)], [Vector3.ZERO]],
			["narrowboat", 8.5, [BoatKit.narrowboat()], [Vector3.ZERO]],
		]
		sets.append(["cone", 1.6, [StreetKit.cone_node(1), StreetKit.cone_node(2)], [Vector3(-0.25, 0, 0), Vector3(0.25, 0, 0.1)]])
		sets.append(["kestrel_stbd", 6.5, [Chapter2.make_kestrel()], [Vector3.ZERO]])
		sets.append(["kestrel_port", 6.5, [Chapter2.make_kestrel()], [Vector3.ZERO]])
	for st: Array in sets:
		var nodes: Array = st[2]
		var pos: Array = st[3]
		for i in nodes.size():
			var n: Node3D = nodes[i]
			chapter.add_child(n)
			n.position = base + (pos[i] as Vector3)
			n.rotation.y = 0.9 + i * 0.4 if not people_mode else (0.35 if st[1] < 5.0 else 2.3)
			if String(st[0]).begins_with("kestrel"):
				n.rotation.y = PI * 0.5 + 0.35 if st[0] == "kestrel_stbd" else -PI * 0.5 + 0.35
		var dist: float = st[1]
		var look := base + Vector3(0, dist * 0.08, 0)
		if people_mode:
			look = base + Vector3(0, 0.85, 0) if st[0] == "people" else base + Vector3(0, 0.3 if st[1] < 5.0 else 0.8, 0)
		chapter.cam.shot(base + Vector3(dist * 0.55, dist * 0.42, dist * 0.8) * (Vector3(0.3, 0.5, 1.0) if people_mode else Vector3.ONE) + (Vector3(0, 0.6, 0) if people_mode else Vector3.ZERO), look, 0.0, 40.0)
		if String(st[0]).begins_with("kestrel"):
			var bow: Vector3 = (nodes[0] as Node3D).to_global(Vector3(0, 1.0, -2.4))
			chapter.cam.shot(bow + Vector3(1.2, 0.5, 3.4), bow, 0.0, 40.0)
		await _wait(1.0)
		await _snap(dir, "zoo_" + str(st[0]))
		for n: Node3D in nodes:
			n.queue_free()
	get_tree().quit()



## The new pieces: the pause popup, the shop, the RC boat boosting, the
## flash flood coming down the chute, and a fish leaping across the path.
func _shots_ui(dir: String, fish_only := false) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	var c := chapter as Chapter2
	c.audio.set_enabled(false)
	await _wait(2.0)
	if fish_only:
		await _shot_fish(dir, c)
		return
	await _at(Chapter2.R_LOCH, 6.0, 0.0, 0.0, 1.5)
	c.hud.set_controls("buttons", false)
	c.hud.show_pause(true)
	await _wait(0.3)
	await _snap(dir, "ui_01_pause")
	c.hud._shop_from_pause = true
	c.hud.pause_panel.visible = false
	c.hud.show_shop(true)
	await _wait(0.3)
	await _snap(dir, "ui_02_shop")
	c.hud.show_shop(false)
	c.hud.show_pause(false)
	c.hud.show_chapters(true)
	await _wait(0.3)
	await _snap(dir, "ui_02b_chapters")
	c.hud.show_chapters(false)
	c.hud.menu_panel.visible = false
	# Nell's letter, folded into a boat
	Rewards.apply_boat(c.boat, c.ctl, Rewards.BOATS.filter(func(b: Dictionary) -> bool: return b.id == "letter")[0])
	await _at(Chapter2.R_LOCH, 4.0, 0.0, 0.0, 0.5)
	c.cam.shot(c.boat.global_position + Vector3(0.25, 0.14, 0.3), c.boat.global_position + Vector3(0, 0.03, 0), 0.0, 45.0)
	await _wait(0.4)
	await _snap(dir, "ui_02c_letter_boat")
	c.cam.release(0.0)
	# the RC boat, boosting
	c.boat.set_model("rc")
	Rewards.apply_boat(c.boat, c.ctl, Rewards.BOATS.filter(func(b: Dictionary) -> bool: return b.id == "rc")[0])
	c.hud.set_controls("stick", false)
	await _at(Chapter2.R_LOCH, 4.0, 0.0, 0.0, 0.5)
	c.ctl.invulnerable = false
	c.autopilot = true
	c._boost = 1.0
	await _wait(1.2)
	await _snap(dir, "ui_03_rc_boost")
	c.autopilot = false
	c.boat.set_model("paper")
	Rewards.apply_boat(c.boat, c.ctl, Rewards.BOATS[0])
	# the flash flood, filmed from ahead looking back up the chute
	await _at(Chapter2.R_FORK, 7.0, -1.25, 0.0, 0.3)
	c.autopilot = true
	c.flood.reset()
	c.flood.gap = 4.0
	var fk: WaterCourse.Reach = c.course.reaches[Chapter2.R_FORK]
	while c.flood.state != "coming" or c.ctl.where.s - c.flood.s > 4.0:
		await get_tree().physics_frame
		c.cam.shot(fk.point(c.ctl.where.s + 2.2, -1.1, 0.55), fk.point(c.ctl.where.s - 4.0, -1.25, 0.15), 0.0, 55.0)
	await _snap(dir, "ui_04_flood_behind")
	while c.flood.state == "coming" and c.ctl.where.s - c.flood.s > 1.0:
		await get_tree().physics_frame
		c.cam.shot(fk.point(c.ctl.where.s + 2.2, -1.1, 0.55), fk.point(c.ctl.where.s - 4.0, -1.25, 0.15), 0.0, 55.0)
	await _snap(dir, "ui_05_flood_on_us")
	c.cam.release(0.0)
	c.autopilot = false
	c.flood.gap = 10.0
	await _shot_fish(dir, c)
	get_tree().quit()


func _shot_fish(dir: String, c: Chapter2) -> void:
	# a fish
	c.ctl.invulnerable = true
	await _at(Chapter2.R_CREEK, 4.0, 0.0, 0.0, 0.3)
	c.life._fish_t = 0.0
	while c.life._leaps.is_empty() or float(c.life._leaps[0].t) < -0.5:
		await get_tree().physics_frame
	await _snap(dir, "ui_06_fish_warn")
	while float(c.life._leaps[0].t) < 0.5:
		await get_tree().physics_frame
	await _snap(dir, "ui_07_fish_leap")
	get_tree().quit()
