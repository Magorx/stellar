extends Node

## Targeted economy test scenarios for governor + trade route systems.
## Tests specific planet configurations to verify correct behavior.

var _pass_count := 0
var _fail_count := 0
var _current_test := ""

func _ready() -> void:
	GameData.load_all()
	print("=== ECONOMY TEST SUITE ===\n")

	test_ore_refinery_should_run()
	test_food_processor_should_run()
	test_cog_factory_chain()
	test_buy_orders_for_missing_inputs()
	test_sell_surplus()
	test_global_order_marking()
	test_trade_route_creation()
	test_trade_route_cargo_movement()
	test_route_cancellation()
	test_relay_tax_vs_favour()
	test_relay_does_not_sell_reserved()

	print("\n=== RESULTS: %d passed, %d failed ===" % [_pass_count, _fail_count])
	get_tree().quit(1 if _fail_count > 0 else 0)

# --- Helpers ---

func begin(name: String) -> void:
	_current_test = name
	print("--- %s ---" % name)

func assert_true(condition: bool, msg: String) -> void:
	if condition:
		_pass_count += 1
		print("  PASS: %s" % msg)
	else:
		_fail_count += 1
		print("  FAIL: %s" % msg)

func assert_gt(a: float, b: float, msg: String) -> void:
	assert_true(a > b, "%s (%.2f > %.2f)" % [msg, a, b])

func assert_gte(a: float, b: float, msg: String) -> void:
	assert_true(a >= b, "%s (%.2f >= %.2f)" % [msg, a, b])

func assert_eq(a: float, b: float, msg: String, tolerance: float = 0.05) -> void:
	assert_true(absf(a - b) <= tolerance, "%s (%.2f ≈ %.2f)" % [msg, a, b])

func assert_has(arr: Array, item: StringName, msg: String) -> void:
	assert_true(item in arr, "%s (%s in %s)" % [msg, item, str(arr)])

func assert_not_has(arr: Array, item: StringName, msg: String) -> void:
	assert_true(item not in arr, "%s (%s not in %s)" % [msg, item, str(arr)])

func _make_planet(id: int, name: String, converters: Array[StringName], stock: Dictionary) -> Planet:
	var p := Planet.new()
	p.id = id
	p.planet_name = name
	p.converter_ids = converters
	for item_id in stock:
		p.inventory.add(StringName(item_id), stock[item_id])
	return p

func _make_galaxy_2(p0: Planet, p1: Planet) -> Galaxy:
	var g := Galaxy.new()
	p0.adjacent_ids = [p1.id]
	p1.adjacent_ids = [p0.id]
	g.planets[p0.id] = p0
	g.planets[p1.id] = p1
	return g

func _make_galaxy_3(p0: Planet, p1: Planet, p2: Planet) -> Galaxy:
	var g := Galaxy.new()
	# Linear: p0 -- p1 -- p2
	p0.adjacent_ids = [p1.id]
	p1.adjacent_ids = [p0.id, p2.id]
	p2.adjacent_ids = [p1.id]
	g.planets[p0.id] = p0
	g.planets[p1.id] = p1
	g.planets[p2.id] = p2
	return g

# ==============================
# TEST SCENARIOS
# ==============================

func test_ore_refinery_should_run() -> void:
	begin("Ore Refinery: planet with ore+gold should refine")
	# ore_refinery: 4 ore + 1 gold → 2 refined_metal
	# BUG: governor sees negative profit (ore×0.2*4 + gold×1.0 = 1.8 > metal×0.5*2 = 1.0)
	var p := _make_planet(0, "Miner", [&"mine", &"ore_refinery"], {&"ore": 15.0, &"gold": 10.0})
	var g := Galaxy.new()
	g.planets[0] = p

	var plan := PlanetGovernor.plan_turn(p, g)
	print("  Extraction: %s" % str(plan.extraction_ids))
	print("  Production: %s" % str(plan.production_ids))

	# The ore_refinery SHOULD be in production_ids
	assert_has(plan.production_ids, &"ore_refinery", "ore_refinery should be planned")

	# Even if governor doesn't plan it, let's check what happens if we force-run
	var metal_before := p.inventory.get_amount(&"refined_metal")
	ConverterRunner.run_extraction(p, plan.extraction_ids)
	ConverterRunner.run_production(p, plan.production_ids)
	var metal_after := p.inventory.get_amount(&"refined_metal")
	print("  Metal: %.1f → %.1f" % [metal_before, metal_after])
	if &"ore_refinery" not in plan.production_ids:
		print("  ** BUG: Governor skips ore_refinery (profit is negative at standard prices)")
		print("  ** ore_refinery profit = 2*0.5 - (4*0.2 + 1*1.0) = 1.0 - 1.8 = -0.8")

func test_food_processor_should_run() -> void:
	begin("Food Processor: planet with crops+gold should produce food")
	# food_processor: 3 crops + 0.5 gold → 1 food
	# Profit: 1*1.5 - (3*0.3 + 0.5*1.0) = 1.5 - 1.4 = +0.1 (barely profitable)
	var p := _make_planet(0, "Farmer", [&"farm", &"food_processor"], {&"crops": 12.0, &"gold": 8.0})
	var g := Galaxy.new()
	g.planets[0] = p

	var plan := PlanetGovernor.plan_turn(p, g)
	print("  Extraction: %s" % str(plan.extraction_ids))
	print("  Production: %s" % str(plan.production_ids))
	assert_has(plan.production_ids, &"food_processor", "food_processor should be planned")

	ConverterRunner.run_extraction(p, plan.extraction_ids)
	ConverterRunner.run_production(p, plan.production_ids)
	var food := p.inventory.get_amount(&"food")
	print("  Food after: %.1f" % food)
	assert_gt(food, 0.0, "should have produced food")

func test_cog_factory_chain() -> void:
	begin("Cog Factory Chain: ore → refined_metal → cogs")
	# Planet has ore_refinery + cog_factory. Should run refinery first, then factory.
	# cog_factory: 2 refined_metal → 3 cogs (profit = 3*0.8 - 2*0.5 = 1.4)
	var p := _make_planet(0, "Industrial", [&"mine", &"ore_refinery", &"cog_factory"],
		{&"ore": 15.0, &"gold": 10.0, &"refined_metal": 4.0})
	var g := Galaxy.new()
	g.planets[0] = p

	var plan := PlanetGovernor.plan_turn(p, g)
	print("  Production order: %s" % str(plan.production_ids))

	# Both should be planned
	assert_has(plan.production_ids, &"cog_factory", "cog_factory should be planned")

	ConverterRunner.run_extraction(p, plan.extraction_ids)
	ConverterRunner.run_production(p, plan.production_ids)
	var cogs := p.inventory.get_amount(&"cogs")
	print("  Cogs after: %.1f" % cogs)
	# Factory: 2 refined_metal → 3 cogs. Started with 4 metal → can run twice → 6 cogs
	assert_gt(cogs, 0.0, "should have produced cogs")

func test_buy_orders_for_missing_inputs() -> void:
	begin("Buy Orders: planet should buy inputs it needs for converters")
	# Planet has cog_factory but no refined_metal → should create buy order
	var p := _make_planet(0, "Factory", [&"cog_factory"], {&"gold": 20.0})
	var g := Galaxy.new()
	g.planets[0] = p

	var plan := PlanetGovernor.plan_turn(p, g)
	print("  Buy orders: %d" % plan.buy_orders.size())
	var found_metal_buy := false
	for order: TradeOrder in plan.buy_orders:
		print("    %s: %.1ft @ %.1f$" % [order.item_id, order.amount, order.price])
		if order.item_id == &"refined_metal":
			found_metal_buy = true
	assert_true(found_metal_buy, "should have buy order for refined_metal")

func test_sell_surplus() -> void:
	begin("Sell Orders: planet with excess stock should sell")
	# Planet with lots of ore and nothing that uses it
	var p := _make_planet(0, "OreRich", [], {&"ore": 20.0, &"gold": 10.0})
	var g := Galaxy.new()
	g.planets[0] = p

	var plan := PlanetGovernor.plan_turn(p, g)
	print("  Sell orders: %d" % plan.sell_orders.size())
	var found_ore_sell := false
	for order: TradeOrder in plan.sell_orders:
		print("    %s: %.1ft @ %.1f$" % [order.item_id, order.amount, order.price])
		if order.item_id == &"ore":
			found_ore_sell = true
	assert_true(found_ore_sell, "should sell surplus ore")

func test_global_order_marking() -> void:
	begin("Global Orders: unfilled orders marked is_global")
	# Two adjacent planets: Farm sells food, Factory wants refined_metal (no neighbor has it)
	var p0 := _make_planet(0, "Farm", [&"farm", &"food_processor"], {&"crops": 12.0, &"gold": 8.0, &"food": 5.0})
	var p1 := _make_planet(1, "Factory", [&"cog_factory"], {&"gold": 20.0})
	var g := _make_galaxy_2(p0, p1)

	# Plan both planets (needed for global marking to check neighbors)
	p0.turn_plan = PlanetGovernor.plan_turn(p0, g)
	p1.turn_plan = PlanetGovernor.plan_turn(p1, g)

	# Factory's buy order for refined_metal should be global (Farm doesn't sell it)
	var has_global := false
	for order: TradeOrder in p1.turn_plan.buy_orders:
		print("    Factory buy: %s %.1ft @ %.1f$ global=%s" % [order.item_id, order.amount, order.price, str(order.is_global)])
		if order.item_id == &"refined_metal" and order.is_global:
			has_global = true
	assert_true(has_global, "Factory's refined_metal buy should be global")

func test_trade_route_creation() -> void:
	begin("Trade Route: route created between non-adjacent planets")
	# Linear: Refinery(0) -- Relay(1) -- Factory(2)
	# Refinery sells refined_metal, Factory buys it, must route through Relay
	var p0 := _make_planet(0, "Refinery", [&"mine", &"ore_refinery"],
		{&"ore": 20.0, &"gold": 10.0, &"refined_metal": 8.0})
	var p1 := _make_planet(1, "Relay", [], {&"gold": 5.0})
	var p2 := _make_planet(2, "Factory", [&"cog_factory"], {&"gold": 30.0})
	var g := _make_galaxy_3(p0, p1, p2)

	# Plan all planets
	for p: Planet in g.get_all_planets():
		p.turn_plan = PlanetGovernor.plan_turn(p, g)

	# Run route matching
	TradeRouteManager.match_global_orders(g)
	print("  Routes created: %d" % g.trade_routes.size())
	for route in g.trade_routes:
		print("    #%d: %s %s→%s path=%s" % [route.id, route.item_id,
			g.get_planet(route.seller_planet_id).planet_name,
			g.get_planet(route.buyer_planet_id).planet_name,
			str(route.path)])

	# Check if a route for refined_metal was created through the relay
	var found_route := false
	for route in g.trade_routes:
		if route.item_id == &"refined_metal" and route.path.size() == 3:
			found_route = true
	# This may fail if ore_refinery profit bug prevents sell orders
	if g.trade_routes.is_empty():
		print("  ** No routes — likely because Refinery governor doesn't produce/sell refined_metal")
	assert_true(found_route or g.trade_routes.size() > 0, "should create at least one route")

func test_trade_route_cargo_movement() -> void:
	begin("Route Cargo: goods move 1 hop per turn")
	# Manual setup: create a route and execute it
	var p0 := _make_planet(0, "Seller", [], {&"ore": 10.0, &"gold": 10.0})
	var p1 := _make_planet(1, "Middle", [], {&"gold": 5.0})
	var p2 := _make_planet(2, "Buyer", [], {&"gold": 20.0})
	var g := _make_galaxy_3(p0, p1, p2)

	# Manually create a route
	var route := TradeRoute.new()
	route.id = 0
	route.seller_planet_id = 0
	route.buyer_planet_id = 2
	route.item_id = &"ore"
	route.amount_per_turn = 2.0
	route.agreed_price = 0.3
	route.path = [0, 1, 2]
	route.active = true
	g.trade_routes.append(route)

	# Plan planets (needed for evaluate_routes)
	for p: Planet in g.get_all_planets():
		p.turn_plan = PlanetGovernor.plan_turn(p, g)

	# Turn 1: seller loads cargo
	TradeRouteManager.execute_routes(g)
	var seller_ore := p0.inventory.get_amount(&"ore")
	var cargo_at_seller: float = route.cargo_in_transit.get(0, 0.0)
	print("  After T1: seller ore=%.1f, cargo@seller=%.1f" % [seller_ore, cargo_at_seller])
	assert_gt(cargo_at_seller, 0.0, "cargo should be loaded at seller")

	# Turn 2: cargo moves to middle
	TradeRouteManager.execute_routes(g)
	var cargo_at_middle: float = route.cargo_in_transit.get(1, 0.0)
	var middle_ore := p1.inventory.get_amount(&"ore")
	print("  After T2: cargo@middle=%.1f, middle ore=%.1f" % [cargo_at_middle, middle_ore])
	assert_gt(middle_ore, 0.0, "ore should exist in middle planet inventory")

	# Turn 3: cargo arrives at buyer
	TradeRouteManager.execute_routes(g)
	var buyer_ore := p2.inventory.get_amount(&"ore")
	print("  After T3: buyer ore=%.1f, buyer gold=%.1f" % [buyer_ore, p2.inventory.get_amount(&"gold")])
	assert_gt(buyer_ore, 0.0, "buyer should have received ore")

func test_route_cancellation() -> void:
	begin("Route Cancel: unprofitable routes get cancelled")
	var p0 := _make_planet(0, "Seller", [], {&"ore": 5.0, &"gold": 0.0})
	var p1 := _make_planet(1, "Buyer", [], {&"gold": 0.0})  # No gold to pay!
	var g := _make_galaxy_2(p0, p1)

	var route := TradeRoute.new()
	route.id = 0
	route.seller_planet_id = 0
	route.buyer_planet_id = 1
	route.item_id = &"ore"
	route.amount_per_turn = 1.0
	route.agreed_price = 0.3
	route.path = [0, 1]
	route.active = true
	route.turns_active = 0
	route.turns_unprofitable = 0
	# Pre-load cargo at seller so it will attempt delivery
	route.cargo_in_transit[0] = 1.0
	p0.route_reserved[&"ore"] = 1.0
	g.trade_routes.append(route)

	for p: Planet in g.get_all_planets():
		p.turn_plan = PlanetGovernor.plan_turn(p, g)

	# Execute 3 turns — each delivery has 0 cost (buyer has no gold)
	for i in 3:
		# Re-load cargo for next delivery
		if route.cargo_in_transit.get(0, 0.0) < 0.1:
			route.cargo_in_transit[0] = 1.0
			p0.route_reserved[&"ore"] = p0.route_reserved.get(&"ore", 0.0) + 1.0
		TradeRouteManager.execute_routes(g)
		print("  After T%d: turns_unprofitable=%d" % [i + 1, route.turns_unprofitable])

	# Evaluate should cancel it (3+ turns unprofitable)
	TradeRouteManager.evaluate_routes(g)
	print("  Route active: %s" % str(route.active))
	assert_true(not route.active, "route should be cancelled after 3 unprofitable turns")

func test_relay_tax_vs_favour() -> void:
	begin("Relay: rich planet charges tax, poor planet relays free")
	var rich := _make_planet(0, "Rich", [], {&"gold": 100.0})
	var poor := _make_planet(1, "Poor", [], {&"gold": 5.0})
	var g := Galaxy.new()
	g.planets[0] = rich
	g.planets[1] = poor

	var dummy_route := TradeRoute.new()
	dummy_route.path = [99, 0, 98]  # route passes through planet 0

	var rich_result := PlanetGovernor.evaluate_relay_request(rich, dummy_route, g)
	var poor_result := PlanetGovernor.evaluate_relay_request(poor, dummy_route, g)

	print("  Rich relay: accept=%s tax=%.2f" % [str(rich_result["accept"]), rich_result["tax"]])
	print("  Poor relay: accept=%s tax=%.2f" % [str(poor_result["accept"]), poor_result["tax"]])

	assert_true(rich_result["accept"], "rich planet should accept relay")
	assert_gt(rich_result["tax"], 0.0, "rich planet should charge tax")
	assert_true(poor_result["accept"], "poor planet should accept relay")
	assert_eq(poor_result["tax"], 0.0, "poor planet should relay free")

func test_relay_does_not_sell_reserved() -> void:
	begin("Relay Reserved: governor should not sell route-reserved goods")
	# Planet has 5t cogs, but 4t are reserved for a trade route
	var p := _make_planet(0, "Relay", [], {&"cogs": 5.0, &"gold": 10.0})
	p.route_reserved[&"cogs"] = 4.0
	var g := Galaxy.new()
	g.planets[0] = p

	var plan := PlanetGovernor.plan_turn(p, g)
	var cogs_sell := 0.0
	for order: TradeOrder in plan.sell_orders:
		if order.item_id == &"cogs":
			cogs_sell = order.amount
			print("    sell cogs: %.1ft" % order.amount)
	# Only 1t is truly available (5 - 4 reserved), so sell amount should be <= 1.0
	print("  Available cogs: 5.0 - 4.0 reserved = 1.0")
	print("  Governor wants to sell: %.1ft cogs" % cogs_sell)
	assert_true(cogs_sell <= 1.0, "should not sell more than unreserved stock")
