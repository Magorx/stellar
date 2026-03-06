class_name SalesmanStats
extends Resource

@export var buy_discount: float = 0.0   # 0.0 = no discount, 0.1 = 10% cheaper
@export var sell_bonus: float = 0.0     # 0.0 = no bonus, 0.1 = 10% more revenue
@export var tier_name: String = "Novice"
@export var tier: int = 0

func apply_tier(tier_data: Dictionary) -> void:
	tier = tier_data["tier"]
	tier_name = tier_data["name"]
	buy_discount = tier_data["buy_discount"]
	sell_bonus = tier_data["sell_bonus"]

func get_buy_multiplier() -> float:
	return 1.0 - buy_discount

func get_sell_multiplier() -> float:
	return 1.0 + sell_bonus

func _to_string() -> String:
	return "%s (buy -%.0f%%, sell +%.0f%%)" % [tier_name, buy_discount * 100, sell_bonus * 100]
