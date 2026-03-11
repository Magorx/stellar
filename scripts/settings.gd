class_name Settings
extends RefCounted

## Global game settings singleton, persisted to user://settings.cfg

# Visualization
static var show_trade_routes: bool = true
static var show_population_labels: bool = true
static var show_cargo_animations: bool = true
static var show_space_background: bool = true

# Gameplay
static var pre_sim_turns: int = 0

const SAVE_PATH := "user://settings.cfg"

static func save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("visualization", "show_trade_routes", show_trade_routes)
	cfg.set_value("visualization", "show_population_labels", show_population_labels)
	cfg.set_value("visualization", "show_cargo_animations", show_cargo_animations)
	cfg.set_value("visualization", "show_space_background", show_space_background)
	cfg.set_value("gameplay", "pre_sim_turns", pre_sim_turns)
	cfg.save(SAVE_PATH)

static func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	show_trade_routes = cfg.get_value("visualization", "show_trade_routes", true)
	show_population_labels = cfg.get_value("visualization", "show_population_labels", true)
	show_cargo_animations = cfg.get_value("visualization", "show_cargo_animations", true)
	show_space_background = cfg.get_value("visualization", "show_space_background", true)
	pre_sim_turns = cfg.get_value("gameplay", "pre_sim_turns", 0)
