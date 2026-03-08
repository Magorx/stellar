class_name SaveManager
extends RefCounted

const SAVE_PATH := "user://stellar_save.json"

static func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)

static func save_game(galaxy: Galaxy, player: Player, event_log: Array = []) -> void:
	var data := {
		"version": 5,
		"turn": galaxy.current_turn,
		"planets": _serialize_planets(galaxy),
		"player": _serialize_player(player),
		"trade_routes": _serialize_trade_routes(galaxy),
		"next_route_id": galaxy.next_route_id,
		"debug_log": _serialize_debug_log(),
		"event_log": event_log,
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
	if data.has("debug_log"):
		_deserialize_debug_log(data["debug_log"])
	var result := {"galaxy": galaxy, "player": player}
	if data.has("event_log"):
		result["event_log"] = data["event_log"]
	return result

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
			"manual_pricing_enabled": planet.manual_pricing_enabled,
			"price_overrides": planet.price_overrides.duplicate(),
			"population": planet.population,
			"base_max_population": planet.base_max_population,
			"civ_wishes": wishes_data,
			"favour": planet.favour.duplicate(),
			"route_reserved": planet.route_reserved.duplicate(),
			"reputation": planet.reputation,
			"conviction": planet.conviction,
			"known_thieves": planet.known_thieves.duplicate(),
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

static func _serialize_debug_log() -> Dictionary:
	return DebugLog.export_save()

static func _deserialize_debug_log(data: Dictionary) -> void:
	DebugLog.import_save(data)

static func _serialize_trade_routes(galaxy: Galaxy) -> Array:
	var result: Array = []
	for route in galaxy.trade_routes:
		var cargo := {}
		for pid in route.cargo_in_transit:
			cargo[str(pid)] = route.cargo_in_transit[pid]
		var taxes := {}
		for pid in route.hop_taxes:
			taxes[str(pid)] = route.hop_taxes[pid]
		result.append({
			"id": route.id,
			"seller_planet_id": route.seller_planet_id,
			"buyer_planet_id": route.buyer_planet_id,
			"item_id": str(route.item_id),
			"amount_per_turn": route.amount_per_turn,
			"agreed_price": route.agreed_price,
			"path": Array(route.path),
			"hop_taxes": taxes,
			"active": route.active,
			"cargo_in_transit": cargo,
			"turns_active": route.turns_active,
			"turns_unprofitable": route.turns_unprofitable,
			"theft_log": route.theft_log.duplicate(true),
		})
	return result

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
		# Restore governor pricing
		planet.manual_pricing_enabled = pd.get("manual_pricing_enabled", false)
		var overrides: Dictionary = pd.get("price_overrides", {})
		for item_id_str2: String in overrides:
			planet.price_overrides[StringName(item_id_str2)] = float(overrides[item_id_str2])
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
		# Restore favour & route_reserved
		var favour_data: Dictionary = pd.get("favour", {})
		for pid_str: String in favour_data:
			planet.favour[int(pid_str)] = float(favour_data[pid_str])
		var rr_data: Dictionary = pd.get("route_reserved", {})
		for item_str: String in rr_data:
			planet.route_reserved[StringName(item_str)] = float(rr_data[item_str])
		# Restore reputation & known thieves
		planet.reputation = float(pd.get("reputation", 0.0))
		planet.conviction = float(pd.get("conviction", 0.0))
		var kt_data: Dictionary = pd.get("known_thieves", {})
		for pid_str: String in kt_data:
			planet.known_thieves[int(pid_str)] = int(kt_data[pid_str])
		galaxy.planets[planet.id] = planet
	# Restore trade routes
	galaxy.next_route_id = int(data.get("next_route_id", 0))
	var routes_data: Array = data.get("trade_routes", [])
	for rd: Dictionary in routes_data:
		var route := TradeRoute.new()
		route.id = int(rd["id"])
		route.seller_planet_id = int(rd["seller_planet_id"])
		route.buyer_planet_id = int(rd["buyer_planet_id"])
		route.item_id = StringName(rd["item_id"])
		route.amount_per_turn = float(rd["amount_per_turn"])
		route.agreed_price = float(rd["agreed_price"])
		for pid in rd["path"]:
			route.path.append(int(pid))
		for pid_str: String in rd.get("hop_taxes", {}):
			route.hop_taxes[int(pid_str)] = float(rd["hop_taxes"][pid_str])
		route.active = rd.get("active", true)
		for pid_str2: String in rd.get("cargo_in_transit", {}):
			route.cargo_in_transit[int(pid_str2)] = float(rd["cargo_in_transit"][pid_str2])
		route.turns_active = int(rd.get("turns_active", 0))
		route.turns_unprofitable = int(rd.get("turns_unprofitable", 0))
		for tl_entry in rd.get("theft_log", []):
			route.theft_log.append({
				"turn": int(tl_entry["turn"]),
				"planet_id": int(tl_entry["planet_id"]),
				"amount": float(tl_entry["amount"]),
			})
		galaxy.trade_routes.append(route)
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
