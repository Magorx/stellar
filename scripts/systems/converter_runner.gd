class_name ConverterRunner
extends RefCounted

# No consumer bonuses — consumables are now tradeable items
# produced by assembler converters and consumed via planet actions.
const CONSUMER_BONUSES := {}

# Durability system
const DURABILITY_MAX := 100.0
const DURABILITY_LOSS_PER_RUN := 5.0
const REPAIR_COST_FRACTION := 0.2

## Run extraction for converters specified by the governor plan.
static func run_extraction(planet: Planet, extraction_ids: Array[StringName], galaxy: Galaxy) -> void:
	for conv_id: StringName in extraction_ids:
		if not GameData.converters.has(conv_id):
			continue
		if planet.converter_durability.get(conv_id, DURABILITY_MAX) <= 0.0:
			continue
		var converter: ConverterDef = GameData.converters[conv_id]
		if _run_once(planet, converter):
			_wear_converter(planet, conv_id)
			# Apply extraction multiplier for each output
			for out_id: StringName in converter.outputs:
				var mult: float = galaxy.economy.get_extraction_mult(out_id)
				if absf(mult - 1.0) > 0.001:
					var base_amount: float = converter.outputs[out_id]
					var extra: float = snapped(base_amount * (mult - 1.0), 0.1)
					if extra > 0.0:
						planet.inventory.add(out_id, extra)
					elif extra < 0.0:
						planet.inventory.remove(out_id, minf(-extra, planet.inventory.get_amount(out_id)))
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
				# Track illegal production + dark efficiency bonus
				var has_illegal_output := false
				for out_id: StringName in converter.outputs:
					if GameData.items.has(out_id) and GameData.items[out_id].is_illegal:
						has_illegal_output = true
						break
				if has_illegal_output:
					ReputationSystem.record_dark_production(planet.id)
					# Dark planets produce illegal goods more efficiently (up to +20%)
					var dark_bonus: float = ReputationSystem.darkness(planet) * 0.2
					if dark_bonus > 0.0:
						for out_id: StringName in converter.outputs:
							var extra: float = snapped(converter.outputs[out_id] * dark_bonus, 0.1)
							if extra >= 0.1:
								planet.inventory.add(out_id, extra)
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

## Repair a converter: deduct gold (fraction of gold creation_cost), restore durability to max.
## Returns true if repair succeeded.
static func repair_converter(planet: Planet, conv_id: StringName) -> bool:
	if not GameData.converters.has(conv_id):
		return false
	var gold_cost: float = get_repair_gold_cost(conv_id)
	if gold_cost > 0.0 and planet.inventory.get_amount(&"gold") < gold_cost:
		return false
	if gold_cost > 0.0:
		planet.inventory.remove(&"gold", gold_cost)
	planet.converter_durability[conv_id] = DURABILITY_MAX
	return true

## Get the gold cost to repair a converter.
static func get_repair_gold_cost(conv_id: StringName) -> float:
	if not GameData.converters.has(conv_id):
		return 0.0
	var converter: ConverterDef = GameData.converters[conv_id]
	var gold_in_cost: float = converter.creation_cost.get(&"gold", 0.0)
	return snapped(gold_in_cost * converter.repair_cost, 0.1)

static func _run_once(planet: Planet, converter: ConverterDef) -> bool:
	# Check against available stock (excludes route-reserved transit cargo)
	for item_id in converter.inputs:
		if planet.get_available(item_id) < converter.inputs[item_id] - 0.001:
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
