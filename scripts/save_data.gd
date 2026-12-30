class_name SaveData
extends RefCounted

const SAVE_PATH: String = "user://save_data.cfg"
const SECTION: String = "scores"
const KEY_BEST: String = "best_score"


static func _key_for_stage(stage_id: int) -> String:
	return "%s_%d" % [KEY_BEST, stage_id]


static func load_best_score(stage_id: int = 0) -> int:
	var config: ConfigFile = ConfigFile.new()
	var err: Error = config.load(SAVE_PATH)
	if err != OK:
		return 0
	return int(config.get_value(SECTION, _key_for_stage(stage_id), config.get_value(SECTION, KEY_BEST, 0) if stage_id == 0 else 0))


static func save_best_score(score: int, stage_id: int = 0) -> int:
	var best: int = load_best_score(stage_id)
	if score > best:
		best = score
		var config: ConfigFile = ConfigFile.new()
		config.load(SAVE_PATH)
		config.set_value(SECTION, _key_for_stage(stage_id), best)
		if stage_id == 0:
			config.set_value(SECTION, KEY_BEST, best)
		config.save(SAVE_PATH)
	return best
