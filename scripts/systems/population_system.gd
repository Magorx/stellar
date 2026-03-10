class_name PopulationSystem
extends RefCounted

const TAX_PER_POP := 0.15
const GROWTH_MAX := 0.03
const DECLINE_MAX := -0.05
const MIN_POPULATION := 1.0

const DECAY_RATES := {
	&"crops": 0.10,
	&"food": 0.05,
	&"organs": 0.15,
	&"medicine": 0.05,
}

## Process population for a single planet: consume goods, collect taxes, grow/decline, decay perishables.
static func process_population(planet: Planet, galaxy: Galaxy) -> void:
	_apply_converter_bonuses(planet)
	var result := _consume_and_get_satisfaction(planet)
	var sat: float = result[0]
	var fulfillments: Array = result[1]
	planet.satisfaction = sat
	var tax_income := _collect_taxes(planet, sat, galaxy)
	_consume_consumables(planet)
	var old_pop := planet.population
	_apply_growth(planet, sat, galaxy)
	_decay_perishables(planet)
	DebugLog.record_pop_snapshot(planet.id, old_pop, planet.population, sat, tax_income, fulfillments)

## Apply converter bonuses (max_pop, tax_bonus) accumulated during Production phase.
static func _apply_converter_bonuses(planet: Planet) -> void:
	planet.max_population = planet.base_max_population
	planet.max_population += planet.converter_bonuses.get("max_pop", 0.0)

## Consume goods for population wishes (tiered fallback). Returns [satisfaction, fulfillments_array].
static func _consume_and_get_satisfaction(planet: Planet) -> Array:
	if planet.civ_wishes.is_empty():
		return [1.0, []]

	var primary_fulfillment := 0.0
	var cultural_fulfillment := 0.0
	var cultural_count := 0
	var fulfillments: Array = []

	for wish_entry: Dictionary in planet.civ_wishes:
		var wish_id: StringName = wish_entry["wish_id"]
		var per_pop: float = wish_entry["amount_per_pop"]
		var wish_def: WishDef = GameData.wishes.get(wish_id)
		if not wish_def:
			continue

		var required: float = snapped(per_pop * planet.population, 0.1)
		if required < 0.1:
			required = 0.1

		# Consume tiers best-first until required satisfaction is met.
		# tier_multipliers: 1t of item satisfies (multiplier) units of the wish.
		var total_satisfied := 0.0
		var consumed_items: Array = []
		var remaining := required
		for tier_item_id: StringName in wish_def.tiers:
			if remaining < 0.1:
				break
			var available: float = planet.get_available(tier_item_id)
			if available < 0.1:
				continue
			var mult: float = wish_def.tier_multipliers.get(tier_item_id, 1.0)
			var tons_needed: float = remaining / mult
			var take: float = snapped(minf(tons_needed, available), 0.1)
			# Ensure minimum 0.1 spend when any amount is needed and available
			if take < 0.1 and remaining > 0.0 and available >= 0.1:
				take = 0.1
			if take > 0.0:
				planet.inventory.remove(tier_item_id, take)
				var satisfied: float = take * mult
				total_satisfied += satisfied
				remaining -= satisfied
				consumed_items.append({"item_id": tier_item_id, "amount": take})

		var fulfillment: float = minf(total_satisfied / required, 1.3) if required > 0.0 else 1.0
		fulfillments.append({"wish_id": wish_id, "consumed": total_satisfied, "required": required, "consumed_items": consumed_items})

		if wish_def.is_primary:
			primary_fulfillment = fulfillment
		else:
			cultural_fulfillment += fulfillment
			cultural_count += 1

	if cultural_count > 0:
		cultural_fulfillment /= cultural_count

	return [primary_fulfillment * 0.6 + cultural_fulfillment * 0.4, fulfillments]

## Add tax income to planet gold based on population and satisfaction. Returns income.
static func _collect_taxes(planet: Planet, sat: float, galaxy: Galaxy) -> float:
	var tax_bonus: float = planet.converter_bonuses.get("tax_bonus", 0.0)
	var tax_rate: float = TAX_PER_POP + tax_bonus
	var income: float = snapped(planet.population * tax_rate * sat * galaxy.economy.tax_rate_multiplier, 0.1)
	if income > 0.0:
		planet.inventory.add(&"gold", income)
	return income

## Consume consumable items from inventory and apply their effects.
static func _consume_consumables(planet: Planet) -> void:
	# Population Boost: +1 cur and max population
	var pop_boost := planet.inventory.get_amount(&"population_boost")
	if pop_boost >= 1.0:
		var units: float = floorf(pop_boost)
		planet.inventory.remove(&"population_boost", units)
		planet.population += units
		planet.base_max_population += units
		planet.max_population += units

	# Tax Boost: +0.15 tax_bonus per unit
	var tax_boost := planet.inventory.get_amount(&"tax_boost")
	if tax_boost >= 1.0:
		var units: float = floorf(tax_boost)
		planet.inventory.remove(&"tax_boost", units)
		var current_bonus: float = planet.converter_bonuses.get("tax_bonus", 0.0)
		planet.converter_bonuses["tax_bonus"] = current_bonus + units * 0.15

	# Bandwidth Boost: +1.0 route_bandwidth per unit
	var bw_boost := planet.inventory.get_amount(&"bandwidth_boost")
	if bw_boost >= 1.0:
		var units: float = floorf(bw_boost)
		planet.inventory.remove(&"bandwidth_boost", units)
		var current_bw: float = planet.converter_bonuses.get("route_bandwidth", 0.0)
		planet.converter_bonuses["route_bandwidth"] = current_bw + units * 1.0

	# Transcendence: stockpiled for now (end-game goal, effect TBD)

## Grow or decline population based on satisfaction.
static func _apply_growth(planet: Planet, sat: float, galaxy: Galaxy) -> void:
	var growth_rate: float = lerpf(DECLINE_MAX, GROWTH_MAX, sat) * galaxy.economy.population_growth_multiplier
	var delta: float = snapped(planet.population * growth_rate, 0.1)
	# Guarantee minimum +0.1 growth when rate is positive but rounds to zero (e.g. pop 1)
	if delta == 0.0 and growth_rate > 0.0:
		delta = 0.1
	planet.population = clampf(planet.population + delta, MIN_POPULATION, planet.max_population)
	planet.population = snapped(planet.population, 0.1)

## Decay perishable goods.
static func _decay_perishables(planet: Planet) -> void:
	for item_id: StringName in DECAY_RATES:
		var rate: float = DECAY_RATES[item_id]
		var stock := planet.inventory.get_amount(item_id)
		if stock <= 0.0:
			continue
		var loss: float = snapped(stock * rate, 0.1)
		if loss >= 0.1:
			planet.inventory.remove(item_id, loss)
