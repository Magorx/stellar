class_name Galaxy
extends RefCounted

var planets: Dictionary = {}  # id -> Planet
var current_turn: int = 0
var last_event_messages: Array[String] = []  # populated by TurnManager each turn
var trade_routes: Array = []  # Array of TradeRoute
var next_route_id: int = 0
var economy: GalaxyEconomy = GalaxyEconomy.new()
var mean_gold: float = 15.0  # galaxy-wide average gold per planet, updated each turn

enum Phase { EXTRACTION, PRODUCTION, TRADE }

func update_mean_gold() -> void:
	var total := 0.0
	var all := get_all_planets()
	for planet: Planet in all:
		total += planet.inventory.get_amount(&"gold")
	mean_gold = total / maxf(all.size(), 1.0)

func get_planet(id: int) -> Planet:
	return planets.get(id)

func get_all_planets() -> Array:
	return planets.values()

func get_adjacent_planets(planet_id: int) -> Array[Planet]:
	var planet := get_planet(planet_id)
	if not planet:
		return []
	var result: Array[Planet] = []
	for adj_id in planet.adjacent_ids:
		var adj := get_planet(adj_id)
		if adj:
			result.append(adj)
	return result

func are_adjacent(a_id: int, b_id: int) -> bool:
	var planet := get_planet(a_id)
	if not planet:
		return false
	return b_id in planet.adjacent_ids

func _to_string() -> String:
	return "Galaxy: %d planets, turn %d" % [planets.size(), current_turn]
