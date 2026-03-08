class_name ConverterDef
extends Resource

@export var id: StringName
@export var name: String
@export var inputs: Dictionary = {}   # item_id -> float amount
@export var outputs: Dictionary = {}  # item_id -> float amount
@export var creation_cost: Dictionary = {}  # item_id -> float amount
@export var description: String = ""
@export var durability_loss: float = 5.0     # durability lost per run
@export var repair_cost: float = 0.2         # fraction of creation_cost to repair

func is_generator() -> bool:
	return inputs.is_empty()

func can_run(inventory: Dictionary) -> bool:
	for item_id in inputs:
		var needed: float = inputs[item_id]
		var have: float = inventory.get(item_id, 0.0)
		if have < needed - 0.001:
			return false
	return true

func _to_string() -> String:
	return name
