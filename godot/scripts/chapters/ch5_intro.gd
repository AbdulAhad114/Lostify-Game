class_name Ch5Intro
extends Ch1Intro
## Chapter 5 opening: night. The harbour light flickering behind, the
## Kestrel at anchor where the tide race begins, and Mira in the bow tying
## the end of her kite string to the paper boat. Skippable.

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
	var ch := chapter as Chapter5
	ch.hud.skip_btn.visible = true
	ch.hud.set_play_ui(false)
	ch.boat.visible = true
	var p := ch.start_pos()
	ch.ctl.place(p, ch.start_heading(), 0.05)
	ch.ctl.state = "frozen"
	ch.audio.play_music("music_lamp", 0.5)
	ch.audio.set_bed("amb_sea", 0.8)
	ch.hud.fade_to(0.0, 2.0)
	var k := Chapter5.KES5
	# the harbour behind, its light failing
	ch.cam.shot(k + Vector3(4.0, 2.6, -3.0), Chapter2.LIGHT2 + Vector3(0, 12.0, 0), 0.0, 45.0)
	ch.hud.title("Chapter 5", "The Lamp", 4.0)
	if not await _wait(4.0):
		return
	ch.hud.say("Night. Behind them the harbour light flickers — dark, light, dark. The great lamp's glass is cracked right through.", 5.0)
	if not await _wait(5.0):
		return
	# out ahead: the race, the island, the old light
	ch.cam.shot(k + Vector3(-1.5, 2.8, 1.0), k + Vector3(14.0, 2.0, -150.0), 2.5, 40.0)
	ch.hud.say("Out there is the island, and the old light, and in its boathouse the spare glass. But the tide race is no place for the Kestrel.", 5.0)
	if not await _wait(5.0):
		return
	var mp := ch.mira.global_position if ch.mira else p
	ch.cam.shot(mp + Vector3(1.6, 0.6, -1.8), mp + Vector3(0, 0.4, 0), 2.0, 42.0)
	ch.hud.say("So Mira ties her whole reel of kite string to the paper boat, with a paperclip hook on the stern. \"Find the box, and hook it. Papa will do the rest.\"", 5.5)
	if not await _wait(5.5):
		return
	_finish(false)


func _finish(cut := true) -> void:
	if not _active:
		return
	var ch := chapter as Chapter5
	_active = false
	ch.hud.skip_btn.visible = false
	if cut:
		ch.hud.fade_to(1.0, 0.0)
	ch.boat.visible = true
	ch.start_play(0, true, false)
