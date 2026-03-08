class_name ConverterRunner
extends RefCounted

# Consumer converters apply bonuses instead of producing gold
const CONSUMER_BONUSES := {
	&"population_center": {"max_pop": 5.0},
	&"construction_yard": {"max_pop": 3.0},
	&"military_base": {"tax_bonus": 0.1},
	&"luxury_market": {"tax_bonus": 0.15},
}

# Durability system
const DURABILITY_MAX := 100.0
const DURABILITY_LOSS_PER_RUN := 5.0
const REPAIR_COST_FRACTION := 0.2

## Run extraction for converters specified by the governor plan.
static func run_extraction(planet: Planet, extraction_ids: Array[StringName]) -> void:
	for conv_id: StringName in extraction_ids:
		if not GameData.converters.has(conv_id):
			continue
		if planet.converter_durability.get(conv_id, DURABILITY_MAX) <= 0.0:
			continue
		var converter: ConverterDef = GameData.converters[conv_id]
		if _run_once(planet, converter):
			_wear_converter(planet, conv_id)
			DebugLog.record_converter(planet.id, converter.name, converter.inputs.duplicate(), converter.outputs.duplicate(), false, {})

## Run production for converters specified by the governor plan (ordered by profit).
static func run_production(planet: Planet, production_ids: Array[StringName]) -> void:
	for conv_id: StringName in production_ids:
		if not GameData.converters.has(conv_id):
			continue
		# Skip broken converters
		if planet.converter_durability.get(conv_id, DURABILITY_MAX) <= 0.0:
			continue
		var converter: ConverterDef = GameData.converters[conv_id]
		if CONSUMER_BONUSES.has(converter.id):
			_run_consumer(planet, converter)
			_wear_converter(planet, conv_id)
		else:
			if _run_once(planet, converter):
				_wear_converter(planet, conv_id)
				DebugLog.record_converter(planet.id, converter.name, converter.inputs.duplicate(), converter.outputs.duplicate(), false, {})

static func _wear_converter(planet: Planet, conv_id: StringName) -> void:
	var current: float = planet.converter_durability.get(conv_id, DURABILITY_MAX)
	var loss: float = DURABILITY_LOSS_PER_RUN
	if GameData.converters.has(conv_id):
		loss = GameData.converters[conv_id].durability_loss
	planet.converter_durability[conv_id] = maxf(current - loss, 0.0)

## Get the repair cost fraction for a converter (from ConverterDef or default).
static func get_repair_fraction(conv_id: StringName) -> float:
	if GameData.converters.has(conv_id):
		return GameData.converters[conv_id].repair_cost
	return REPAIR_COST_FRACTION

## Repair a converter: deduct fraction of creation_cost, restore durability to max.
## Returns true if repair succeeded.
static func repair_converter(planet: Planet, conv_id: StringName) -> bool:
	if not GameData.converters.has(conv_id):
		return false
	var converter: ConverterDef = GameData.converters[conv_id]
	var frac: float = converter.repair_cost
	# Check planet can afford repair cost
	for item_id: StringName in converter.creation_cost:
		var cost: float = snapped(converter.creation_cost[item_id] * frac, 0.1)
		if cost > 0.0 and planet.inventory.get_amount(item_id) < cost:
			return false
	# Deduct cost
	for item_id: StringName in converter.creation_cost:
		var cost: float = snapped(converter.creation_cost[item_id] * frac, 0.1)
		if cost > 0.0:
			planet.inventory.remove(item_id, cost)
	planet.converter_durability[conv_id] = DURABILITY_MAX
	return true

static func _run_once(planet: Planet, converter: ConverterDef) -> bool:
	if not converter.can_run(planet.inventory.get_all_items()):
		return false
	for item_id in converter.inputs:
		planet.inventory.remove(item_id, converter.inputs[item_id])
	for item_id in converter.outputs:
		planet.inventory.add(item_id, converter.outputs[item_id])
	return true

## Consumer converters: consume inputs, apply bonus effects instead of producing gold.
static func _run_consumer(planet: Planet, converter: ConverterDef) -> void:
	if not converter.can_run(planet.inventory.get_all_items()):
		return
	for item_id in converter.inputs:
		planet.inventory.remove(item_id, converter.inputs[item_id])
	var bonuses: Dictionary = CONSUMER_BONUSES[converter.id]
	for key: String in bonuses:
		var current: float = planet.converter_bonuses.get(key, 0.0)
		planet.converter_bonuses[key] = current + bonuses[key]
	DebugLog.record_converter(planet.id, converter.name, converter.inputs.duplicate(), {}, true, bonuses.duplicate())
