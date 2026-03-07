class_name ConverterRunner
extends RefCounted

const GENERATOR_STOCK_CAP := 25.0  # Don't produce if output stock >= this

# Consumer converters apply bonuses instead of producing gold
const CONSUMER_BONUSES := {
	&"population_center": {"max_pop": 5.0},
	&"construction_yard": {"max_pop": 3.0},
	&"military_base": {"tax_bonus": 0.1},
	&"luxury_market": {"tax_bonus": 0.15},
}

## Run all generators (zero-input converters) on a planet once.
## Throttled: skip if output stock is already high.
static func run_extraction(planet: Planet) -> void:
	for converter in planet.get_generators():
		# Throttle: don't produce into a glut
		var throttled := false
		for item_id: StringName in converter.outputs:
			if planet.inventory.get_amount(item_id) >= GENERATOR_STOCK_CAP:
				throttled = true
				break
		if not throttled:
			if _run_once(planet, converter):
				DebugLog.record_converter(planet.id, converter.name, converter.inputs.duplicate(), converter.outputs.duplicate(), false, {})

## Run all non-generator converters on a planet once (if inputs available).
## Consumer converters accumulate bonuses on Planet instead of producing gold.
static func run_production(planet: Planet) -> void:
	for converter in planet.get_producers():
		if CONSUMER_BONUSES.has(converter.id):
			_run_consumer(planet, converter)
		else:
			if _run_once(planet, converter):
				DebugLog.record_converter(planet.id, converter.name, converter.inputs.duplicate(), converter.outputs.duplicate(), false, {})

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
