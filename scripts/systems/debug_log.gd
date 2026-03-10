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
static var _cur_route_moves: Dictionary = {}  # planet_id -> [{item_id, amount, from_id, to_id, is_delivery, gold_cost}]
static var _cur_thefts: Dictionary = {}  # planet_id -> [{item_id, amount, route_id}]
static var _cur_routes: Dictionary = {}  # planet_id -> [{route_id, item_id, seller_id, buyer_id, path, amount_per_turn, agreed_price, turns_active, hop_taxes, cargo_in_transit, fuel_needed, fuel_used, role}]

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
	_cur_route_moves.clear()
	_cur_thefts.clear()
	_cur_routes.clear()

static func _archive_turn(turn: int) -> void:
	_history[turn] = {
		"snapshots": _cur_snapshots.duplicate(true),
		"trades": _cur_trades.duplicate(true),
		"converters": _cur_converters.duplicate(true),
		"governor": _cur_governor.duplicate(true),
		"inventories": _cur_inventories.duplicate(true),
		"route_moves": _cur_route_moves.duplicate(true),
		"thefts": _cur_thefts.duplicate(true),
		"routes": _cur_routes.duplicate(true),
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

## Record a route cargo move (hop or delivery) relevant to a planet.
static func record_route_move(planet_id: int, item_id: StringName, amount: float, from_id: int, to_id: int, is_delivery: bool, gold_cost: float) -> void:
	if not _cur_route_moves.has(planet_id):
		_cur_route_moves[planet_id] = []
	_cur_route_moves[planet_id].append({
		"item_id": item_id, "amount": amount,
		"from_id": from_id, "to_id": to_id,
		"is_delivery": is_delivery, "gold_cost": gold_cost,
	})

static func get_route_moves_for(planet_id: int, turn: int = -1) -> Array:
	if turn < 0 or turn == current_turn:
		return _cur_route_moves.get(planet_id, [])
	if _history.has(turn):
		return _history[turn].get("route_moves", {}).get(planet_id, [])
	return []

## Record a cargo theft by an intermediary planet.
static func record_theft(planet_id: int, item_id: StringName, amount: float, route_id: int) -> void:
	if not _cur_thefts.has(planet_id):
		_cur_thefts[planet_id] = []
	_cur_thefts[planet_id].append({
		"item_id": item_id, "amount": amount, "route_id": route_id,
	})

static func get_thefts_for(planet_id: int, turn: int = -1) -> Array:
	if turn < 0 or turn == current_turn:
		return _cur_thefts.get(planet_id, [])
	if _history.has(turn):
		return _history[turn].get("thefts", {}).get(planet_id, [])
	return []

## Record a route snapshot visible to a planet.
static func record_route(planet_id: int, data: Dictionary) -> void:
	if not _cur_routes.has(planet_id):
		_cur_routes[planet_id] = []
	_cur_routes[planet_id].append(data)

static func get_routes_for(planet_id: int, turn: int = -1) -> Array:
	if turn < 0 or turn == current_turn:
		return _cur_routes.get(planet_id, [])
	if _history.has(turn):
		return _history[turn].get("routes", {}).get(planet_id, [])
	return []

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

## Export full state for saving.
static func export_save() -> Dictionary:
	var save_turns: Dictionary = {}
	# Helper: serialize inventories {pid -> {item_id -> float}}
	var _serialize_inv := func(invs: Dictionary) -> Dictionary:
		var out: Dictionary = {}
		for pid in invs:
			var items: Dictionary = {}
			for item_id in invs[pid]:
				items[str(item_id)] = invs[pid][item_id]
			out[str(pid)] = items
		return out
	# Helper: serialize planet-keyed array-of-dicts (trades, converters, route_moves)
	# StringName values in dicts get converted to String
	var _serialize_planet_arrays := func(src: Dictionary) -> Dictionary:
		var out: Dictionary = {}
		for pid in src:
			var arr: Array = []
			for entry: Dictionary in src[pid]:
				var e: Dictionary = {}
				for k: String in entry:
					var v = entry[k]
					e[k] = str(v) if v is StringName else v
				arr.append(e)
			out[str(pid)] = arr
		return out
	# Helper: serialize governor {pid -> {extraction_ids, production_ids, ...}}
	var _serialize_gov := func(src: Dictionary) -> Dictionary:
		var out: Dictionary = {}
		for pid in src:
			var gov: Dictionary = src[pid]
			var g: Dictionary = {}
			for k: String in gov:
				var v = gov[k]
				if v is Array:
					var arr: Array = []
					for item in v:
						if item is Dictionary:
							var d: Dictionary = {}
							for dk: String in item:
								var dv = item[dk]
								d[dk] = str(dv) if dv is StringName else dv
							arr.append(d)
						else:
							arr.append(str(item) if item is StringName else item)
					g[k] = arr
				else:
					g[k] = str(v) if v is StringName else v
			out[str(pid)] = g
		return out

	for turn: int in _turn_list:
		if _history.has(turn):
			var h: Dictionary = _history[turn]
			save_turns[str(turn)] = {
				"inventories": _serialize_inv.call(h.get("inventories", {})),
				"trades": _serialize_planet_arrays.call(h.get("trades", {})),
				"converters": _serialize_planet_arrays.call(h.get("converters", {})),
				"governor": _serialize_gov.call(h.get("governor", {})),
				"route_moves": _serialize_planet_arrays.call(h.get("route_moves", {})),
			"thefts": _serialize_planet_arrays.call(h.get("thefts", {})),
			"routes": _serialize_planet_arrays.call(h.get("routes", {})),
			}
	# Include current turn
	if current_turn > 0:
		save_turns[str(current_turn)] = {
			"inventories": _serialize_inv.call(_cur_inventories),
			"trades": _serialize_planet_arrays.call(_cur_trades),
			"converters": _serialize_planet_arrays.call(_cur_converters),
			"governor": _serialize_gov.call(_cur_governor),
			"route_moves": _serialize_planet_arrays.call(_cur_route_moves),
			"thefts": _serialize_planet_arrays.call(_cur_thefts),
			"routes": _serialize_planet_arrays.call(_cur_routes),
		}
	return {"current_turn": current_turn, "turns": save_turns}

## Import saved state.
static func import_save(data: Dictionary) -> void:
	_history.clear()
	_turn_list.clear()
	_cur_snapshots.clear()
	_cur_trades.clear()
	_cur_converters.clear()
	_cur_governor.clear()
	_cur_inventories.clear()
	_cur_route_moves.clear()
	_cur_thefts.clear()
	_cur_routes.clear()
	current_turn = int(data.get("current_turn", 0))

	# Legacy format: top-level "inventories" key
	if data.has("inventories") and not data.has("turns"):
		var inv_history: Dictionary = data["inventories"]
		for turn_str: String in inv_history:
			var turn := int(turn_str)
			var inv_data := _deserialize_inv(inv_history[turn_str])
			if turn == current_turn:
				_cur_inventories = inv_data
			else:
				_history[turn] = {"snapshots": {}, "trades": {}, "converters": {}, "governor": {}, "inventories": inv_data, "route_moves": {}, "thefts": {}, "routes": {}}
				_turn_list.append(turn)
		_turn_list.sort()
		return

	# New format: per-turn "turns" dict
	var turns_data: Dictionary = data.get("turns", {})
	for turn_str: String in turns_data:
		var turn := int(turn_str)
		var td: Dictionary = turns_data[turn_str]
		var inv := _deserialize_inv(td.get("inventories", {}))
		var trades := _deserialize_planet_arrays(td.get("trades", {}))
		var converters := _deserialize_planet_arrays(td.get("converters", {}))
		var gov := _deserialize_gov(td.get("governor", {}))
		var route_moves := _deserialize_planet_arrays(td.get("route_moves", {}))
		var thefts := _deserialize_planet_arrays(td.get("thefts", {}))
		var routes := _deserialize_planet_arrays(td.get("routes", {}))
		if turn == current_turn:
			_cur_inventories = inv
			_cur_trades = trades
			_cur_converters = converters
			_cur_governor = gov
			_cur_route_moves = route_moves
			_cur_thefts = thefts
			_cur_routes = routes
		else:
			_history[turn] = {
				"snapshots": {},
				"trades": trades,
				"converters": converters,
				"governor": gov,
				"inventories": inv,
				"route_moves": route_moves,
				"thefts": thefts,
				"routes": routes,
			}
			_turn_list.append(turn)
	_turn_list.sort()

# ---- Deserialization helpers ----

static func _deserialize_inv(src: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for pid_str: String in src:
		var pid := int(pid_str)
		var items: Dictionary = {}
		for item_id_str: String in src[pid_str]:
			items[StringName(item_id_str)] = float(src[pid_str][item_id_str])
		out[pid] = items
	return out

static func _deserialize_planet_arrays(src: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for pid_str: String in src:
		var pid := int(pid_str)
		var arr: Array = []
		for entry in src[pid_str]:
			var e: Dictionary = {}
			for k: String in entry:
				var v = entry[k]
				if k == "item_id" or k == "wish_id":
					e[k] = StringName(str(v))
				else:
					e[k] = v
			arr.append(e)
		out[pid] = arr
	return out

static func _deserialize_gov(src: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for pid_str: String in src:
		var pid := int(pid_str)
		var gov: Dictionary = src[pid_str]
		var g: Dictionary = {}
		for k: String in gov:
			var v = gov[k]
			if v is Array:
				var arr: Array = []
				for item in v:
					if item is Dictionary:
						var d: Dictionary = {}
						for dk: String in item:
							var dv = item[dk]
							if dk == "item_id":
								d[dk] = StringName(str(dv))
							else:
								d[dk] = dv
						arr.append(d)
					else:
						arr.append(StringName(str(item)))
				g[k] = arr
			else:
				g[k] = v
		out[pid] = g
	return out
