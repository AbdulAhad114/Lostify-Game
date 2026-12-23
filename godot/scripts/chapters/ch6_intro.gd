class_name Ch6Intro
extends Ch1Intro
## Chapter 6 opening: a still grey-gold dawn up the coast. The Kestrel at
## anchor outside the old sea wall of Saltmere, rooftops and a church spire
## standing out of the water, and Mira in the bow with the keeper's chart.
## Skippable.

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
	var ch := chapter as Chapter6
	ch.hud.skip_btn.visible = true
	ch.hud.set_play_ui(false)
	ch.boat.visible = true
	var p := ch.start_pos()
	ch.ctl.place(p, ch.start_heading(), 0.05)
	ch.ctl.state = "frozen"
	ch.audio.play_music("music_saltmere", 0.5)
	ch.audio.set_bed("amb_sea", 0.7)
	ch.audio.set_bed("amb_birds", 0.35)
	ch.hud.fade_to(0.0, 2.0)
	var k := Chapter6.KES6
	# the village, standing in the sea
	ch.cam.shot(k + Vector3(-3.0, 3.0, 5.0), Vector3(12.0, 4.0, -70.0), 0.0, 42.0)
	ch.hud.title("Chapter 6", "The Drowned Village", 4.0)
	if not await _wait(4.0):
		return
	ch.hud.say("Dawn, up the coast. Where the keeper's chart said it would be: Saltmere. Roofs and chimneys standing out of the sea, and the church spire.", 5.5)
	if not await _wait(5.5):
		return
	ch.cam.shot(Vector3(-2.0, 1.2, -12.0), Vector3(20.0, 9.0, -100.0), 2.5, 38.0)
	ch.hud.say("Fifty years ago a great storm broke the sea wall, and the sea came in, and it never went out again. At low tide the streets are only a hand-span deep.", 6.0)
	if not await _wait(6.0):
		return
	var mp := ch.mira.global_position if ch.mira else p
	ch.cam.shot(mp + Vector3(1.4, 0.6, -1.8), mp + Vector3(0, 0.4, 0), 2.0, 42.0)
	ch.hud.say("The chart has a cross on the church tower, and the old keeper's writing: \"the bell\". Too shallow for the Kestrel. \"Go on, little boat,\" says Mira. \"Before the tide turns.\"", 6.0)
	if not await _wait(6.0):
		return
	_finish(false)


func _finish(cut := true) -> void:
	if not _active:
		return
	var ch := chapter as Chapter6
	_active = false
	ch.hud.skip_btn.visible = false
	if cut:
		ch.hud.fade_to(1.0, 0.0)
	ch.boat.visible = true
	ch.start_play(0, true, false)
