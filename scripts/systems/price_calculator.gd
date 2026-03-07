class_name PriceCalculator
extends RefCounted

# How much supply/demand affects price. Higher = more volatile markets.
const DEMAND_SENSITIVITY := 0.5
# Standard stock level: if a planet has this much of an item, price = standard.
const STANDARD_STOCK := 10.0

## Calculate the buy price for the player (what the planet charges).
static func get_buy_price(planet: Planet, item_id: StringName, salesman: SalesmanStats) -> float:
	var base := _get_market_price(planet, item_id)
	# Player buys at a markup, reduced by salesman discount
	return snapped(base * 1.1 * salesman.get_buy_multiplier(), 0.1)

## Calculate the sell price for the player (what the planet pays).
static func get_sell_price(planet: Planet, item_id: StringName, salesman: SalesmanStats) -> float:
	var base := _get_market_price(planet, item_id)
	# Player sells at a markdown, improved by salesman bonus
	return snapped(base * 0.9 * salesman.get_sell_multiplier(), 0.1)

## Market price on a planet, factoring supply/demand and laws.
static func _get_market_price(planet: Planet, item_id: StringName) -> float:
	# Governor price override
	if planet.manual_pricing_enabled and planet.price_overrides.has(item_id):
		return maxf(snapped(float(planet.price_overrides[item_id]), 0.1), 0.1)

	if not GameData.items.has(item_id):
		return 0.0
	var item_def: ItemDef = GameData.items[item_id]
	var base_price := item_def.standard_price

	# Supply/demand: less stock = higher price, more stock = lower price
	var stock := planet.inventory.get_amount(item_id)
	var demand_factor := 1.0 + DEMAND_SENSITIVITY * (1.0 - stock / STANDARD_STOCK)
	demand_factor = clampf(demand_factor, 0.3, 3.0)

	# Law modifier
	var law_mod := planet.get_price_law_modifier(item_id)

	# Per-planet price personality (set at galaxy generation)
	var offset: float = planet.price_offsets.get(item_id, 1.0)

	# Per-turn random noise
	var noise: float = planet.price_noise.get(item_id, 1.0)

	return max(snapped(base_price * demand_factor * law_mod * offset * noise, 0.1), 0.1)

## Get the market price without player modifiers (for planet-to-planet trade).
static func get_market_price(planet: Planet, item_id: StringName) -> float:
	return _get_market_price(planet, item_id)
