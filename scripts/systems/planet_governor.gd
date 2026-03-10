class_name PlanetGovernor
extends RefCounted

## Per-planet AI that decides extraction, production, and trade each turn.
## Stateless: recalculates every turn from current planet state.

const OVERSTOCK_THRESHOLD := 20.0
const BUFFER_TURNS := 2.0
const ROUTE_MAX_PER_PLANET := 3
const RICH_GOLD_THRESHOLD := 50.0  # above this, planet charges tax; below, relays free for favour

# Wealth-aware pricing: buy/sell multipliers scale with gold reserves
const GOLD_REFERENCE := 50.0   # "average" gold level for pricing
const BASE_BUY_LOW := 0.7      # broke planet's bid
const BASE_BUY_HIGH := 1.3     # rich planet's bid
const BASE_SELL_LOW := 0.75    # ask when buyers are poor
const BASE_SELL_HIGH := 1.35   # ask when buyers are rich

const REPAIR_THRESHOLD := 50.0  # governor repairs below this durability

## Result of plan_turn(). Consumed by TurnManager to drive extraction/production,
## and by TradeSystem to match orders.
class TurnPlan:
	var extraction_ids: Array[StringName] = []  # converter ids to run
	var production_ids: Array[StringName] = []  # converter ids to run (ordered by profit)
	var repair_ids: Array[StringName] = []      # converter ids to repair
	var buy_orders: Array[TradeOrder] = []
	var sell_orders: Array[TradeOrder] = []

## Main entry point: analyze planet state and produce a plan for this turn.
static func plan_turn(planet: Planet, galaxy: Galaxy) -> TurnPlan:
	var plan := TurnPlan.new()
	_plan_repairs(planet, plan)
	_plan_extraction(planet, plan)
	_plan_production(planet, plan)
	_plan_trade(planet, galaxy, plan)
	_mark_global_orders(planet, galaxy, plan)
	return plan

## Evaluate a relay request for a trade route passing through this planet.
## Returns {accept: bool, tax: float}.
static func evaluate_relay_request(planet: Planet, relay_route, galaxy: Galaxy) -> Dictionary:
	# Count how many routes already pass through this planet
	var route_count := 0
	for route in galaxy.trade_routes:
		if route.active and planet.id in route.path and planet.id != route.seller_planet_id and planet.id != route.buyer_planet_id:
			route_count += 1
	if route_count >= ROUTE_MAX_PER_PLANET:
		return {"accept": false, "tax": 0.0}
	# Check if item is illegal
	var item_def: ItemDef = GameData.items.get(relay_route.item_id)
	var is_illegal_item := item_def != null and item_def.is_illegal
	var desires_it: bool = planet.desires_item(relay_route.item_id)

	# Spectrum relay: lightness determines reluctance for illegal/dark routes
	var planet_lightness: float = ReputationSystem.lightness(planet)

	if is_illegal_item and not desires_it:
		# Very light planets hard-refuse illegal cargo
		if planet_lightness > 0.9:
			return {"accept": false, "tax": 0.0}
		# Otherwise charge scaled tax: 0.05 (dark) to 0.30 (near-light)
		var illegal_tax: float = 0.05 + planet_lightness * 0.25
		return {"accept": true, "tax": illegal_tax}

	# Dark faction route discomfort: lightness * route darkness
	var seller := galaxy.get_planet(relay_route.seller_planet_id)
	var buyer := galaxy.get_planet(relay_route.buyer_planet_id)
	var route_darkness := 0.0
	if seller:
		route_darkness = maxf(route_darkness, ReputationSystem.darkness(seller))
	if buyer:
		route_darkness = maxf(route_darkness, ReputationSystem.darkness(buyer))
	var discomfort: float = planet_lightness * route_darkness
	if discomfort > 0.8 and not desires_it:
		return {"accept": false, "tax": 0.0}

	# Base tax: illegal surcharge for discomfort, or normal tax rules
	var base_tax := 0.0
	var gold: float = planet.inventory.get_amount(&"gold")
	if gold >= RICH_GOLD_THRESHOLD:
		base_tax = 0.05
	if discomfort > 0.3:
		base_tax += (discomfort - 0.3) * 0.1
	return {"accept": true, "tax": base_tax}

# ---- Repairs ----

static func _plan_repairs(planet: Planet, plan: TurnPlan) -> void:
	for conv_id: StringName in planet.converter_ids:
		if not GameData.converters.has(conv_id):
			continue
		var durability: float = planet.converter_durability.get(conv_id, ConverterRunner.DURABILITY_MAX)
		if durability > REPAIR_THRESHOLD:
			continue
		var gold_cost: float = ConverterRunner.get_repair_gold_cost(conv_id)
		if gold_cost <= 0.0 or planet.inventory.get_amount(&"gold") >= gold_cost:
			plan.repair_ids.append(conv_id)

# ---- Extraction ----

static func _plan_extraction(planet: Planet, plan: TurnPlan) -> void:
	var generators := planet.get_generators()
	# Score by total output market value, run highest value first
	var scored: Array[Dictionary] = []
	for gen: ConverterDef in generators:
		if planet.converter_durability.get(gen.id, ConverterRunner.DURABILITY_MAX) <= 0.0:
			continue
		var overstocked := false
		var value := 0.0
		for item_id: StringName in gen.outputs:
			if planet.inventory.get_amount(item_id) >= OVERSTOCK_THRESHOLD:
				overstocked = true
				break
			value += gen.outputs[item_id] * _get_item_value(item_id)
		if not overstocked:
			scored.append({"id": gen.id, "value": value})
	scored.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["value"] > b["value"])
	for entry: Dictionary in scored:
		plan.extraction_ids.append(entry["id"])

# ---- Production ----

static func _plan_production(planet: Planet, plan: TurnPlan) -> void:
	var producers := planet.get_producers()
	var scored: Array[Dictionary] = []

	# Build set of items consumed by local converters (for supply chain awareness)
	var locally_consumed := {}  # item_id -> true
	for conv: ConverterDef in producers:
		for input_id: StringName in conv.inputs:
			locally_consumed[input_id] = true

	for conv: ConverterDef in producers:
		# Skip broken converters
		if planet.converter_durability.get(conv.id, ConverterRunner.DURABILITY_MAX) <= 0.0:
			continue

		if ConverterRunner.CONSUMER_BONUSES.has(conv.id):
			# Consumer converters: always run if inputs available (utility > 0)
			if conv.can_run(planet.inventory.get_all_items()):
				scored.append({"id": conv.id, "profit": 100.0})  # high priority
			continue

		# Check inputs available
		if not conv.can_run(planet.inventory.get_all_items()):
			continue

		# Profit = output value - input cost
		var revenue := 0.0
		for item_id: StringName in conv.outputs:
			revenue += conv.outputs[item_id] * _get_item_value(item_id)
		var cost := 0.0
		for item_id: StringName in conv.inputs:
			cost += conv.inputs[item_id] * _get_item_value(item_id)
		var profit := revenue - cost

		# Supply chain: run even at a loss if output feeds another local converter,
		# or if the planet generates raw inputs for free (e.g. mine → smelter)
		var feeds_local := false
		for out_id: StringName in conv.outputs:
			if locally_consumed.has(out_id):
				feeds_local = true
				break
		var uses_local_gen := false
		for gen: ConverterDef in planet.get_generators():
			for gen_out: StringName in gen.outputs:
				if conv.inputs.has(gen_out):
					uses_local_gen = true
					break
			if uses_local_gen:
				break

		if profit > 0.0 or feeds_local or uses_local_gen:
			# Supply chain converters: run but at lower priority than profitable ones
			var effective_profit := profit if profit > 0.0 else 0.1
			# Check if converter has undesired illegal outputs
			var has_undesired_illegal := false
			for out_id: StringName in conv.outputs:
				if GameData.items.has(out_id) and GameData.items[out_id].is_illegal:
					if not planet.desires_item(out_id):
						has_undesired_illegal = true
						break
			if has_undesired_illegal:
				# Spectrum: light planets penalize, dark planets boost illegal production
				var planet_lightness: float = ReputationSystem.lightness(planet)
				var planet_darkness: float = ReputationSystem.darkness(planet)
				effective_profit *= 1.0 - planet_lightness * 0.8  # 0.2x at max light, 1.0x at neutral
				effective_profit *= 1.0 + planet_darkness * 0.3   # up to 1.3x at max dark
			scored.append({"id": conv.id, "profit": effective_profit})

	scored.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["profit"] > b["profit"])
	for entry: Dictionary in scored:
		plan.production_ids.append(entry["id"])

# ---- Trade ----

static func _plan_trade(planet: Planet, galaxy: Galaxy, plan: TurnPlan) -> void:
	_plan_buy_orders(planet, galaxy, plan)
	_plan_sell_orders(planet, galaxy, plan)

static func _plan_buy_orders(planet: Planet, galaxy: Galaxy, plan: TurnPlan) -> void:
	# 1. Population wish needs (2-turn buffer)
	for wish_entry: Dictionary in planet.civ_wishes:
		var wish_id: StringName = wish_entry["wish_id"]
		var wish_def: WishDef = GameData.wishes.get(wish_id)
		if not wish_def:
			continue
		var per_turn: float = wish_entry["amount_per_pop"] * planet.population
		var target: float = per_turn * BUFFER_TURNS
		var total_have := 0.0
		for tier_item_id: StringName in wish_def.tiers:
			total_have += planet.inventory.get_amount(tier_item_id)
		if total_have >= target:
			continue
		var deficit: float = snapped(target - total_have, 0.1)
		# Buy all tiers (best first) so fallback items can be sourced if top tier unavailable
		for tier_item_id: StringName in wish_def.tiers:
			if deficit < 0.1:
				break
			var market := PriceCalculator.get_market_price(planet, tier_item_id)
			var buy_price: float = snapped(market * _get_buy_multiplier(planet), 0.1)
			plan.buy_orders.append(TradeOrder.create(tier_item_id, deficit, buy_price, planet.id, true))

	# 2. Repair gold needs
	for conv_id: StringName in planet.converter_ids:
		if not GameData.converters.has(conv_id):
			continue
		var durability: float = planet.converter_durability.get(conv_id, ConverterRunner.DURABILITY_MAX)
		if durability > REPAIR_THRESHOLD:
			continue
		var gold_cost: float = ConverterRunner.get_repair_gold_cost(conv_id)
		if gold_cost <= 0.0:
			continue
		var have: float = planet.inventory.get_amount(&"gold")
		if have >= gold_cost:
			continue
		var deficit: float = snapped(gold_cost - have, 0.1)
		var market := PriceCalculator.get_market_price(planet, &"gold")
		var buy_price: float = snapped(market * _get_buy_multiplier(planet), 0.1)
		var merged := false
		for existing: TradeOrder in plan.buy_orders:
			if existing.item_id == &"gold":
				existing.amount = maxf(existing.amount, deficit)
				existing.price = maxf(existing.price, buy_price)
				merged = true
				break
		if not merged:
			plan.buy_orders.append(TradeOrder.create(&"gold", deficit, buy_price, planet.id, true))

	# 3. Converter input needs (2-run buffer)
	for conv: ConverterDef in planet.get_producers():
		for input_id: StringName in conv.inputs:
			var required: float = conv.inputs[input_id] * BUFFER_TURNS
			var have: float = planet.inventory.get_amount(input_id)
			if have >= required:
				continue
			var deficit: float = snapped(required - have, 0.1)
			var market := PriceCalculator.get_market_price(planet, input_id)
			var buy_price: float = snapped(market * _get_buy_multiplier(planet), 0.1)
			# Check if we already have a buy order for this item, merge
			var merged := false
			for existing: TradeOrder in plan.buy_orders:
				if existing.item_id == input_id:
					existing.amount = maxf(existing.amount, deficit)
					existing.price = maxf(existing.price, buy_price)
					merged = true
					break
			if not merged:
				plan.buy_orders.append(TradeOrder.create(input_id, deficit, buy_price, planet.id, true))

	# 4. Fuel needs for active trade routes where this planet is seller or buyer
	var fuel_need := 0.0
	for route in galaxy.trade_routes:
		if not route.active:
			continue
		if route.seller_planet_id == planet.id or route.buyer_planet_id == planet.id:
			var hops: int = route.path.size() - 1
			var total_fuel: float = hops * TradeRouteManager.FUEL_PER_HOP
			# Planet pays its half (seller=ceil, buyer=floor)
			if route.seller_planet_id == planet.id:
				fuel_need += ceilf(total_fuel / 2.0 * 10.0) / 10.0
			else:
				fuel_need += total_fuel / 2.0
	fuel_need = snapped(fuel_need, 0.1)
	if fuel_need > 0.0:
		var fuel_buffer: float = snapped(fuel_need * BUFFER_TURNS, 0.1)
		var fuel_have: float = planet.inventory.get_amount(&"fuel")
		if fuel_have < fuel_buffer:
			var deficit: float = snapped(fuel_buffer - fuel_have, 0.1)
			var market := PriceCalculator.get_market_price(planet, &"fuel")
			var buy_price: float = snapped(market * _get_buy_multiplier(planet), 0.1)
			var merged := false
			for existing: TradeOrder in plan.buy_orders:
				if existing.item_id == &"fuel":
					existing.amount = maxf(existing.amount, deficit)
					existing.price = maxf(existing.price, buy_price)
					merged = true
					break
			if not merged:
				plan.buy_orders.append(TradeOrder.create(&"fuel", deficit, buy_price, planet.id, true))

static func _plan_sell_orders(planet: Planet, galaxy: Galaxy, plan: TurnPlan) -> void:
	# Calculate consumption per turn for each item
	var consumption := _estimate_consumption(planet)

	# Count active routes this planet participates in (as seller or buyer)
	var active_route_count := 0
	for route in galaxy.trade_routes:
		if route.active and (route.seller_planet_id == planet.id or route.buyer_planet_id == planet.id):
			active_route_count += 1

	for item_id: StringName in GameData.items:
		if item_id == &"gold":
			continue
		var stock := planet.inventory.get_amount(item_id)
		var reserved: float = planet.route_reserved.get(item_id, 0.0)
		var available: float = stock - reserved
		var per_turn: float = consumption.get(item_id, 0.0)
		var keep: float = per_turn * BUFFER_TURNS
		# Fuel: reserve enough for current routes + 1 anticipated new route
		if item_id == &"fuel":
			var fuel_keep: float = BUFFER_TURNS * (active_route_count + 1)
			keep = maxf(keep, fuel_keep)
		var surplus: float = snapped(available - keep, 0.1)
		if surplus < 0.1:
			continue
		var market := PriceCalculator.get_market_price_sell(planet, item_id, galaxy.mean_gold)
		var sell_price: float = snapped(market * _get_sell_multiplier(planet, item_id, galaxy), 0.1)
		plan.sell_orders.append(TradeOrder.create(item_id, surplus, sell_price, planet.id, false))

## Estimate how much of each item the planet consumes per turn
## (population wishes + converter inputs).
## Wish consumption is distributed across tiers based on current inventory,
## matching how PopulationSystem actually consumes (best tier first, fallback to lower).
static func _estimate_consumption(planet: Planet) -> Dictionary:
	var consumption := {}  # StringName -> float
	# Wish consumption — distribute across tiers based on available stock
	for wish_entry: Dictionary in planet.civ_wishes:
		var wish_def: WishDef = GameData.wishes.get(wish_entry["wish_id"])
		if not wish_def:
			continue
		var per_turn: float = wish_entry["amount_per_pop"] * planet.population
		var remaining := per_turn  # satisfaction units needed
		for tier_item_id: StringName in wish_def.tiers:
			if remaining < 0.1:
				break
			var available: float = planet.get_available(tier_item_id)
			var mult: float = wish_def.tier_multipliers.get(tier_item_id, 1.0)
			var tons_needed: float = remaining / mult
			var take: float = minf(tons_needed, available)
			if take < 0.1 and remaining > 0.0 and available >= 0.1:
				take = 0.1
			if take >= 0.1:
				consumption[tier_item_id] = consumption.get(tier_item_id, 0.0) + take
				remaining -= take * mult
		# If no tier has enough stock, attribute remaining to top tier (optimistic)
		if remaining >= 0.1 and not wish_def.tiers.is_empty():
			var top_id: StringName = wish_def.tiers[0]
			var top_mult: float = wish_def.tier_multipliers.get(top_id, 1.0)
			consumption[top_id] = consumption.get(top_id, 0.0) + remaining / top_mult
	# Converter input consumption
	for conv: ConverterDef in planet.get_producers():
		for input_id: StringName in conv.inputs:
			consumption[input_id] = consumption.get(input_id, 0.0) + conv.inputs[input_id]
	return consumption

## Mark orders as global if no adjacent planet can fill them.
static func _mark_global_orders(planet: Planet, galaxy: Galaxy, plan: TurnPlan) -> void:
	var adj_planets := galaxy.get_adjacent_planets(planet.id)
	for order: TradeOrder in plan.buy_orders:
		var can_fill := false
		for adj: Planet in adj_planets:
			if adj.turn_plan:
				for sell: TradeOrder in adj.turn_plan.sell_orders:
					if sell.item_id == order.item_id and sell.price <= order.price:
						can_fill = true
						break
			if can_fill:
				break
		order.is_global = not can_fill
	for order: TradeOrder in plan.sell_orders:
		var can_fill := false
		for adj: Planet in adj_planets:
			if adj.turn_plan:
				for buy: TradeOrder in adj.turn_plan.buy_orders:
					if buy.item_id == order.item_id and buy.price >= order.price:
						can_fill = true
						break
			if can_fill:
				break
		order.is_global = not can_fill

## Buy multiplier based on own wealth: rich planets bid aggressively, poor planets lowball.
static func _get_buy_multiplier(planet: Planet) -> float:
	var gold: float = planet.inventory.get_amount(&"gold")
	var ratio: float = clampf(gold / GOLD_REFERENCE, 0.0, 2.0)
	return BASE_BUY_LOW + (BASE_BUY_HIGH - BASE_BUY_LOW) * ratio / 2.0

## Sell multiplier based on best buyer's wealth: charge more if buyers are rich.
static func _get_sell_multiplier(planet: Planet, item_id: StringName, galaxy: Galaxy) -> float:
	var best_buyer_gold := 0.0
	for adj: Planet in galaxy.get_adjacent_planets(planet.id):
		if adj.turn_plan:
			for buy: TradeOrder in adj.turn_plan.buy_orders:
				if buy.item_id == item_id:
					var adj_gold: float = adj.inventory.get_amount(&"gold")
					best_buyer_gold = maxf(best_buyer_gold, adj_gold)
					break
	var ratio: float = clampf(best_buyer_gold / GOLD_REFERENCE, 0.0, 2.0)
	return BASE_SELL_LOW + (BASE_SELL_HIGH - BASE_SELL_LOW) * ratio / 2.0

## Simple item value: standard price from GameData.
static func _get_item_value(item_id: StringName) -> float:
	if GameData.items.has(item_id):
		return GameData.items[item_id].standard_price
	return 1.0
