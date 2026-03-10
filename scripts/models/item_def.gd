class_name ItemDef
extends Resource

@export var id: StringName
@export var name: String
@export var standard_price: float = 1.0  # in gold (tons)
@export var is_illegal: bool = false
@export var is_consumable: bool = false
@export var color: Color = Color.WHITE
@export var description: String = ""
@export var sprite: Texture2D = null

func _to_string() -> String:
	return "%s ($%.1f)" % [name, standard_price]
