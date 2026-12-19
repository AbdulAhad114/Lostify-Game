extends Node
## Entry point: the title screen is Chapter 1's own street, live behind the
## menu. Command-line modes (after `--`):
##   --autotest      autopilot runs the whole chapter headless; exit code 0 = reached the harbour
##   --shots=DIR     renders a fixed set of review screenshots into DIR

var chapter: Chapter1


func _ready() -> void:
	chapter = Chapter1.new()
	chapter.name = "Chapter1"
	add_child(chapter)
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
		elif a == "--camprobe":
			_camprobe()
			return
	if auto:
		_autotest()
	elif shots != "":
		_shots(shots)


func _autotest() -> void:
	print("AUTOTEST: chapter 1, autopilot")
	chapter.audio.set_enabled(false)
	chapter.autopilot = true
	chapter.benchmark = true
	chapter.start_play(0, true)
	chapter.ctl.invulnerable = false
	Engine.time_scale = 4.0
	var t0 := Time.get_ticks_msec()
	var sim := 0.0
	var last_print := -10.0
	var bumps := [0]
	chapter.ctl.bumped.connect(func(_s, tag): bumps[0] += 1; print("  bump: %s at %.1f m" % [tag, chapter.ctl.where.progress]))
	chapter.ctl.sank.connect(func(reason): print("  SANK: %s at %.1f m (wet %.2f)" % [reason, chapter.ctl.where.progress, chapter.ctl.wet]))
	while sim < 900.0:
		await get_tree().physics_frame
		sim += get_physics_process_delta_time()
		var w := chapter.ctl.where
		if w and sim - last_print > 10.0:
			last_print = sim
			print("  t=%5.1fs  %-7s s=%5.2f d=%+.3f  progress %5.1f / %.1f m  wet %.2f" % [sim, w.reach.name, w.s, w.d, w.progress, chapter.course.total_length, chapter.ctl.wet])
		if chapter.state == "outro" or chapter.state == "end":
			print("AUTOTEST PASS: reached the harbour in %.1f s of game time (%d bumps, paper %.0f%%, %d ms wall)" % [sim, bumps[0], (1.0 - chapter.ctl.wet) * 100.0, Time.get_ticks_msec() - t0])
			get_tree().quit(0)
			return
	print("AUTOTEST FAIL: did not reach the harbour (stuck at %s)" % chapter.ctl.where.reach.name)
	get_tree().quit(1)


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


func _shots(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	chapter.audio.set_enabled(false)
	await _wait(2.5)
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
	await _at(7, 0.6, 0.0)
	await _snap(dir, "20_screen")
	await _at(8, 2.5, 0.0)
	await _snap(dir, "21_pipe")
	await _at(8, 7.8, 0.0, 0.0, 0.3)
	chapter.state = "play"
	chapter.ctl.invulnerable = true
	await _wait(2.0)
	await _snap(dir, "22_waterfall")
	await _wait(5.0)
	await _snap(dir, "23_harbour")
	await _wait(6.0)
	await _snap(dir, "24_lighthouse")
	await _wait(7.0)
	await _snap(dir, "25_end")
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
		await _at(int(f[0]), f[1], f[2], f[3] if f.size() > 3 else 0.0, 1.0)
		await _snap(dir, "spot_%d" % i)
		print("boat ", chapter.boat.global_position, " vis ", chapter.boat.is_visible_in_tree(), " cam ", chapter.cam.global_position, " fwd ", -chapter.cam.global_basis.z)
		for wn in chapter.find_children("Water_*", "", true, false):
			wn.visible = false
		await _snap(dir, "spot_%d_nw" % i)
		for wn in chapter.find_children("Water_*", "", true, false):
			wn.visible = true
		i += 1
	get_tree().quit()
