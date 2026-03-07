class_name Player
extends RefCounted

var inventory: Inventory
var ship: ShipStats
var salesman: SalesmanStats
var current_planet_id: int = -1
var cost_basis: Dictionary = {}  # item_id -> avg purchase price per ton

func _init() -> void:
	inventory = Inventory.new()
	ship = ShipStats.new()
	salesman = SalesmanStats.new()
	inventory.capacity = ship.cargo_capacity

func update_cargo_capacity() -> void:
	inventory.capacity = ship.cargo_capacity

func get_gold() -> float:
	return inventory.get_amount(&"gold")

func _to_string() -> String:
	return "Player at planet %d | Gold: %.1f$ | Cargo: %.1f/%.1f" % [
		current_planet_id, get_gold(),
		inventory.get_total_weight(), inventory.capacity
	]
