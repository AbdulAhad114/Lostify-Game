class_name Ch4Intro
extends Ch1Intro
## Chapter 4 opening: midsummer, the reservoir in the hills. Six toy boats
## on the start line, and Mira kneeling at the end of the jetty with the
## paper boat that found the Kestrel. Skippable.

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
	var ch := chapter as Chapter4
	ch.hud.skip_btn.visible = true
	ch.hud.set_play_ui(false)
	ch.boat.visible = true
	var p := ch.start_pos()
	ch.ctl.place(p, ch.start_heading(), 0.05)
	ch.ctl.state = "frozen"
	ch._grid()
	ch.audio.play_music("music_regatta", 0.5)
	ch.audio.set_bed("amb_birds", 0.8)
	ch.hud.fade_to(0.0, 2.0)
	var r: WaterCourse.Reach = ch.course.reaches[Chapter4.R4_RES]
	var fwd := Vector3(r.dir.x, 0, r.dir.y)
	var right := Vector3(r.right.x, 0, r.right.y)
	# the whole reservoir, the dam at the far end
	ch.cam.shot(p - fwd * 6.0 + right * 3.5 + Vector3(0, 3.0, 0), p + fwd * 18.0, 0.0, 48.0)
	ch.hud.title("Chapter 4", "The Regatta", 4.0)
	if not await _wait(4.0):
		return
	ch.hud.say("Midsummer. Every year the valley races its toy boats from the reservoir down to the town.", 4.5)
	if not await _wait(4.6):
		return
	# along the start line: the rivals
	ch.cam.shot(p + right * 2.8 + fwd * 1.2 + Vector3(0, 0.5, 0), p - right * 1.2, 2.0, 40.0)
	ch.hud.say("A clockwork steamer, a bath-toy tug, a cork raft, a racing yacht… and Max's RC boat, humming.", 4.5)
	if not await _wait(4.6):
		return
	var mp := ch.mira.global_position if ch.mira else p
	ch.cam.shot(mp + right * -1.2 + fwd * 1.6 + Vector3(0, 0.9, 0), mp + Vector3(0, 0.5, 0), 2.0, 42.0)
	ch.hud.say("And a paper boat that crossed the sea and found the Kestrel. \"Down the spillway, through the gorge, under the bridge. Go!\"", 5.0)
	if not await _wait(5.0):
		return
	_finish(false)


func _finish(cut := true) -> void:
	if not _active:
		return
	var ch := chapter as Chapter4
	_active = false
	ch.hud.skip_btn.visible = false
	if cut:
		ch.hud.fade_to(1.0, 0.0)
	ch.boat.visible = true
	ch.start_play(0, true, false)
