class_name Ch7Intro
extends Ch1Intro
## Chapter 7 opening: the storm. The island light burning, then struck dark;
## Nell's launch under the broken wall of Saltmere, and Mira with her first
## paper boat, torn and taped, in her hands. Skippable.

func clear() -> void:
	_active = false
	indoors = false


func _process(dt: float) -> void:
	if _active and chapter and chapter.state == "intro":
		chapter.cam.follow(dt, chapter.ctl.pos, chapter.ctl.heading, 0)


func play() -> void:
	clear()
	_active = true
	_skipped = false
	var ch := chapter as Chapter7
	var e := ch.ending
	ch.hud.skip_btn.visible = true
	ch.hud.set_play_ui(false)
	ch.boat.visible = true
	var p := ch.start_pos()
	ch.ctl.place(p, ch.start_heading(), 0.05)
	ch.ctl.state = "frozen"
	ch.audio.play_music("music_lastlight", 0.5)
	ch.audio.set_bed("amb_sea", 0.9)
	ch.audio.set_bed("amb_wind", 0.8)
	ch.audio.set_bed("amb_rain_open", 0.7)
	ch.hud.fade_to(0.0, 2.0)
	# the island light, burning in the gale
	e.set_lit(1.0)
	e.spin = true
	var c := e.lantern_centre()
	ch.cam.shot(Ch7Ending.LH + Vector3(26.0, 3.0, 13.0), c + Vector3(0, -4.0, 0), 0.0, 48.0)
	ch.cam.shot(Ch7Ending.LH + Vector3(22.0, 3.5, 12.0), c + Vector3(0, -3.0, 0), 9.0, 46.0)
	ch.hud.title("Chapter 7", "The Last Light", 4.0)
	if not await _wait(4.0):
		return
	ch.hud.say("The storm came in at dusk, the worst, Nell said, in fifty years. And the whole fleet was still at sea.", 5.0)
	if not await _wait(5.0):
		return
	# struck
	ch._flash = 1.0
	ch.audio.sfx("sfx_thunder_1", 0.0, 0.0)
	var tw := create_tween()
	tw.tween_method(e.set_lit, 1.0, 0.25, 0.15)
	tw.tween_method(e.set_lit, 0.25, 0.8, 0.1)
	tw.tween_method(e.set_lit, 0.8, 0.0, 0.6)
	ch.hud.say("At nine o'clock the lightning struck the island, and the great lamp went out.", 4.5)
	if not await _wait(1.0):
		return
	e.spin = false
	if not await _wait(3.5):
		return
	# Saltmere: the launch under the broken wall
	var L := Chapter7.LAUNCH
	ch.cam.shot(L + Vector3(-5.0, 2.8, 7.0), Vector3(10.0, 4.0, -60.0), 0.0, 46.0)
	ch.cam.shot(L + Vector3(-3.5, 2.2, 5.0), Vector3(8.0, 3.0, -50.0), 7.0, 44.0)
	ch.hud.say("Without the light, nobody can find the way in between the rocks. But Nell remembered her father's letter: \"I'm going to ring the bell.\" Fifty years ago, on a night like this, the bell of Saltmere brought the boats home.", 7.0)
	if not await _wait(7.0):
		return
	# Mira in the launch, the boat in her hands, the broken wall beyond
	var lx := ch.kestrel.global_transform
	ch.cam.shot(lx * Vector3(-1.6, 1.55, -1.9), lx * Vector3(-0.35, 1.05, 0.35), 0.0, 40.0)
	ch.cam.shot(lx * Vector3(-1.3, 1.45, -1.6), lx * Vector3(-0.35, 1.1, 0.35), 7.0, 38.0)
	ch.hud.say("The storm has driven the sea right up over the doorsteps, and the launch can't get through the gap. So Mira takes out the first boat she ever folded, torn and patched with tape. \"One more time, little boat. Ring the bell.\"", 7.5)
	if not await _wait(7.5):
		return
	_finish(false)


func _finish(cut := true) -> void:
	if not _active:
		return
	var ch := chapter as Chapter7
	_active = false
	ch.hud.skip_btn.visible = false
	if cut:
		ch.hud.fade_to(1.0, 0.0)
	ch.ending.set_lit(0.0)
	ch.ending.spin = false
	ch.boat.visible = true
	ch.start_play(0, true, false)
