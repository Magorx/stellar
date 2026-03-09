class_name GalaxyEconomy
extends RefCounted

## Central tunable parameters for galaxy-wide economic control.
## All multipliers default to 1.0 (no effect). Tweak for global events.

var tax_rate_multiplier: float = 1.0
var trade_bandwidth_multiplier: float = 1.0
var population_growth_multiplier: float = 1.0
var extraction_multiplier: float = 1.0
var fuel_cost_multiplier: float = 1.0

## Per-item extraction overrides (for scarcity events). item_id -> float multiplier.
var item_extraction_multipliers: Dictionary = {}

func get_extraction_mult(item_id: StringName) -> float:
	return extraction_multiplier * item_extraction_multipliers.get(item_id, 1.0)
