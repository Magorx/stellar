class_name SaveManager
extends RefCounted

const SAVE_PATH := "user://stellar_save.json"

static func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)

static func save_game(galaxy: Galaxy, player: Player) -> void:
	var data := {
		"version": 2,
		"turn": galaxy.current_turn,
		"planets": _serialize_planets(galaxy),
		"player": _serialize_player(player),
	}
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(data, "\t"))

static func load_game() -> Dictionary:
	if not has_save():
		return {}
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if not file:
		return {}
	var json := JSON.new()
	if json.parse(file.get_as_text()) != OK:
		return {}
	var data: Dictionary = json.data
	if not data.has("version"):
		return {}

	GameData.load_all()
	var galaxy := _deserialize_galaxy(data)
	var player := _deserialize_player(data["player"])
	return {"galaxy": galaxy, "player": player}

static func delete_save() -> void:
	if has_save():
		DirAccess.remove_absolute(SAVE_PATH)

# --- Serialization ---

static func _serialize_planets(galaxy: Galaxy) -> Array:
	var result: Array = []
	for planet: Planet in galaxy.get_all_planets():
		var wishes_data: Array = []
		for w: Dictionary in planet.civ_wishes:
			wishes_data.append({"wish_id": str(w["wish_id"]), "amount_per_pop": w["amount_per_pop"]})
		result.append({
			"id": planet.id,
			"name": planet.planet_name,
			"pos_x": planet.position.x,
			"pos_y": planet.position.y,
			"inventory": _serialize_inventory(planet.inventory),
			"converter_ids": Array(planet.converter_ids),
			"adjacent_ids": Array(planet.adjacent_ids),
			"laws": planet.laws.duplicate(true),
			"price_offsets": planet.price_offsets.duplicate(),
			"active_events": planet.active_events.duplicate(true),
			"population": planet.population,
			"base_max_population": planet.base_max_population,
			"civ_wishes": wishes_data,
		})
	return result

static func _serialize_player(player: Player) -> Dictionary:
	return {
		"current_planet_id": player.current_planet_id,
		"inventory": _serialize_inventory(player.inventory),
		"ship": {
			"cargo_capacity": player.ship.cargo_capacity,
			"speed": player.ship.speed,
			"tier_name": player.ship.tier_name,
			"tier": player.ship.tier,
		},
		"salesman": {
			"buy_discount": player.salesman.buy_discount,
			"sell_bonus": player.salesman.sell_bonus,
			"tier_name": player.salesman.tier_name,
			"tier": player.salesman.tier,
		},
		"cost_basis": player.cost_basis.duplicate(),
	}

static func _serialize_inventory(inv: Inventory) -> Dictionary:
	return inv.get_all_items()

# --- Deserialization ---

static func _deserialize_galaxy(data: Dictionary) -> Galaxy:
	var galaxy := Galaxy.new()
	galaxy.current_turn = int(data["turn"])
	for pd: Dictionary in data["planets"]:
		var planet := Planet.new()
		planet.id = int(pd["id"])
		planet.planet_name = pd["name"]
		planet.position = Vector2(pd["pos_x"], pd["pos_y"])
		for item_id: String in pd["inventory"]:
			planet.inventory.add(StringName(item_id), float(pd["inventory"][item_id]))
		for cid in pd["converter_ids"]:
			planet.converter_ids.append(StringName(cid))
		for aid in pd["adjacent_ids"]:
			planet.adjacent_ids.append(int(aid))
		planet.laws = pd.get("laws", {})
		# Restore price offsets (generate defaults for old saves)
		var offsets: Dictionary = pd.get("price_offsets", {})
		for item_id_str: String in offsets:
			planet.price_offsets[StringName(item_id_str)] = float(offsets[item_id_str])
		if planet.price_offsets.is_empty():
			for item_id: StringName in GameData.items:
				planet.price_offsets[item_id] = randf_range(0.85, 1.15)
		# Restore active events
		var events: Array = pd.get("active_events", [])
		for evt: Dictionary in events:
			var restored := {}
			restored["type"] = StringName(evt.get("type", ""))
			restored["item_id"] = StringName(evt.get("item_id", ""))
			restored["turns_remaining"] = int(evt.get("turns_remaining", 0))
			restored["magnitude"] = float(evt.get("magnitude", 0.0))
			planet.active_events.append(restored)
		# Restore population & wishes
		planet.population = float(pd.get("population", 10.0))
		planet.base_max_population = float(pd.get("base_max_population", 20.0))
		planet.max_population = planet.base_max_population
		var wishes_arr: Array = pd.get("civ_wishes", [])
		for w: Dictionary in wishes_arr:
			planet.civ_wishes.append({"wish_id": StringName(w["wish_id"]), "amount_per_pop": float(w["amount_per_pop"])})
		galaxy.planets[planet.id] = planet
	return galaxy

static func _deserialize_player(data: Dictionary) -> Player:
	var player := Player.new()
	player.current_planet_id = int(data["current_planet_id"])
	# Clear default inventory and load saved
	player.inventory.clear()
	for item_id: String in data["inventory"]:
		player.inventory.add(StringName(item_id), float(data["inventory"][item_id]))
	var ship_data: Dictionary = data["ship"]
	player.ship.cargo_capacity = float(ship_data["cargo_capacity"])
	player.ship.speed = float(ship_data["speed"])
	player.ship.tier_name = ship_data["tier_name"]
	player.ship.tier = int(ship_data.get("tier", 0))
	var sal_data: Dictionary = data["salesman"]
	player.salesman.buy_discount = float(sal_data["buy_discount"])
	player.salesman.sell_bonus = float(sal_data["sell_bonus"])
	player.salesman.tier_name = sal_data["tier_name"]
	player.salesman.tier = int(sal_data.get("tier", 0))
	player.update_cargo_capacity()
	# Restore cost basis
	var basis: Dictionary = data.get("cost_basis", {})
	for item_id_str: String in basis:
		player.cost_basis[StringName(item_id_str)] = float(basis[item_id_str])
	return player
