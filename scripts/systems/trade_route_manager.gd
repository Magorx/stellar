class_name TradeRouteManager
extends RefCounted

const ROUTE_MAX_HOPS := 5
const TOTAL_ROUTE_TAX_RATE := 0.2  # 20% of agreed price split among intermediaries
const MIN_TAX_PER_HOP := 0.1  # minimum tax per intermediary per ton
const ROUTE_CANCEL_AFTER_UNPROFITABLE := 5
const ROUTE_MAX_PER_PLANET := 10
const ROUTE_BANDWIDTH := 3.0     # tons per route per turn
const FUEL_PER_HOP := 0.2        # fuel tons consumed per hop per cargo shipment (split 50/50)
const THEFT_BASE_CHANCE := 0.25  # max theft probability (at reputation -100)
const THEFT_MEMORY_TURNS := 20   # how long planets remember thieves

static var last_cargo_moves: Array[Dictionary] = []

## Collect unmatched global orders, create new routes where profitable.
static func match_global_orders(galaxy: Galaxy) -> void:
	var global_buys: Array = []
	var global_sells: Array = []
	for planet: Planet in galaxy.get_all_planets():
		if not planet.turn_plan:
			continue
		for order: TradeOrder in planet.turn_plan.buy_orders:
			if order.is_global:
				global_buys.append(order)
		for order: TradeOrder in planet.turn_plan.sell_orders:
			if order.is_global:
				global_sells.append(order)

	# Sort buys by price desc (highest bidder first)
	global_buys.sort_custom(func(a: TradeOrder, b: TradeOrder) -> bool: return a.price > b.price)

	var matched_sells := {}  # track used sell orders

	for buy: TradeOrder in global_buys:
		# Check if buyer planet already has max routes
		if _count_planet_routes(galaxy, buy.planet_id) >= ROUTE_MAX_PER_PLANET:
			continue
		# Check if there's already a route for this item to this buyer
		if _has_route_for(galaxy, buy.planet_id, buy.item_id, true):
			continue

		for si in global_sells.size():
			if matched_sells.has(si):
				continue
			var sell: TradeOrder = global_sells[si]
			if sell.item_id != buy.item_id:
				continue
			if sell.planet_id == buy.planet_id:
				continue
			if _count_planet_routes(galaxy, sell.planet_id) >= ROUTE_MAX_PER_PLANET:
				continue
			if _has_route_for(galaxy, sell.planet_id, sell.item_id, false):
				continue

			# Find path (light buyers avoid dark intermediaries + known thieves)
			var buyer_planet := galaxy.get_planet(buy.planet_id)
			var seller_planet := galaxy.get_planet(sell.planet_id)
			var buyer_lightness: float = ReputationSystem.lightness(buyer_planet) if buyer_planet else 0.0
			# Gather known thieves from both seller and buyer (with memory decay)
			var thieves_to_avoid: Dictionary = {}
			for p: Planet in [buyer_planet, seller_planet]:
				if p == null:
					continue
				for thief_id: int in p.known_thieves:
					var theft_turn: int = p.known_thieves[thief_id]
					if galaxy.current_turn - theft_turn <= THEFT_MEMORY_TURNS:
						thieves_to_avoid[thief_id] = true
			var path := find_path(galaxy, sell.planet_id, buy.planet_id, buyer_lightness, thieves_to_avoid)
			if path.is_empty() or path.size() - 1 > ROUTE_MAX_HOPS:
				continue

			# Estimate shipping cost (tax per hop for intermediaries + fuel)
			var num_intermediaries := path.size() - 2
			var est_tax: float = sell.price * TOTAL_ROUTE_TAX_RATE if num_intermediaries > 0 else 0.0
			var hops: int = path.size() - 1
			var fuel_value: float = GameData.items[&"fuel"].standard_price if GameData.items.has(&"fuel") else 1.0
			var est_fuel_cost: float = hops * FUEL_PER_HOP * fuel_value

			# Check profitability: buyer willing to pay >= seller ask + shipping + fuel
			if buy.price < sell.price + est_tax + est_fuel_cost:
				continue

			# Create route and negotiate
			var route := TradeRoute.new()
			route.id = galaxy.next_route_id
			galaxy.next_route_id += 1
			route.seller_planet_id = sell.planet_id
			route.buyer_planet_id = buy.planet_id
			route.item_id = sell.item_id
			route.amount_per_turn = minf(minf(buy.amount, sell.amount), ROUTE_BANDWIDTH * galaxy.economy.trade_bandwidth_multiplier)
			route.agreed_price = snapped((buy.price + sell.price) / 2.0, 0.1)
			route.path = path
			route.active = true

			# Negotiate with intermediaries
			if not negotiate_intermediaries(route, galaxy):
				continue

			galaxy.trade_routes.append(route)
			matched_sells[si] = true
			print("Route #%d created: %s %s (%.1ft @ %.1f$) path=%s" % [
				route.id, route.item_id,
				_path_names(route.path, galaxy),
				route.amount_per_turn, route.agreed_price,
				str(route.path)])
			break

## Dijkstra shortest path with reputation-weighted edges.
## buyer_lightness: how much the buyer avoids dark intermediaries (0=don't care, 1=strongly avoid).
## avoid_ids: known thieves to avoid (cost +100).
static func find_path(galaxy: Galaxy, from_id: int, to_id: int, buyer_lightness: float = 0.0, avoid_ids: Dictionary = {}) -> Array[int]:
	if from_id == to_id:
		return [from_id]
	var dist: Dictionary = {from_id: 0.0}   # planet_id -> best cost
	var parent: Dictionary = {from_id: -1}   # planet_id -> parent_id
	# Simple priority queue as sorted array of [cost, planet_id]
	var queue: Array = [[0.0, from_id]]
	while not queue.is_empty():
		var entry: Array = queue.pop_front()
		var current_cost: float = entry[0]
		var current: int = entry[1]
		if current_cost > dist.get(current, INF):
			continue
		if current == to_id:
			# Reconstruct path
			var path: Array[int] = []
			var node: int = to_id
			while node != -1:
				path.push_front(node)
				node = parent[node]
			return path
		var planet := galaxy.get_planet(current)
		if not planet:
			continue
		for adj_id: int in planet.adjacent_ids:
			# Edge cost: base 1.0, plus reputation penalty for intermediaries
			var edge_cost := 1.0
			if adj_id != to_id and adj_id != from_id:
				# Known thieves: massive cost (effectively avoids)
				if avoid_ids.has(adj_id):
					edge_cost += 100.0
				# Dark intermediary penalty scaled by buyer lightness
				if buyer_lightness > 0.0:
					var adj_planet := galaxy.get_planet(adj_id)
					if adj_planet:
						edge_cost += buyer_lightness * ReputationSystem.darkness(adj_planet) * 3.0
			var new_cost: float = current_cost + edge_cost
			if new_cost < dist.get(adj_id, INF):
				dist[adj_id] = new_cost
				parent[adj_id] = current
				# Insert sorted (simple linear insert for small galaxy graphs)
				var inserted := false
				for i in queue.size():
					if new_cost < queue[i][0]:
						queue.insert(i, [new_cost, adj_id])
						inserted = true
						break
				if not inserted:
					queue.append([new_cost, adj_id])
	return []  # no path found

## Ask each intermediary planet's governor for relay decision.
static func negotiate_intermediaries(route: TradeRoute, galaxy: Galaxy) -> bool:
	route.hop_taxes = {}
	var intermediary_ids: Array[int] = []
	for i in range(1, route.path.size() - 1):
		intermediary_ids.append(route.path[i])
	# Check acceptance first
	for mid_id in intermediary_ids:
		var mid_planet := galaxy.get_planet(mid_id)
		if not mid_planet:
			return false
		var result := PlanetGovernor.evaluate_relay_request(mid_planet, route, galaxy)
		if not result["accept"]:
			return false
	# Calculate tax: 20% of agreed price split evenly, min 0.1 each
	var num_intermediaries := intermediary_ids.size()
	if num_intermediaries > 0:
		var total_tax: float = route.agreed_price * TOTAL_ROUTE_TAX_RATE
		var tax_each: float = maxf(snapped(total_tax / num_intermediaries, 0.1), MIN_TAX_PER_HOP)
		for mid_id in intermediary_ids:
			route.hop_taxes[mid_id] = tax_each
	else:
		# No intermediaries — grant favour for direct neighbours if desired
		pass
	return true

## Move cargo 1 hop per turn along each active route.
static func execute_routes(galaxy: Galaxy) -> void:
	last_cargo_moves.clear()
	for route in galaxy.trade_routes:
		if not route.active:
			continue
		route.turns_active += 1
		route.moved_cargo_this_turn = false
		var path: Array = route.path
		var seller := galaxy.get_planet(route.seller_planet_id)
		var buyer := galaxy.get_planet(route.buyer_planet_id)
		if not seller or not buyer:
			route.active = false
			continue

		# Move cargo backwards through path (so we don't double-move)
		# Last hop: deliver to buyer
		for i in range(path.size() - 1, 0, -1):
			var from_id: int = path[i - 1]
			var to_id: int = path[i]
			var cargo: float = route.cargo_in_transit.get(from_id, 0.0)
			if cargo < 0.1:
				continue

			var from_planet := galaxy.get_planet(from_id)
			var to_planet := galaxy.get_planet(to_id)
			if not from_planet or not to_planet:
				continue

			# Check cargo still exists (player may have bought it)
			var available: float = from_planet.inventory.get_amount(route.item_id)
			var reserved: float = from_planet.route_reserved.get(route.item_id, 0.0)
			var actual := minf(cargo, minf(available, reserved))
			actual = snapped(actual, 0.1)
			if actual < 0.1:
				# Cargo was intercepted/bought by player
				route.cargo_in_transit[from_id] = 0.0
				_unreserve(from_planet, route.item_id, cargo)
				continue

			# Deduct tax if intermediary
			var tax: float = route.hop_taxes.get(from_id, 0.0)
			if tax > 0.0 and from_id != route.seller_planet_id:
				var tax_amount: float = snapped(actual * tax, 0.1)
				# Intermediary receives tax in gold from buyer's payment later
				# For simplicity, deduct tax from cargo amount
				actual = snapped(actual - tax_amount, 0.1)
				if actual < 0.1:
					route.cargo_in_transit[from_id] = 0.0
					_unreserve(from_planet, route.item_id, cargo)
					continue

			# Theft check for intermediaries (not seller or buyer)
			if from_id != route.seller_planet_id and from_id != route.buyer_planet_id:
				var stolen: float = _try_theft(from_planet, route, actual, seller, buyer, galaxy)
				if stolen >= 0.1:
					actual = snapped(actual - stolen, 0.1)
					if actual < 0.1:
						route.cargo_in_transit[from_id] = 0.0
						_unreserve(from_planet, route.item_id, cargo)
						continue

			# Move cargo
			from_planet.inventory.remove(route.item_id, actual)
			_unreserve(from_planet, route.item_id, actual)
			route.cargo_in_transit[from_id] = 0.0
			route.moved_cargo_this_turn = true
			last_cargo_moves.append({from_id = from_id, to_id = to_id, item_id = route.item_id, amount = actual})

			if to_id == route.buyer_planet_id:
				# Final delivery — buyer receives goods and pays
				to_planet.inventory.add(route.item_id, actual)
				var cost: float = snapped(actual * route.agreed_price, 0.1)
				var buyer_gold: float = to_planet.inventory.get_amount(&"gold")
				cost = minf(cost, buyer_gold)
				to_planet.inventory.remove(&"gold", cost)
				seller.inventory.add(&"gold", cost)
				# Pay intermediary taxes from the revenue
				for mid_id in route.hop_taxes:
					var mid := galaxy.get_planet(mid_id)
					if mid:
						var t: float = snapped(route.hop_taxes[mid_id] * actual, 0.1)
						t = minf(t, seller.inventory.get_amount(&"gold"))
						seller.inventory.remove(&"gold", t)
						mid.inventory.add(&"gold", t)
				if cost < 0.1:
					route.turns_unprofitable += 1
				# Log delivery for both sender and receiver
				DebugLog.record_route_move(from_id, route.item_id, actual, from_id, to_id, true, cost)
				DebugLog.record_route_move(to_id, route.item_id, actual, from_id, to_id, true, cost)
				print("Route #%d delivered %.1ft %s to %s for %.1f$" % [
					route.id, actual, route.item_id,
					to_planet.planet_name, cost])
			else:
				# Intermediate hop — cargo sits in waypoint inventory
				to_planet.inventory.add(route.item_id, actual)
				_reserve(to_planet, route.item_id, actual)
				route.cargo_in_transit[to_id] = route.cargo_in_transit.get(to_id, 0.0) + actual
				# Log transit hop for both planets
				DebugLog.record_route_move(from_id, route.item_id, actual, from_id, to_id, false, 0.0)
				DebugLog.record_route_move(to_id, route.item_id, actual, from_id, to_id, false, 0.0)

		# Seller loads new cargo for this turn (requires fuel from both seller and buyer)
		var route_hops: int = path.size() - 1
		var fuel_mult: float = galaxy.economy.fuel_cost_multiplier
		var fuel_needed: float = snapped(route_hops * FUEL_PER_HOP * fuel_mult, 0.1)
		var seller_fuel: float = snapped(ceilf(fuel_needed / 2.0 * 10.0) / 10.0, 0.1)
		var buyer_fuel: float = snapped(fuel_needed - seller_fuel, 0.1)
		var seller_has: float = seller.inventory.get_amount(&"fuel")
		var buyer_has: float = buyer.inventory.get_amount(&"fuel")
		var has_seller_fuel: bool = seller_fuel < 0.1 or seller_has >= seller_fuel - 0.001
		var has_buyer_fuel: bool = buyer_fuel < 0.1 or buyer_has >= buyer_fuel - 0.001
		var fuel_used: float = 0.0

		if not has_seller_fuel and not has_buyer_fuel:
			# Neither side has fuel — stall
			_record_route_snapshot(route, fuel_needed, 0.0)
			continue

		# If one side lacks fuel, the other covers it and gets paid in gold
		var fuel_price: float = GameData.items[&"fuel"].standard_price if GameData.items.has(&"fuel") else 1.0
		if not has_seller_fuel and buyer_has >= fuel_needed - 0.001:
			# Buyer covers seller's fuel share; seller pays gold
			var cost: float = snapped(seller_fuel * fuel_price, 0.1)
			if seller.inventory.get_amount(&"gold") >= cost - 0.001:
				buyer.inventory.remove(&"fuel", fuel_needed)
				seller.inventory.remove(&"gold", cost)
				buyer.inventory.add(&"gold", cost)
				fuel_used = fuel_needed
			else:
				_record_route_snapshot(route, fuel_needed, 0.0)
				continue
		elif not has_buyer_fuel and seller_has >= fuel_needed - 0.001:
			# Seller covers buyer's fuel share; buyer pays gold
			var cost: float = snapped(buyer_fuel * fuel_price, 0.1)
			if buyer.inventory.get_amount(&"gold") >= cost - 0.001:
				seller.inventory.remove(&"fuel", fuel_needed)
				buyer.inventory.remove(&"gold", cost)
				seller.inventory.add(&"gold", cost)
				fuel_used = fuel_needed
			else:
				_record_route_snapshot(route, fuel_needed, 0.0)
				continue
		elif has_seller_fuel and has_buyer_fuel:
			# Normal case — both pay their share
			if seller_fuel >= 0.1:
				seller.inventory.remove(&"fuel", seller_fuel)
			if buyer_fuel >= 0.1:
				buyer.inventory.remove(&"fuel", buyer_fuel)
			fuel_used = seller_fuel + buyer_fuel
		else:
			# One side lacks fuel and the other can't cover the full amount
			_record_route_snapshot(route, fuel_needed, 0.0)
			continue

		var load_amount: float = minf(route.amount_per_turn, seller.inventory.get_amount(route.item_id))
		# Don't load reserved goods
		var seller_reserved: float = seller.route_reserved.get(route.item_id, 0.0)
		var seller_available: float = seller.inventory.get_amount(route.item_id) - seller_reserved
		load_amount = minf(load_amount, seller_available)
		load_amount = snapped(load_amount, 0.1)
		if load_amount >= 0.1:
			_reserve(seller, route.item_id, load_amount)
			route.cargo_in_transit[seller.id] = route.cargo_in_transit.get(seller.id, 0.0) + load_amount

		_record_route_snapshot(route, fuel_needed, fuel_used)

static func _record_route_snapshot(route: TradeRoute, fuel_needed: float, fuel_used: float) -> void:
	var cargo_snap: Dictionary = {}
	for pid: int in route.cargo_in_transit:
		if route.cargo_in_transit[pid] >= 0.1:
			cargo_snap[pid] = route.cargo_in_transit[pid]
	var data := {
		"route_id": route.id,
		"item_id": route.item_id,
		"seller_id": route.seller_planet_id,
		"buyer_id": route.buyer_planet_id,
		"path": Array(route.path),
		"amount_per_turn": route.amount_per_turn,
		"agreed_price": route.agreed_price,
		"turns_active": route.turns_active,
		"hop_taxes": route.hop_taxes.duplicate(),
		"cargo_in_transit": cargo_snap,
		"fuel_needed": fuel_needed,
		"fuel_used": fuel_used,
	}
	for pid: int in route.path:
		DebugLog.record_route(pid, data)

## Cancel unprofitable routes.
static func evaluate_routes(galaxy: Galaxy) -> void:
	for route in galaxy.trade_routes:
		if not route.active:
			continue
		# Count recent theft events as unprofitable turns
		for entry: Dictionary in route.theft_log:
			if entry["turn"] == galaxy.current_turn:
				route.turns_unprofitable += 1
		# No cargo moved at all — treat as unprofitable
		if not route.moved_cargo_this_turn:
			route.turns_unprofitable += 1
		if route.turns_unprofitable >= ROUTE_CANCEL_AFTER_UNPROFITABLE:
			_cancel_route(route, galaxy)
			print("Route #%d cancelled (unprofitable %d turns)" % [route.id, route.turns_unprofitable])
			continue
		# Cancel if seller or buyer no longer wants the deal
		var seller := galaxy.get_planet(route.seller_planet_id)
		var buyer := galaxy.get_planet(route.buyer_planet_id)
		if not seller or not buyer:
			_cancel_route(route, galaxy)
			continue
		# Check if seller still has sell orders for this item
		var seller_still_selling := false
		if seller.turn_plan:
			for order: TradeOrder in seller.turn_plan.sell_orders:
				if order.item_id == route.item_id:
					seller_still_selling = true
					break
		# Check if buyer still has buy orders for this item
		var buyer_still_buying := false
		if buyer.turn_plan:
			for order: TradeOrder in buyer.turn_plan.buy_orders:
				if order.item_id == route.item_id:
					buyer_still_buying = true
					break
		if not seller_still_selling or not buyer_still_buying:
			route.turns_unprofitable += 1
		if not seller_still_selling and not buyer_still_buying and route.turns_active >= 3:
			_cancel_route(route, galaxy)
			print("Route #%d cancelled (no longer wanted)" % route.id)

## Get all active routes passing through a planet.
static func get_routes_through(galaxy: Galaxy, planet_id: int) -> Array:
	var result: Array = []
	for route in galaxy.trade_routes:
		if route.active and planet_id in route.path:
			result.append(route)
	return result

# --- Helpers ---

static func _cancel_route(route: TradeRoute, galaxy: Galaxy) -> void:
	route.active = false
	# Release all reserved cargo back to planets
	for pid in route.cargo_in_transit:
		var amount: float = route.cargo_in_transit[pid]
		if amount >= 0.1:
			var planet := galaxy.get_planet(pid)
			if planet:
				_unreserve(planet, route.item_id, amount)
	route.cargo_in_transit.clear()

static func _reserve(planet: Planet, item_id: StringName, amount: float) -> void:
	planet.route_reserved[item_id] = planet.route_reserved.get(item_id, 0.0) + amount

static func _unreserve(planet: Planet, item_id: StringName, amount: float) -> void:
	var current: float = planet.route_reserved.get(item_id, 0.0)
	var new_val: float = maxf(0.0, current - amount)
	if new_val < 0.1:
		planet.route_reserved.erase(item_id)
	else:
		planet.route_reserved[item_id] = new_val

static func _count_planet_routes(galaxy: Galaxy, planet_id: int) -> int:
	var count := 0
	for route in galaxy.trade_routes:
		if route.active and (route.seller_planet_id == planet_id or route.buyer_planet_id == planet_id):
			count += 1
	return count

static func _has_route_for(galaxy: Galaxy, planet_id: int, item_id: StringName, is_buyer: bool) -> bool:
	for route in galaxy.trade_routes:
		if not route.active or route.item_id != item_id:
			continue
		if is_buyer and route.buyer_planet_id == planet_id:
			return true
		if not is_buyer and route.seller_planet_id == planet_id:
			return true
	return false

## Governor-driven theft decision for an intermediary planet. Returns amount stolen (0 if no theft).
static func _try_theft(mid: Planet, route: TradeRoute, cargo: float, seller: Planet, buyer: Planet, galaxy: Galaxy) -> float:
	# --- Step 1: How useful is this item to the planet? ---
	var item_id: StringName = route.item_id
	var item_value: float = PlanetGovernor._get_item_value(item_id)
	var stock: float = mid.inventory.get_amount(item_id)
	# Need score: high when planet has low stock of a valuable item
	# Checks buy orders — if governor already wants this item, theft is tempting
	var has_buy_order := false
	if mid.turn_plan:
		for order: TradeOrder in mid.turn_plan.buy_orders:
			if order.item_id == item_id:
				has_buy_order = true
				break
	# Also check if item feeds a local converter
	var feeds_converter := false
	for conv: ConverterDef in mid.get_producers():
		if conv.inputs.has(item_id):
			feeds_converter = true
			break
	# Desire score: 0.0 (don't want) to 1.0 (desperately want)
	var desire := 0.0
	if has_buy_order:
		desire += 0.5
	if feeds_converter and stock < 5.0:
		desire += 0.3
	if stock < 2.0 and item_value >= 1.0:
		desire += 0.2
	desire = clampf(desire, 0.0, 1.0)
	# No desire = no theft (governor sees no point)
	if desire < 0.1:
		return 0.0

	# --- Step 2: Willingness based on reputation ---
	# Base willingness: dark planets willing, light planets almost never
	var willingness: float = THEFT_BASE_CHANCE * (1.0 - mid.reputation / 100.0) * 0.5
	# Cross-alignment modifier
	var route_is_light := seller.reputation > 0.0 or buyer.reputation > 0.0
	var route_is_dark := seller.reputation < 0.0 or buyer.reputation < 0.0
	if mid.reputation < 0.0 and route_is_light:
		willingness *= 1.5  # dark steals from light more
	elif mid.reputation > 0.0 and route_is_dark:
		willingness *= 1.3  # light steals from dark
	elif (mid.reputation < 0.0 and route_is_dark) or (mid.reputation > 0.0 and route_is_light):
		willingness *= 0.7  # same alignment — less likely

	# --- Step 3: Final theft chance = willingness * desire ---
	var chance: float = clampf(willingness * desire, 0.0, 0.8)
	if randf() >= chance:
		return 0.0

	# --- Step 4: Steal proportional to need ---
	var fraction: float = randf_range(0.2, 0.5)
	var stolen: float = snapped(cargo * fraction, 0.1)
	if stolen < 0.1:
		return 0.0
	# Stolen goods become unreserved inventory (free to use)
	_unreserve(mid, route.item_id, stolen)
	# Record theft (value-scaled reputation penalty)
	var cargo_value: float = stolen * PlanetGovernor._get_item_value(route.item_id)
	ReputationSystem.record_theft(mid.id, cargo_value)
	DebugLog.record_theft(mid.id, route.item_id, stolen, route.id)
	route.theft_log.append({turn = galaxy.current_turn, planet_id = mid.id, amount = stolen})
	# Notify seller and buyer
	seller.known_thieves[mid.id] = galaxy.current_turn
	buyer.known_thieves[mid.id] = galaxy.current_turn
	print("THEFT: %s stole %.1ft %s from route #%d (desire=%.2f)" % [mid.planet_name, stolen, route.item_id, route.id, desire])
	return stolen

static func _path_names(path: Array, galaxy: Galaxy) -> String:
	var names: Array[String] = []
	for pid in path:
		var p := galaxy.get_planet(pid)
		names.append(p.planet_name if p else str(pid))
	return " → ".join(names)
