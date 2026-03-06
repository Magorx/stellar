class_name ConverterRunner
extends RefCounted

## Run all generators (zero-input converters) on a planet once.
static func run_extraction(planet: Planet) -> void:
	for converter in planet.get_generators():
		_run_once(planet, converter)

## Run all non-generator converters on a planet once (if inputs available).
static func run_production(planet: Planet) -> void:
	for converter in planet.get_producers():
		_run_once(planet, converter)

static func _run_once(planet: Planet, converter: ConverterDef) -> void:
	if not converter.can_run(planet.inventory.get_all_items()):
		return
	# Consume inputs
	for item_id in converter.inputs:
		planet.inventory.remove(item_id, converter.inputs[item_id])
	# Produce outputs
	for item_id in converter.outputs:
		planet.inventory.add(item_id, converter.outputs[item_id])
