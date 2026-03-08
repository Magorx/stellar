class_name PopulationSystem
extends RefCounted

const TAX_PER_POP := 0.3
const GROWTH_MAX := 0.03
const DECLINE_MAX := -0.05
const MIN_POPULATION := 1.0

const DECAY_RATES := {
	&"crops": 0.10,
	&"food": 0.05,
	&"organs": 0.15,
	&"trained_clones": 0.05,
}

# Trained clones constants
const CLONE_POP_PER_UNIT := 0.8       # Effective population per trained_clone
const CLONE_GOLD_UPKEEP := 0.5        # Gold per trained_clone per turn
const CLONE_METAL_UPKEEP := 0.2       # Refined metal per trained_clone per turn
const CLONE_UNMAINTAINED_DECAY := 0.15 # Decay rate when maintenance unpaid
const CLONE_TAX_MULTIPLIER := 0.05    # +5% tax multiplier per trained_clone (multiplicative bonus on all tax)

## Process population for a single planet: consume goods, collect taxes, grow/decline, decay perishables.
static func process_population(planet: Planet) -> void:
	_apply_converter_bonuses(planet)
	var result := _consume_and_get_satisfaction(planet)
	var sat: float = result[0]
	var fulfillments: Array = result[1]
	planet.satisfaction = sat
	var tax_income := _collect_taxes(planet, sat)
	tax_income += _process_trained_clones(planet)
	var old_pop := planet.population
	_apply_growth(planet, sat)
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

		# Consume tiers best-first until required is met
		var total_consumed := 0.0
		var consumed_items: Array = []
		var remaining := required
		for tier_item_id: StringName in wish_def.tiers:
			if remaining < 0.1:
				break
			var available := planet.inventory.get_amount(tier_item_id)
			var reserved: float = planet.route_reserved.get(tier_item_id, 0.0)
			available = maxf(0.0, available - reserved)
			if available < 0.1:
				continue
			var take: float = snapped(minf(remaining, available), 0.1)
			if take > 0.0:
				planet.inventory.remove(tier_item_id, take)
				total_consumed += take
				remaining -= take
				consumed_items.append({"item_id": tier_item_id, "amount": take})

		var fulfillment: float = total_consumed / required if required > 0.0 else 1.0
		fulfillments.append({"wish_id": wish_id, "consumed": total_consumed, "required": required, "consumed_items": consumed_items})

		if wish_def.is_primary:
			primary_fulfillment = fulfillment
		else:
			cultural_fulfillment += fulfillment
			cultural_count += 1

	if cultural_count > 0:
		cultural_fulfillment /= cultural_count

	return [primary_fulfillment * 0.6 + cultural_fulfillment * 0.4, fulfillments]

## Add tax income to planet gold based on population and satisfaction. Returns income.
static func _collect_taxes(planet: Planet, sat: float) -> float:
	var tax_bonus: float = planet.converter_bonuses.get("tax_bonus", 0.0)
	var tax_rate: float = TAX_PER_POP + tax_bonus
	var base_income: float = planet.population * tax_rate * sat
	# Trained clones multiply total tax income
	var clone_stock := planet.inventory.get_amount(&"trained_clones")
	var clone_mult: float = 1.0 + clone_stock * CLONE_TAX_MULTIPLIER
	var income: float = snapped(base_income * clone_mult, 0.1)
	if income > 0.0:
		planet.inventory.add(&"gold", income)
	return income

## Grow or decline population based on satisfaction.
static func _apply_growth(planet: Planet, sat: float) -> void:
	var growth_rate: float = lerpf(DECLINE_MAX, GROWTH_MAX, sat)
	var delta: float = snapped(planet.population * growth_rate, 0.1)
	planet.population = clampf(planet.population + delta, MIN_POPULATION, planet.max_population)
	planet.population = snapped(planet.population, 0.1)

## Process trained clones: collect taxes from clone workforce, deduct maintenance. Returns clone tax income.
static func _process_trained_clones(planet: Planet) -> float:
	var clone_stock := planet.inventory.get_amount(&"trained_clones")
	if clone_stock < 0.1:
		return 0.0

	var gold_needed: float = snapped(clone_stock * CLONE_GOLD_UPKEEP, 0.1)
	var metal_needed: float = snapped(clone_stock * CLONE_METAL_UPKEEP, 0.1)
	var gold_have := planet.inventory.get_amount(&"gold")
	var metal_have := planet.inventory.get_amount(&"refined_metal")

	if gold_have >= gold_needed and metal_have >= metal_needed:
		# Full maintenance — pay costs, collect taxes
		planet.inventory.remove(&"gold", gold_needed)
		planet.inventory.remove(&"refined_metal", metal_needed)
		var clone_pop: float = clone_stock * CLONE_POP_PER_UNIT
		var income: float = snapped(clone_pop * TAX_PER_POP * planet.satisfaction, 0.1)
		if income > 0.0:
			planet.inventory.add(&"gold", income)
		return income
	else:
		# Can't pay maintenance — accelerated decay (handled in _decay_perishables override)
		planet.converter_bonuses["_clone_unmaintained"] = 1.0
		return 0.0

## Decay perishable goods.
static func _decay_perishables(planet: Planet) -> void:
	for item_id: StringName in DECAY_RATES:
		var rate: float = DECAY_RATES[item_id]
		# Unmaintained trained clones decay faster
		if item_id == &"trained_clones" and planet.converter_bonuses.get("_clone_unmaintained", 0.0) > 0.0:
			rate = CLONE_UNMAINTAINED_DECAY
			planet.converter_bonuses.erase("_clone_unmaintained")
		var stock := planet.inventory.get_amount(item_id)
		if stock <= 0.0:
			continue
		var loss: float = snapped(stock * rate, 0.1)
		if loss >= 0.1:
			planet.inventory.remove(item_id, loss)
