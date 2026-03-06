class_name Inventory
extends RefCounted

var _items: Dictionary = {}  # StringName -> float
var capacity: float = -1.0   # -1 means unlimited (planets)

func get_amount(item_id: StringName) -> float:
	return _items.get(item_id, 0.0)

func get_total_weight() -> float:
	var total := 0.0
	for amount in _items.values():
		total += amount
	return total

func get_free_space() -> float:
	if capacity < 0:
		return INF
	return max(capacity - get_total_weight(), 0.0)

func has(item_id: StringName, amount: float) -> bool:
	return get_amount(item_id) >= amount - 0.001

func add(item_id: StringName, amount: float) -> bool:
	if amount <= 0:
		return false
	if capacity >= 0 and amount > get_free_space() + 0.001:
		return false
	_items[item_id] = snapped(get_amount(item_id) + amount, 0.1)
	return true

func remove(item_id: StringName, amount: float) -> bool:
	if amount <= 0:
		return false
	if not has(item_id, amount):
		return false
	var new_val: float = snapped(get_amount(item_id) - amount, 0.1)
	if new_val <= 0.001:
		_items.erase(item_id)
	else:
		_items[item_id] = new_val
	return true

func transfer_to(target: Inventory, item_id: StringName, amount: float) -> bool:
	if not has(item_id, amount):
		return false
	if target.capacity >= 0 and amount > target.get_free_space() + 0.001:
		return false
	remove(item_id, amount)
	target.add(item_id, amount)
	return true

func get_all_items() -> Dictionary:
	return _items.duplicate()

func clear() -> void:
	_items.clear()

func _to_string() -> String:
	var parts: PackedStringArray = []
	for id in _items:
		parts.append("%s: %.1ft" % [id, _items[id]])
	return ", ".join(parts)
