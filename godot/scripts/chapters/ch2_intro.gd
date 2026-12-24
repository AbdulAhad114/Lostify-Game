class_name Ch2Intro
extends Ch1Intro
## Chapter 2 opening: dawn at the harbour slipway. Old Nell, who kept the
## lighthouse burning all night, kneels at the water's edge and sets Mira's
## paper boat on the ebbing tide. Skippable.

var _nell: Node3D


func clear() -> void:
	_active = false
	indoors = false
	if _nell:
		_nell.queue_free()
		_nell = null


func _process(dt: float) -> void:
	if _active and chapter and chapter.state == "intro":
		chapter.cam.follow(dt, chapter.ctl.pos, chapter.ctl.heading, 0)


func play() -> void:
	clear()
	_active = true
	_skipped = false
	var ch := chapter
	ch.hud.skip_btn.visible = true
	ch.hud.set_play_ui(false)
	ch.boat.visible = true
	var p := ch.start_pos()
	ch.ctl.place(p, ch.start_heading(), 0.08)
	ch.ctl.state = "frozen"
	# Nell stands in her sea boots at the foot of the slipway, stooping to the boat
	_nell = BoatKit.keeper()
	ch.add_child(_nell)
	_nell.position = p + Vector3(0.05, -0.06, 0.75)
	_nell.rotation.y = PI
	PersonKit.pose(_nell, "work")
	var lant := _nell.find_child("Lantern", true, false) as Node3D
	if lant:
		lant.visible = false
	ch.boat.global_position = p + Vector3(0, 0.12, 0.0)
	ch.audio.play_music("music_dawn", 0.55)
	ch.hud.fade_to(0.0, 1.5)
	ch.cam.shot(Vector3(-0.8, 2.6, -14.0), Vector3(0.0, 1.0, 2.0), 0.0, 50.0)
	ch.hud.title("Chapter 2", "The Kestrel", 4.0)
	if not await _wait(4.0):
		return
	ch.cam.shot(Vector3(2.0, 1.6, -10.0), ch.LIGHT2 + Vector3(0, 7.0, 0), 3.0, 45.0)
	ch.hud.say("Dawn. The storm has blown itself out. The lighthouse burned all night — and no Kestrel came in.", 5.0)
	if not await _wait(5.2):
		return
	ch.cam.shot(p + Vector3(1.8, 1.1, -1.8), p + Vector3(0, 0.6, 0.3), 2.0, 42.0)
	ch.hud.say("Old Nell stoops at the bottom of the slipway with the little yellow boat.", 4.0)
	if not await _wait(4.2):
		return
	var tw := create_tween()
	tw.tween_property(ch.boat, "global_position", p + Vector3(0, -0.0065, 0), 2.0).set_trans(Tween.TRANS_SINE)
	ch.hud.say("\"Go on, then. You know who you're looking for.\"", 4.0)
	if not await _wait(3.0):
		return
	_finish(false)


func _finish(cut := true) -> void:
	if not _active:
		return
	var ch := chapter
	_active = false
	ch.hud.skip_btn.visible = false
	if cut:
		ch.hud.fade_to(1.0, 0.0)
	ch.boat.visible = true
	ch.start_play(0, true, not cut)
	if _nell:
		var n := _nell
		_nell = null
		if cut:
			n.queue_free()
		else:
			PersonKit.pose(n, "stand")
			get_tree().create_timer(8.0).timeout.connect(func():
				if is_instance_valid(n):
					n.queue_free())
