class_name SaveData
extends RefCounted

const PATH := "user://climb.cfg"


static func load_all() -> Dictionary:
	var data := {"coins": 0, "best": 0.0, "runs": 0, "tuning": Tuning.defaults()}
	var cfg := ConfigFile.new()
	if cfg.load(PATH) != OK:
		return data
	data["coins"] = int(cfg.get_value("game", "coins", 0))
	data["best"] = float(cfg.get_value("game", "best", 0.0))
	data["runs"] = int(cfg.get_value("game", "runs", 0))
	var raw: Variant = cfg.get_value("game", "tuning", {})
	if raw is Dictionary:
		data["tuning"] = Tuning.sanitize(raw)
	return data


static func save_all(data: Dictionary) -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("game", "coins", int(data["coins"]))
	cfg.set_value("game", "best", float(data["best"]))
	cfg.set_value("game", "runs", int(data["runs"]))
	cfg.set_value("game", "tuning", data["tuning"])
	cfg.save(PATH)
