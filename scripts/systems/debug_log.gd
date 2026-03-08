class_name DebugLog
extends RefCounted

## Centralized data collector for debug/diagnostics.
## Game systems write here; debug UI reads from here.
## Data is stored per-turn in a history ring buffer (keeps last MAX_HISTORY turns).

const MAX_HISTORY := 50

# History: {turn_number: {snapshots: {planet_id: {...}}, trades: {planet_id: [...]}, converters: {planet_id: [...]}}}
static var _history: Dictionary = {}
static var _turn_list: Array[int] = []  # sorted turn numbers for navigation

static var current_turn: int = 0

# Per-turn accumulators (written to during a turn, archived at next begin_turn or on read)
static var _cur_snapshots: Dictionary = {}
static var _cur_trades: Dictionary = {}
static var _cur_converters: Dictionary = {}
static var _cur_governor: Dictionary = {}  # planet_id -> {extraction_ids, production_ids, buy_orders, sell_orders}
static var _cur_inventories: Dictionary = {}  # planet_id -> {item_id -> float}

## Call at the start of each turn.
static func begin_turn(turn: int) -> void:
	# Archive previous turn data if any
	if current_turn > 0:
		_archive_turn(current_turn)
	current_turn = turn
	_cur_snapshots.clear()
	_cur_trades.clear()
	_cur_converters.clear()
	_cur_governor.clear()
	_cur_inventories.clear()

static func _archive_turn(turn: int) -> void:
	_history[turn] = {
		"snapshots": _cur_snapshots.duplicate(true),
		"trades": _cur_trades.duplicate(true),
		"converters": _cur_converters.duplicate(true),
		"governor": _cur_governor.duplicate(true),
		"inventories": _cur_inventories.duplicate(true),
	}
	if turn not in _turn_list:
		_turn_list.append(turn)
		_turn_list.sort()
	# Evict oldest if over limit
	while _turn_list.size() > MAX_HISTORY:
		var oldest: int = _turn_list[0]
		_history.erase(oldest)
		_turn_list.remove_at(0)

## Record population snapshot after growth phase.
static func record_pop_snapshot(planet_id: int, old_pop: float, new_pop: float, sat: float, tax_income: float, fulfillments: Array) -> void:
	_cur_snapshots[planet_id] = {
		"pop_old": old_pop,
		"pop_new": new_pop,
		"satisfaction": sat,
		"tax_income": tax_income,
		"fulfillments": fulfillments,
	}

## Record a trade between two planets.
static func record_trade(buyer_id: int, seller_id: int, item_id: StringName, amount: float, gold_cost: float) -> void:
	if not _cur_trades.has(buyer_id):
		_cur_trades[buyer_id] = []
	_cur_trades[buyer_id].append({
		"item_id": item_id, "amount": amount, "gold_cost": gold_cost,
		"partner_id": seller_id, "is_buy": true,
	})
	if not _cur_trades.has(seller_id):
		_cur_trades[seller_id] = []
	_cur_trades[seller_id].append({
		"item_id": item_id, "amount": amount, "gold_cost": gold_cost,
		"partner_id": buyer_id, "is_buy": false,
	})

## Record a converter run on a planet.
static func record_converter(planet_id: int, converter_name: String, inputs: Dictionary, outputs: Dictionary, is_consumer: bool, bonuses: Dictionary) -> void:
	if not _cur_converters.has(planet_id):
		_cur_converters[planet_id] = []
	_cur_converters[planet_id].append({
		"name": converter_name,
		"inputs": inputs.duplicate(),
		"outputs": outputs.duplicate(),
		"is_consumer": is_consumer,
		"bonuses": bonuses.duplicate(),
	})

## Record governor decisions for a planet.
static func record_governor(planet_id: int, extraction_ids: Array[StringName], production_ids: Array[StringName], buy_orders: Array, sell_orders: Array, repair_ids: Array[StringName] = []) -> void:
	var buys: Array = []
	for o in buy_orders:
		buys.append({"item_id": o.item_id, "amount": o.amount, "price": o.price})
	var sells: Array = []
	for o in sell_orders:
		sells.append({"item_id": o.item_id, "amount": o.amount, "price": o.price})
	_cur_governor[planet_id] = {
		"extraction_ids": Array(extraction_ids),
		"production_ids": Array(production_ids),
		"repair_ids": Array(repair_ids),
		"buy_orders": buys,
		"sell_orders": sells,
	}

static func get_governor_for(planet_id: int, turn: int = -1) -> Dictionary:
	if turn < 0 or turn == current_turn:
		return _cur_governor.get(planet_id, {})
	if _history.has(turn):
		return _history[turn].get("governor", {}).get(planet_id, {})
	return {}

## Get available turns for navigation (sorted).
static func get_turn_list() -> Array[int]:
	var result: Array[int] = _turn_list.duplicate()
	if current_turn > 0 and current_turn not in result:
		result.append(current_turn)
		result.sort()
	return result

## Get data for a specific turn. If turn == current_turn, use live data.
static func get_planet_snapshot(planet_id: int, turn: int = -1) -> Dictionary:
	if turn < 0 or turn == current_turn:
		return _cur_snapshots.get(planet_id, {})
	if _history.has(turn):
		return _history[turn]["snapshots"].get(planet_id, {})
	return {}

static func get_trades_for(planet_id: int, turn: int = -1) -> Array:
	if turn < 0 or turn == current_turn:
		return _cur_trades.get(planet_id, [])
	if _history.has(turn):
		return _history[turn]["trades"].get(planet_id, [])
	return []

static func get_converters_for(planet_id: int, turn: int = -1) -> Array:
	if turn < 0 or turn == current_turn:
		return _cur_converters.get(planet_id, [])
	if _history.has(turn):
		return _history[turn]["converters"].get(planet_id, [])
	return []

## Record a planet's full inventory snapshot for graphing.
static func record_inventory(planet_id: int, items: Dictionary) -> void:
	_cur_inventories[planet_id] = items.duplicate()

## Get inventory history across all stored turns.
## Returns {turn -> {planet_id -> {item_id -> float}}}
static func get_inventory_history() -> Dictionary:
	var result: Dictionary = {}
	for turn: int in _turn_list:
		if _history.has(turn) and _history[turn].has("inventories"):
			result[turn] = _history[turn]["inventories"]
	if current_turn > 0 and not _cur_inventories.is_empty():
		result[current_turn] = _cur_inventories
	return result

## Export full state for saving. Only inventories are saved (for graphs).
static func export_save() -> Dictionary:
	# Archive current turn so it's included
	var save_history: Dictionary = {}
	for turn: int in _turn_list:
		if _history.has(turn) and _history[turn].has("inventories"):
			var inv_data: Dictionary = {}
			var invs: Dictionary = _history[turn]["inventories"]
			for pid in invs:
				var items: Dictionary = {}
				for item_id in invs[pid]:
					items[str(item_id)] = invs[pid][item_id]
				inv_data[str(pid)] = items
			save_history[str(turn)] = inv_data
	# Include current turn
	if current_turn > 0 and not _cur_inventories.is_empty():
		var inv_data: Dictionary = {}
		for pid in _cur_inventories:
			var items: Dictionary = {}
			for item_id in _cur_inventories[pid]:
				items[str(item_id)] = _cur_inventories[pid][item_id]
			inv_data[str(pid)] = items
		save_history[str(current_turn)] = inv_data
	return {"current_turn": current_turn, "inventories": save_history}

## Import saved state, restoring inventory history for graphs.
static func import_save(data: Dictionary) -> void:
	_history.clear()
	_turn_list.clear()
	_cur_snapshots.clear()
	_cur_trades.clear()
	_cur_converters.clear()
	_cur_governor.clear()
	_cur_inventories.clear()
	current_turn = int(data.get("current_turn", 0))
	var inv_history: Dictionary = data.get("inventories", {})
	for turn_str: String in inv_history:
		var turn := int(turn_str)
		var inv_data: Dictionary = {}
		for pid_str: String in inv_history[turn_str]:
			var pid := int(pid_str)
			var items: Dictionary = {}
			for item_id_str: String in inv_history[turn_str][pid_str]:
				items[StringName(item_id_str)] = float(inv_history[turn_str][pid_str][item_id_str])
			inv_data[pid] = items
		if turn == current_turn:
			_cur_inventories = inv_data
		else:
			_history[turn] = {"snapshots": {}, "trades": {}, "converters": {}, "governor": {}, "inventories": inv_data}
			_turn_list.append(turn)
	_turn_list.sort()
