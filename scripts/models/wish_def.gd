class_name WishDef
extends Resource

@export var id: StringName
@export var name: String
## Item IDs in priority order: best fulfillment first, worst last.
@export var tiers: Array[StringName] = []
@export var base_amount_per_pop: float = 0.1
## Primary wishes use 0.6 satisfaction weight; cultural wishes share the remaining 0.4.
@export var is_primary: bool = false
