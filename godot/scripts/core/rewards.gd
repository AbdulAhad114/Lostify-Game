class_name Rewards
extends RefCounted
## Reasons to come back.
##
## Lucky stars found on any run go into a bank that is never spent: as the
## total grows, new papers for the boat unlock. Every day there is one daily
## challenge (a chapter and a goal, the same for every player that day);
## finishing it on consecutive days builds a streak with a growing bonus.
##
## Saved in [rewards] of SaveGame: bank, paper, daily_done, streak, streak_day.

const PAPERS := [
	{"id": "sunflower", "name": "Sunflower", "cost": 0, "color": Color(1.0, 0.8, 0.16), "tex": "notebook_paper"},
	{"id": "newspaper", "name": "Evening paper", "cost": 15, "color": Color(0.95, 0.93, 0.86), "tex": "newspaper"},
	{"id": "postbox", "name": "Postbox red", "cost": 30, "color": Color(0.92, 0.18, 0.1), "tex": "notebook_paper"},
	{"id": "seaglass", "name": "Sea glass", "cost": 50, "color": Color(0.5, 0.88, 0.72), "tex": "notebook_paper"},
	{"id": "kite", "name": "Kite blue", "cost": 75, "color": Color(0.3, 0.55, 0.98), "tex": "notebook_paper"},
	{"id": "gold", "name": "Gold foil", "cost": 110, "color": Color(1.0, 0.78, 0.32), "tex": "notebook_paper", "glow": 0.32},
]

## Boats bought with bottle caps found on the water. Caps are spent;
## lucky stars (above) only ever bank up and unlock papers.
const BOATS := [
	{"id": "paper", "name": "Paper boat", "cost": 0, "desc": "Mira's classic fold. Soaks in the rain.",
		"soak": 1.0, "thrust": 1.0, "damage": 1.0, "capsize": 1.0},
	{"id": "tub", "name": "Paper tub", "cost": 40, "desc": "Folded short and fat: slow, but almost impossible to tip over.",
		"soak": 1.0, "thrust": 0.9, "damage": 1.0, "capsize": 1.4},
	{"id": "tall", "name": "Tall-sail fold", "cost": 60, "desc": "A taller sail: the wind pushes it along, and over, more.",
		"soak": 1.0, "thrust": 1.08, "damage": 1.0, "capsize": 0.9},
	{"id": "waxed", "name": "Waxed paper boat", "cost": 90, "desc": "Rubbed all over with a white crayon: the water beads off it for a while.",
		"soak": 0.7, "thrust": 1.0, "damage": 1.0, "capsize": 1.0},
	{"id": "card", "name": "Cereal-box boat", "cost": 120, "desc": "Thin card, double folded. Takes knocks well; a little heavy.",
		"soak": 0.85, "thrust": 0.94, "damage": 0.75, "capsize": 1.1},
	{"id": "twin", "name": "Paper catamaran", "cost": 150, "desc": "Two little boats tied with a lolly stick: steady and quick enough.",
		"soak": 1.0, "thrust": 1.04, "damage": 1.0, "capsize": 1.35},
	{"id": "canoe", "name": "Paper canoe", "cost": 200, "desc": "Folded long and low: quicker, but tips more easily.",
		"soak": 1.0, "thrust": 1.15, "damage": 1.0, "capsize": 0.85},
	{"id": "letter", "name": "Nell's letter", "cost": 100, "needs": "finished", "desc": "Folded from the old keeper's last letter, with Nell's blessing. Old rag paper, fifty years in a tin: it soaks slowly and takes a knock.",
		"soak": 0.75, "thrust": 1.02, "damage": 0.8, "capsize": 1.05},
	{"id": "wooden", "name": "Wooden toy boat", "cost": 1200, "desc": "Carved pine, varnished, a cotton sail. Hardly soaks; shrugs off knocks.",
		"soak": 0.3, "thrust": 0.95, "damage": 0.5, "capsize": 1.3},
	{"id": "rc", "name": "RC speedboat", "cost": 2500, "desc": "Battery and propeller. Fast, sealed and sturdy.",
		"soak": 0.15, "thrust": 1.35, "damage": 0.6, "capsize": 1.2},
]

const GOALS := [
	{"id": "clean", "text": "Finish without sinking once"},
	{"id": "stars", "text": "Find %d lucky stars"},
	{"id": "fast", "text": "Finish in under %d:%02d"},
	{"id": "dry", "text": "Finish with the paper above 60%"},
	{"id": "storm", "text": "Finish in the storm", "weather": "storm"},
	{"id": "hard", "text": "Finish on Hard", "difficulty": "hard"},
	{"id": "night", "text": "Finish at night", "time": "night"},
]
const FINISH_BONUS := 3
const CLEAN_BONUS := 2
const DAILY_BONUS := 10


static func bank() -> int:
	return int(SaveGame.get_value("rewards", "bank", 0))


## Add to the bank (stretch stars, Paper Run distance). Tests never save.
static func add_bank(n: int) -> void:
	if n <= 0 or OS.get_cmdline_user_args().has("--autotest"):
		return
	SaveGame.set_value("rewards", "bank", bank() + n)


## Spend banked stars (Paper Run's second chance). False if there aren't enough.
static func spend(n: int) -> bool:
	if bank() < n:
		return false
	if not OS.get_cmdline_user_args().has("--autotest"):
		SaveGame.set_value("rewards", "bank", bank() - n)
	return true


# ------------------------------------------------------------ caps and boats

static func caps() -> int:
	return int(SaveGame.get_value("rewards", "caps", 0))


static func add_caps(n: int, write := true) -> void:
	if n <= 0 or OS.get_cmdline_user_args().has("--autotest"):
		return
	SaveGame.set_value("rewards", "caps", caps() + n, write)


static func owned_boats() -> Array:
	return SaveGame.get_value("rewards", "boats", ["paper"])


static func boat() -> Dictionary:
	var id: String = SaveGame.get_value("rewards", "boat", "paper")
	for b: Dictionary in BOATS:
		if b.id == id and owned_boats().has(id):
			return b
	return BOATS[0]


## The whole story played through, Chapter 7's ending seen.
static func story_finished() -> bool:
	return bool(SaveGame.get_value("record", "finished", false))


## Is this boat on sale yet? (Nell's letter waits for the end of the story.)
static func boat_available(b: Dictionary) -> bool:
	return String(b.get("needs", "")) != "finished" or story_finished()


## Buy a boat with caps (and sail it). False if there aren't enough.
static func buy_boat(id: String) -> bool:
	for b: Dictionary in BOATS:
		if b.id != id:
			continue
		if not boat_available(b):
			return false
		if owned_boats().has(id):
			equip_boat(id)
			return true
		if caps() < int(b.cost):
			return false
		var owned := owned_boats().duplicate()
		owned.append(id)
		SaveGame.set_value("rewards", "caps", caps() - int(b.cost), false)
		SaveGame.set_value("rewards", "boats", owned, false)
		equip_boat(id)
		return true
	return false


static func equip_boat(id: String) -> void:
	if owned_boats().has(id):
		SaveGame.set_value("rewards", "boat", id)


static func apply_boat(pb: PaperBoat, ctl: BoatController, b := {}) -> void:
	if b.is_empty():
		b = boat()
	pb.set_model(b.id)
	if b.id == "letter":
		# the letter itself: old cream paper, the pencil still showing
		pb.material.set_shader_parameter("paper_color", Color(1.0, 0.97, 0.9))
		pb.material.set_shader_parameter("paper_tex", load("res://assets/gen/nell_letter.png"))
		pb.material.set_shader_parameter("glow", 0.12)
	elif PaperBoat.PAPER_FOLDS.has(b.id):
		apply_paper(pb)
	if ctl:
		ctl.model = {"soak": b.soak, "thrust": b.thrust, "damage": b.damage, "capsize": b.capsize}


static func unlocked() -> Array:
	var b := bank()
	return PAPERS.filter(func(p: Dictionary) -> bool: return b >= int(p.cost))


static func next_locked() -> Dictionary:
	var b := bank()
	for p: Dictionary in PAPERS:
		if b < int(p.cost):
			return p
	return {}


static func paper() -> Dictionary:
	var id: String = SaveGame.get_value("rewards", "paper", "sunflower")
	for p: Dictionary in unlocked():
		if p.id == id:
			return p
	return PAPERS[0]


## Choose the next unlocked paper; returns it.
static func cycle_paper() -> Dictionary:
	var list := unlocked()
	var cur := paper()
	var i := 0
	for j in list.size():
		if list[j].id == cur.id:
			i = j
	var nxt: Dictionary = list[(i + 1) % list.size()]
	SaveGame.set_value("rewards", "paper", nxt.id)
	return nxt


static func apply_paper(boat: PaperBoat, p := {}) -> void:
	if boat.model_id == "letter":
		return              # the letter is its own paper
	if p.is_empty():
		p = paper()
	var m := boat.material
	m.set_shader_parameter("paper_color", p.color)
	m.set_shader_parameter("paper_tex", load("res://assets/gen/%s.png" % p.tex))
	m.set_shader_parameter("glow", float(p.get("glow", 0.16)))


# ------------------------------------------------------------ daily challenge

static func day_index() -> int:
	var d := Time.get_date_dict_from_system()
	return int(Time.get_unix_time_from_datetime_dict({"year": d.year, "month": d.month, "day": d.day})) / 86400


## Today's challenge: {chapter, goal, text, need, and any forced options}.
static func daily(day := -1) -> Dictionary:
	if day < 0:
		day = day_index()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("paper sea daily %d" % day)
	var g: Dictionary = GOALS[rng.randi() % GOALS.size()].duplicate()
	var c := {"chapter": 1 + rng.randi() % 3, "goal": g.id, "day": day}
	match g.id:
		"stars":
			c.need = rng.randi_range(6, 9)
			c.text = g.text % c.need
		"fast":
			c.need = ({1: 420, 2: 390, 3: 400}[c.chapter] as int) - rng.randi_range(0, 4) * 15
			c.text = g.text % [int(c.need) / 60, int(c.need) % 60]
		_:
			c.text = g.text
	for k: String in ["weather", "difficulty", "time"]:
		if g.has(k):
			c[k] = g[k]
	return c


static func daily_done_today() -> bool:
	return int(SaveGame.get_value("rewards", "daily_done", -1)) == day_index()


## The streak as it stands today (a missed day breaks it).
static func streak() -> int:
	var last := int(SaveGame.get_value("rewards", "streak_day", -10))
	if day_index() - last > 1:
		return 0
	return int(SaveGame.get_value("rewards", "streak", 0))


static func daily_met(c: Dictionary, r: Dictionary) -> bool:
	match String(c.goal):
		"clean":
			return int(r.sinks) == 0
		"stars":
			return int(r.stars) >= int(c.need)
		"fast":
			return float(r.time) < float(c.need)
		"dry":
			return float(r.paper) > 0.6
		"storm":
			return r.weather == "storm"
		"hard":
			return r.difficulty == "hard"
		"night":
			return bool(r.night)
	return false


## Bank a finished run. `r`: chapter, stars, sinks, time, paper (0..1),
## weather, difficulty, night, daily (bool). Returns lines for the end card.
static func finish(r: Dictionary) -> String:
	var before := bank()
	var earned := int(r.stars) + FINISH_BONUS + (CLEAN_BONUS if int(r.sinks) == 0 else 0)
	var lines: Array[String] = []
	if r.get("daily", false) and not daily_done_today():
		var c := daily()
		if int(r.chapter) == int(c.chapter) and daily_met(c, r):
			var s := streak() + 1
			var bonus := DAILY_BONUS + mini(s - 1, 7) * 2
			earned += bonus
			SaveGame.set_value("rewards", "daily_done", day_index(), false)
			SaveGame.set_value("rewards", "streak", s, false)
			SaveGame.set_value("rewards", "streak_day", day_index(), false)
			lines.append("Daily challenge done!  Streak: %d day%s  (+%d)" % [s, "" if s == 1 else "s", bonus])
		else:
			lines.append("Daily challenge not met — try again today: %s" % c.text)
	if OS.get_cmdline_user_args().has("--autotest"):
		return "\n".join(lines)
	SaveGame.set_value("rewards", "bank", before + earned)
	lines.insert(0, "+%d lucky stars banked  (%d in all)" % [earned, before + earned])
	for p: Dictionary in PAPERS:
		if before < int(p.cost) and before + earned >= int(p.cost):
			lines.append("New boat paper unlocked: %s!" % p.name)
	return "\n".join(lines)
