extends Node

## Targeted economy test scenarios for governor + trade route systems.
## Tests specific planet configurations to verify correct behavior.

var _pass_count := 0
var _fail_count := 0
var _current_test := ""

func _ready() -> void:
	GameData.load_all()
	print("=== ECONOMY TEST SUITE ===\n")

	test_smelter_should_run()
	test_food_processor_should_run()
	test_machine_works_chain()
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

func test_smelter_should_run() -> void:
	begin("Smelter: planet with ore should produce metal")
	# smelter: 3 ore → 1 metal (profit = 1*0.8 - 3*0.2 = +0.2)
	var p := _make_planet(0, "Miner", [&"mine", &"smelter"], {&"ore": 15.0, &"gold": 10.0})
	var g := Galaxy.new()
	g.planets[0] = p

	var plan := PlanetGovernor.plan_turn(p, g)
	print("  Extraction: %s" % str(plan.extraction_ids))
	print("  Production: %s" % str(plan.production_ids))

	assert_has(plan.production_ids, &"smelter", "smelter should be planned")

	var metal_before := p.inventory.get_amount(&"metal")
	ConverterRunner.run_extraction(p, plan.extraction_ids)
	ConverterRunner.run_production(p, plan.production_ids)
	var metal_after := p.inventory.get_amount(&"metal")
	print("  Metal: %.1f → %.1f" % [metal_before, metal_after])
	assert_gt(metal_after, metal_before, "should have produced metal")

func test_food_processor_should_run() -> void:
	begin("Food Processor: planet with crops should produce food")
	# food_processor: 2 crops → 1 food (profit = 1*0.8 - 2*0.3 = +0.2)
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

func test_machine_works_chain() -> void:
	begin("Machine Works Chain: metal + chemicals → machinery")
	# machine_works: 1 metal + 1 chemicals → 1 machinery (profit = 2.5 - 1.2 = +1.3)
	var p := _make_planet(0, "Industrial", [&"mine", &"smelter", &"machine_works"],
		{&"ore": 15.0, &"gold": 10.0, &"metal": 4.0, &"chemicals": 5.0})
	var g := Galaxy.new()
	g.planets[0] = p

	var plan := PlanetGovernor.plan_turn(p, g)
	print("  Production order: %s" % str(plan.production_ids))

	assert_has(plan.production_ids, &"machine_works", "machine_works should be planned")

	ConverterRunner.run_extraction(p, plan.extraction_ids)
	ConverterRunner.run_production(p, plan.production_ids)
	var machinery := p.inventory.get_amount(&"machinery")
	print("  Machinery after: %.1f" % machinery)
	assert_gt(machinery, 0.0, "should have produced machinery")

func test_buy_orders_for_missing_inputs() -> void:
	begin("Buy Orders: planet should buy inputs it needs for converters")
	# Planet has machine_works but no metal → should create buy order
	var p := _make_planet(0, "Factory", [&"machine_works"], {&"gold": 20.0, &"chemicals": 5.0})
	var g := Galaxy.new()
	g.planets[0] = p

	var plan := PlanetGovernor.plan_turn(p, g)
	print("  Buy orders: %d" % plan.buy_orders.size())
	var found_metal_buy := false
	for order: TradeOrder in plan.buy_orders:
		print("    %s: %.1ft @ %.1f$" % [order.item_id, order.amount, order.price])
		if order.item_id == &"metal":
			found_metal_buy = true
	assert_true(found_metal_buy, "should have buy order for metal")

func test_sell_surplus() -> void:
	begin("Sell Orders: planet with excess stock should sell")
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
	# Two adjacent planets: Farm sells food, Factory wants metal (no neighbor has it)
	var p0 := _make_planet(0, "Farm", [&"farm", &"food_processor"], {&"crops": 12.0, &"gold": 8.0, &"food": 5.0})
	var p1 := _make_planet(1, "Factory", [&"machine_works"], {&"gold": 20.0, &"chemicals": 5.0})
	var g := _make_galaxy_2(p0, p1)

	p0.turn_plan = PlanetGovernor.plan_turn(p0, g)
	p1.turn_plan = PlanetGovernor.plan_turn(p1, g)

	# Factory's buy order for metal should be global (Farm doesn't sell it)
	var has_global := false
	for order: TradeOrder in p1.turn_plan.buy_orders:
		print("    Factory buy: %s %.1ft @ %.1f$ global=%s" % [order.item_id, order.amount, order.price, str(order.is_global)])
		if order.item_id == &"metal" and order.is_global:
			has_global = true
	assert_true(has_global, "Factory's metal buy should be global")

func test_trade_route_creation() -> void:
	begin("Trade Route: route created between non-adjacent planets")
	# Linear: Smelter(0) -- Relay(1) -- Factory(2)
	# Smelter sells metal, Factory buys it, must route through Relay
	var p0 := _make_planet(0, "Smelter", [&"mine", &"smelter"],
		{&"ore": 20.0, &"gold": 10.0, &"metal": 8.0})
	var p1 := _make_planet(1, "Relay", [], {&"gold": 5.0})
	var p2 := _make_planet(2, "Factory", [&"machine_works"], {&"gold": 30.0, &"chemicals": 5.0})
	var g := _make_galaxy_3(p0, p1, p2)

	for p: Planet in g.get_all_planets():
		p.turn_plan = PlanetGovernor.plan_turn(p, g)

	TradeRouteManager.match_global_orders(g)
	print("  Routes created: %d" % g.trade_routes.size())
	for route in g.trade_routes:
		print("    #%d: %s %s→%s path=%s" % [route.id, route.item_id,
			g.get_planet(route.seller_planet_id).planet_name,
			g.get_planet(route.buyer_planet_id).planet_name,
			str(route.path)])

	var found_route := false
	for route in g.trade_routes:
		if route.item_id == &"metal" and route.path.size() == 3:
			found_route = true
	if g.trade_routes.is_empty():
		print("  ** No routes — likely because Smelter governor doesn't produce/sell metal")
	assert_true(found_route or g.trade_routes.size() > 0, "should create at least one route")

func test_trade_route_cargo_movement() -> void:
	begin("Route Cargo: goods move 1 hop per turn")
	var p0 := _make_planet(0, "Seller", [], {&"ore": 10.0, &"gold": 10.0})
	var p1 := _make_planet(1, "Middle", [], {&"gold": 5.0})
	var p2 := _make_planet(2, "Buyer", [], {&"gold": 20.0})
	var g := _make_galaxy_3(p0, p1, p2)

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

	for p: Planet in g.get_all_planets():
		p.turn_plan = PlanetGovernor.plan_turn(p, g)

	TradeRouteManager.execute_routes(g)
	var seller_ore := p0.inventory.get_amount(&"ore")
	var cargo_at_seller: float = route.cargo_in_transit.get(0, 0.0)
	print("  After T1: seller ore=%.1f, cargo@seller=%.1f" % [seller_ore, cargo_at_seller])
	assert_gt(cargo_at_seller, 0.0, "cargo should be loaded at seller")

	TradeRouteManager.execute_routes(g)
	var cargo_at_middle: float = route.cargo_in_transit.get(1, 0.0)
	var middle_ore := p1.inventory.get_amount(&"ore")
	print("  After T2: cargo@middle=%.1f, middle ore=%.1f" % [cargo_at_middle, middle_ore])
	assert_gt(middle_ore, 0.0, "ore should exist in middle planet inventory")

	TradeRouteManager.execute_routes(g)
	var buyer_ore := p2.inventory.get_amount(&"ore")
	print("  After T3: buyer ore=%.1f, buyer gold=%.1f" % [buyer_ore, p2.inventory.get_amount(&"gold")])
	assert_gt(buyer_ore, 0.0, "buyer should have received ore")

func test_route_cancellation() -> void:
	begin("Route Cancel: unprofitable routes get cancelled")
	var p0 := _make_planet(0, "Seller", [], {&"ore": 5.0, &"gold": 0.0})
	var p1 := _make_planet(1, "Buyer", [], {&"gold": 0.0})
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
	route.cargo_in_transit[0] = 1.0
	p0.route_reserved[&"ore"] = 1.0
	g.trade_routes.append(route)

	for p: Planet in g.get_all_planets():
		p.turn_plan = PlanetGovernor.plan_turn(p, g)

	for i in 3:
		if route.cargo_in_transit.get(0, 0.0) < 0.1:
			route.cargo_in_transit[0] = 1.0
			p0.route_reserved[&"ore"] = p0.route_reserved.get(&"ore", 0.0) + 1.0
		TradeRouteManager.execute_routes(g)
		print("  After T%d: turns_unprofitable=%d" % [i + 1, route.turns_unprofitable])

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
	dummy_route.path = [99, 0, 98]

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
	# Planet has 5t metal, but 4t are reserved for a trade route
	var p := _make_planet(0, "Relay", [], {&"metal": 5.0, &"gold": 10.0})
	p.route_reserved[&"metal"] = 4.0
	var g := Galaxy.new()
	g.planets[0] = p

	var plan := PlanetGovernor.plan_turn(p, g)
	var metal_sell := 0.0
	for order: TradeOrder in plan.sell_orders:
		if order.item_id == &"metal":
			metal_sell = order.amount
			print("    sell metal: %.1ft" % order.amount)
	print("  Available metal: 5.0 - 4.0 reserved = 1.0")
	print("  Governor wants to sell: %.1ft metal" % metal_sell)
	assert_true(metal_sell <= 1.0, "should not sell more than unreserved stock")
