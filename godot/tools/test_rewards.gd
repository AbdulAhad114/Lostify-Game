extends SceneTree
## Checks the daily challenge and paper unlock logic:
##   godot --headless --path . -s tools/test_rewards.gd -- --autotest

func _init() -> void:
	var fails := 0
	var seen := {}
	for d in range(20000, 20014):
		var c := Rewards.daily(d)
		seen[c.goal] = true
		print("day %d  ch %d  %s" % [d, c.chapter, c.text])
		if c != Rewards.daily(d):
			fails += 1
			print("  FAIL: not the same for the same day")
	if seen.size() < 4:
		fails += 1
		print("FAIL: too little variety")
	var c2 := {"goal": "stars", "need": 7}
	if Rewards.daily_met(c2, {"stars": 6}) or not Rewards.daily_met(c2, {"stars": 7}):
		fails += 1
		print("FAIL: star goal")
	if not Rewards.daily_met({"goal": "clean"}, {"sinks": 0}) or Rewards.daily_met({"goal": "clean"}, {"sinks": 1}):
		fails += 1
		print("FAIL: clean goal")
	if Rewards.unlocked().size() < 1 or Rewards.PAPERS[0].cost != 0:
		fails += 1
		print("FAIL: the first paper must be free")
	var letter: Dictionary = Rewards.BOATS.filter(func(b: Dictionary) -> bool: return b.id == "letter")[0]
	if Rewards.boat_available(letter) != Rewards.story_finished():
		fails += 1
		print("FAIL: Nell's letter is on sale only once the story is finished")
	for b: Dictionary in Rewards.BOATS:
		if b.id != "letter" and not Rewards.boat_available(b):
			fails += 1
			print("FAIL: %s should always be on sale" % b.id)
	if RunScenery.unlocked(true).size() != RunScenery.SETS.size():
		fails += 1
		print("FAIL: every chapter's landmark")
	print("REWARDS TEST %s (%d failed)" % ["PASS" if fails == 0 else "FAIL", fails])
	quit(1 if fails else 0)
