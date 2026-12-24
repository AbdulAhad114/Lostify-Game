class_name SaveGame
extends RefCounted
## Settings and the player's place in the story, kept on the device
## (user://paper_sea.cfg) so closing the game doesn't lose the journey.
##
## [settings]  difficulty, weather, night, camera, quality, sound
## [progress]  checkpoint reached, crayons found, paper condition, time played
## [record]    best time, chapters finished

const PATH := "user://paper_sea.cfg"

static var _cfg: ConfigFile


static func _file() -> ConfigFile:
	if _cfg == null:
		_cfg = ConfigFile.new()
		_cfg.load(PATH)     # a missing file is fine: defaults apply
	return _cfg


static func get_value(section: String, key: String, default: Variant) -> Variant:
	return _file().get_value(section, key, default)


static func set_value(section: String, key: String, value: Variant, write := true) -> void:
	_file().set_value(section, key, value)
	if write:
		flush()


static func flush() -> void:
	if OS.get_cmdline_user_args().has("--autotest"):
		return     # tests never touch the player's save
	_file().save(PATH)


static func has_progress() -> bool:
	return int(get_value("progress", "checkpoint", -1)) > 0


static func save_progress(cp: int, crayons: Array, wet: float, play_time: float, history: Array) -> void:
	var f := _file()
	f.set_value("progress", "checkpoint", cp)
	f.set_value("progress", "crayons", crayons)
	f.set_value("progress", "wet", wet)
	f.set_value("progress", "time", play_time)
	f.set_value("progress", "history", history)
	flush()


static func clear_progress() -> void:
	var f := _file()
	if f.has_section("progress"):
		f.erase_section("progress")
	flush()
