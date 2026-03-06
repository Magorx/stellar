class_name ShipStats
extends Resource

@export var cargo_capacity: float = 20.0
@export var speed: float = 1.0  # planets per turn (1.0 = one hop per move)
@export var tier_name: String = "Basic Shuttle"
@export var tier: int = 0

func apply_tier(tier_data: Dictionary) -> void:
	tier = tier_data["tier"]
	tier_name = tier_data["name"]
	cargo_capacity = tier_data["cargo_capacity"]
	speed = tier_data["speed"]

func _to_string() -> String:
	return "%s (cargo: %.1ft, speed: %.1f)" % [tier_name, cargo_capacity, speed]
