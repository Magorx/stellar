class_name PriceCalculator
extends RefCounted

# How much supply/demand affects price. Higher = more volatile markets.
const DEMAND_SENSITIVITY := 0.5
# Standard stock level: if a planet has this much of an item, price = standard.
const STANDARD_STOCK := 10.0
# Inflation: planet gold above this level pushes prices up, below pushes down.
const INFLATION_REFERENCE := 15.0
const INFLATION_SENSITIVITY := 0.3  # how strongly gold affects prices

## Calculate the buy price for the player (what the planet charges).
## Uses local planet inflation.
static func get_buy_price(planet: Planet, item_id: StringName, salesman: SalesmanStats) -> float:
	var base := _get_market_price(planet, item_id)
	# Player buys at a markup, reduced by salesman discount
	return snapped(base * 1.1 * salesman.get_buy_multiplier(), 0.1)

## Calculate the sell price for the player (what the planet pays).
## Uses galaxy mean inflation so sell prices reflect global economy, not local gold hoarding.
static func get_sell_price(planet: Planet, item_id: StringName, salesman: SalesmanStats, mean_gold: float = -1.0) -> float:
	var base := _get_market_price(planet, item_id, mean_gold)
	# Player sells at a markdown, improved by salesman bonus
	return snapped(base * 0.9 * salesman.get_sell_multiplier(), 0.1)

## Market price on a planet, factoring supply/demand and laws.
## gold_override: if >= 0, use this instead of the planet's own gold for inflation calc.
static func _get_market_price(planet: Planet, item_id: StringName, gold_override: float = -1.0) -> float:
	# Governor price override
	if planet.manual_pricing_enabled and planet.price_overrides.has(item_id):
		return maxf(snapped(float(planet.price_overrides[item_id]), 0.1), 0.1)

	if not GameData.items.has(item_id):
		return 0.0
	var item_def: ItemDef = GameData.items[item_id]
	var base_price := item_def.standard_price

	# Inflation: more gold = higher prices (money worth less)
	var gold: float = planet.inventory.get_amount(&"gold") if gold_override < 0.0 else gold_override
	var inflation: float = 1.0 + maxf(gold / INFLATION_REFERENCE - 1.0, -0.5) * INFLATION_SENSITIVITY
	base_price *= inflation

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

## Get the market price using local inflation (for buy-side / governor buy orders).
static func get_market_price(planet: Planet, item_id: StringName) -> float:
	return _get_market_price(planet, item_id)

## Get the market price using mean galaxy inflation (for sell-side / governor sell orders).
static func get_market_price_sell(planet: Planet, item_id: StringName, mean_gold: float) -> float:
	return _get_market_price(planet, item_id, mean_gold)
