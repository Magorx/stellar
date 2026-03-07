class_name TradeSystem
extends RefCounted

# Max tons transferred per item per route per turn
const TRADE_BANDWIDTH := 3.0

## Run gold-based auto-trade for the entire galaxy.
## Planets buy resources they need using gold from their inventory.
## Priority 1: population needs. Priority 2: converter inputs. Priority 3: general shortages.
static func run_trade(galaxy: Galaxy) -> void:
	var planets: Array = galaxy.get_all_planets()
	# Shuffle to avoid ordering bias
	planets.shuffle()

	# Priority 1: buy population needs (food + cultural items)
	for planet: Planet in planets:
		_buy_population_needs(planet, galaxy)

	planets.shuffle()

	# Priority 2: buy converter inputs
	for planet: Planet in planets:
		_buy_converter_inputs(planet, galaxy)

	# Reshuffle for fairness in round 3
	planets.shuffle()

	# Priority 3: buy general shortages (high local price = low stock = want it)
	for planet: Planet in planets:
		_buy_general_shortages(planet, galaxy)

## Buy items needed to sustain this planet's population wishes (tiered).
static func _buy_population_needs(planet: Planet, galaxy: Galaxy) -> void:
	for wish_entry: Dictionary in planet.civ_wishes:
		var wish_id: StringName = wish_entry["wish_id"]
		var wish_def: WishDef = GameData.wishes.get(wish_id)
		if not wish_def:
			continue
		var required: float = snapped(wish_entry["amount_per_pop"] * planet.population, 0.1)
		var target: float = required * 2.0

		# Sum stock across all tiers
		var total_have := 0.0
		for tier_item_id: StringName in wish_def.tiers:
			total_have += planet.inventory.get_amount(tier_item_id)

		if total_have >= target:
			continue

		# Buy best tier first, fallback to lower
		var deficit: float = snapped(target - total_have, 0.1)
		for tier_item_id: StringName in wish_def.tiers:
			if deficit < 0.1:
				break
			_try_buy_from_neighbors(planet, tier_item_id, deficit, galaxy)
			# Recalculate how much we still need after buying this tier
			var bought := planet.inventory.get_amount(tier_item_id)
			deficit = snapped(deficit - bought, 0.1)

## Buy items needed by this planet's producer converters.
static func _buy_converter_inputs(planet: Planet, galaxy: Galaxy) -> void:
	var needed := _get_converter_needs(planet)
	for item_id: StringName in needed:
		var want_amount: float = needed[item_id]
		if want_amount <= 0.1:
			continue
		_try_buy_from_neighbors(planet, item_id, want_amount, galaxy)

## Buy items the planet is generally short on (high local market price).
static func _buy_general_shortages(planet: Planet, galaxy: Galaxy) -> void:
	# Check all known items for high local prices (= shortage)
	for item_id: StringName in GameData.items:
		if item_id == &"gold":
			continue
		var item_def: ItemDef = GameData.items[item_id]
		var local_price := PriceCalculator.get_market_price(planet, item_id)
		# Only buy if local price is above standard (meaning stock is low)
		if local_price <= item_def.standard_price:
			continue
		# Want up to TRADE_BANDWIDTH worth
		var want: float = snapped(TRADE_BANDWIDTH * (local_price / item_def.standard_price - 1.0), 0.1)
		want = minf(want, TRADE_BANDWIDTH)
		if want < 0.1:
			continue
		_try_buy_from_neighbors(planet, item_id, want, galaxy)

## Calculate how much of each input a planet's converters need.
## Returns {item_id: amount_needed} for items that are low.
static func _get_converter_needs(planet: Planet) -> Dictionary:
	var needs := {}  # StringName -> float
	for converter: ConverterDef in planet.get_producers():
		for input_id: StringName in converter.inputs:
			var required: float = converter.inputs[input_id]
			var have: float = planet.inventory.get_amount(input_id)
			# Want enough to run the converter at least twice
			var target: float = required * 2.0
			if have < target:
				var deficit: float = snapped(target - have, 0.1)
				if needs.has(input_id):
					needs[input_id] = maxf(needs[input_id], deficit)
				else:
					needs[input_id] = deficit
	return needs

## Try to buy an item from adjacent planets that have surplus.
static func _try_buy_from_neighbors(buyer: Planet, item_id: StringName, want_amount: float, galaxy: Galaxy) -> void:
	var remaining: float = minf(want_amount, TRADE_BANDWIDTH)

	for adj_id: int in buyer.adjacent_ids:
		if remaining < 0.1:
			break
		var seller: Planet = galaxy.get_planet(adj_id)
		if not seller:
			continue

		# Seller willing to sell? Only if their local price is at or below standard (surplus)
		var item_def: ItemDef = GameData.items[item_id]
		var seller_price := PriceCalculator.get_market_price(seller, item_id)
		if seller_price > item_def.standard_price:
			continue  # seller also short on this item

		# How much surplus can seller spare?
		# The cheaper the item locally, the more they'll sell
		var seller_stock := seller.inventory.get_amount(item_id)
		var price_ratio: float = seller_price / maxf(item_def.standard_price, 0.1)
		# At ratio 0.3 (min price), sell up to 70% of stock. At ratio 1.0, sell nothing extra.
		var sell_fraction: float = clampf(1.0 - price_ratio, 0.0, 0.7)
		var available: float = snapped(seller_stock * sell_fraction, 0.1)
		available = minf(available, TRADE_BANDWIDTH)
		if available < 0.1:
			continue

		var amount: float = snapped(minf(remaining, available), 0.1)

		# Buyer must pay gold at seller's market price
		var total_cost: float = snapped(amount * seller_price, 0.1)
		var buyer_gold := buyer.inventory.get_amount(&"gold")
		if buyer_gold < total_cost:
			# Buy what we can afford
			if buyer_gold < 0.1:
				continue
			amount = snapped(buyer_gold / seller_price, 0.1)
			if amount < 0.1:
				continue
			total_cost = snapped(amount * seller_price, 0.1)

		# Execute trade: gold flows buyer -> seller, item flows seller -> buyer
		buyer.inventory.remove(&"gold", total_cost)
		seller.inventory.add(&"gold", total_cost)
		seller.inventory.remove(item_id, amount)
		buyer.inventory.add(item_id, amount)

		DebugLog.record_trade(buyer.id, seller.id, item_id, amount, total_cost)
		remaining -= amount
