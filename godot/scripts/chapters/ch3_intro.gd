class_name Ch3Intro
extends Ch1Intro
## Chapter 3 opening: the storm drove the Kestrel north, into a glacier
## lagoon full of ice. Her compass is broken and the ice is everywhere. Papa
## kneels at the rail and sets Mira's paper boat on the ebb, to follow it
## home. Skippable.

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
	var ch := chapter as Chapter3
	ch.hud.skip_btn.visible = true
	ch.hud.set_play_ui(false)
	ch.boat.visible = true
	var p := ch.start_pos()
	ch.ctl.place(p, ch.start_heading(), 0.2)
	ch.ctl.state = "frozen"
	# the Kestrel lies just astern, Papa leaning over her bow rail
	ch._place_kestrel_behind(4.6)
	var papa := ch.papa
	papa.position = Vector3(0.0, 0.74, -3.1)
	papa.rotation.y = PI
	PersonKit.pose(papa, "work")
	var deck := ch.kestrel.global_transform * Vector3(0.0, 1.5, -3.6)
	ch.boat.global_position = deck
	ch.audio.play_music("music_ice", 0.5)
	ch.audio.set_bed("amb_engine", 0.5)
	ch.audio.set_bed("amb_ice", 0.7)
	ch.hud.fade_to(0.0, 2.0)
	var kp := ch.kestrel.global_position
	var side := ch.kestrel.global_basis.x
	ch.cam.shot(kp + side * 9.0 + Vector3(0, 2.5, 0), kp + Vector3(0, 1.5, 0), 0.0, 45.0)
	ch.hud.title("Chapter 3", "Homecoming", 4.0)
	if not await _wait(4.0):
		return
	ch.hud.say("The storm drove the Kestrel north, all the way to the ice. Papa has never been this far.", 4.5)
	if not await _wait(4.6):
		return
	ch.cam.shot(kp + side * 2.5 + Vector3(0, 2.6, -4.5), deck, 2.0, 42.0)
	ch.hud.say("The compass has been swinging since the storm. But the ebb runs out of here, south, towards home…", 4.5)
	if not await _wait(4.6):
		return
	var tw := create_tween()
	tw.tween_property(ch.boat, "global_position", p + Vector3(0, -0.0065, 0), 2.2).set_trans(Tween.TRANS_SINE)
	ch.cam.shot(p + side * 1.6 + Vector3(0, 0.6, 1.2), p + Vector3(0, 0.2, -0.6), 2.0, 45.0)
	ch.hud.say("\"Take me home, little one. I'll follow your yellow.\"", 4.0)
	if not await _wait(3.6):
		return
	_finish(false)


func _finish(cut := true) -> void:
	if not _active:
		return
	var ch := chapter as Chapter3
	_active = false
	ch.hud.skip_btn.visible = false
	if cut:
		ch.hud.fade_to(1.0, 0.0)
	ch.boat.visible = true
	ch.papa.position = Vector3(0.55, 0.74, -1.9)
	PersonKit.pose(ch.papa, "stand")
	ch.start_play(0, true, not cut)
