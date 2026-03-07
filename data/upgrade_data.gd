class_name UpgradeData
extends RefCounted

# Ship tiers: each tier defines the stats and the cost to upgrade TO that tier.
# Cost is paid in gold + items from player inventory.
static var ship_tiers: Array[Dictionary] = [
	{
		"tier": 0,
		"name": "Basic Shuttle",
		"cargo_capacity": 40.0,
		"speed": 1.0,
		"cost_gold": 0.0,
		"cost_items": {},
	},
	{
		"tier": 1,
		"name": "Cargo Freighter",
		"cargo_capacity": 50.0,
		"speed": 1.0,
		"cost_gold": 25.0,
		"cost_items": {&"refined_metal": 5.0, &"cogs": 3.0},
	},
	{
		"tier": 2,
		"name": "Heavy Hauler",
		"cargo_capacity": 65.0,
		"speed": 1.0,
		"cost_gold": 60.0,
		"cost_items": {&"refined_metal": 10.0, &"machinery": 3.0},
	},
	{
		"tier": 3,
		"name": "Star Barge",
		"cargo_capacity": 85.0,
		"speed": 1.0,
		"cost_gold": 120.0,
		"cost_items": {&"machinery": 8.0, &"electronics": 5.0},
	},
]

# Salesman tiers: each tier defines the stats and the cost to upgrade TO that tier.
static var salesman_tiers: Array[Dictionary] = [
	{
		"tier": 0,
		"name": "Novice",
		"buy_discount": 0.0,
		"sell_bonus": 0.0,
		"cost_gold": 0.0,
		"cost_items": {},
	},
	{
		"tier": 1,
		"name": "Trader",
		"buy_discount": 0.05,
		"sell_bonus": 0.05,
		"cost_gold": 20.0,
		"cost_items": {&"electronics": 2.0},
	},
	{
		"tier": 2,
		"name": "Merchant",
		"buy_discount": 0.10,
		"sell_bonus": 0.10,
		"cost_gold": 50.0,
		"cost_items": {&"electronics": 5.0, &"food": 3.0},
	},
	{
		"tier": 3,
		"name": "Master Merchant",
		"buy_discount": 0.15,
		"sell_bonus": 0.15,
		"cost_gold": 100.0,
		"cost_items": {&"electronics": 10.0, &"machinery": 5.0},
	},
]

static func get_ship_tier(tier: int) -> Dictionary:
	if tier < 0 or tier >= ship_tiers.size():
		return {}
	return ship_tiers[tier]

static func get_salesman_tier(tier: int) -> Dictionary:
	if tier < 0 or tier >= salesman_tiers.size():
		return {}
	return salesman_tiers[tier]

static func get_next_ship_tier(current_tier: int) -> Dictionary:
	return get_ship_tier(current_tier + 1)

static func get_next_salesman_tier(current_tier: int) -> Dictionary:
	return get_salesman_tier(current_tier + 1)
