class_name DebugLog
extends RefCounted

## Centralized data collector for debug/diagnostics.
## Game systems write here; debug UI reads from here.
## Data is stored per-turn in a history ring buffer (keeps last MAX_HISTORY turns).

const MAX_HISTORY := 20

# History: {turn_number: {snapshots: {planet_id: {...}}, trades: {planet_id: [...]}, converters: {planet_id: [...]}}}
static var _history: Dictionary = {}
static var _turn_list: Array[int] = []  # sorted turn numbers for navigation

static var current_turn: int = 0

# Per-turn accumulators (written to during a turn, archived at next begin_turn or on read)
static var _cur_snapshots: Dictionary = {}
static var _cur_trades: Dictionary = {}
static var _cur_converters: Dictionary = {}

## Call at the start of each turn.
static func begin_turn(turn: int) -> void:
	# Archive previous turn data if any
	if current_turn > 0:
		_archive_turn(current_turn)
	current_turn = turn
	_cur_snapshots.clear()
	_cur_trades.clear()
	_cur_converters.clear()

static func _archive_turn(turn: int) -> void:
	_history[turn] = {
		"snapshots": _cur_snapshots.duplicate(true),
		"trades": _cur_trades.duplicate(true),
		"converters": _cur_converters.duplicate(true),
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
