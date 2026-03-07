class_name ActionHandler
extends RefCounted

enum ActionResult { OK, NO_PLANET, NOT_ENOUGH_STOCK, NOT_ENOUGH_GOLD, NO_CARGO_SPACE, NOT_ADJACENT, ILLEGAL_ITEM, INVALID_AMOUNT, ALREADY_MAX_TIER, NOT_ENOUGH_RESOURCES }

## Buy an item from the player's current planet.
## Returns [ActionResult, total_price].
static func buy(player: Player, galaxy: Galaxy, item_id: StringName, amount: float) -> Array:
	if amount <= 0:
		return [ActionResult.INVALID_AMOUNT, 0.0]

	var planet := galaxy.get_planet(player.current_planet_id)
	if not planet:
		return [ActionResult.NO_PLANET, 0.0]

	if not planet.is_item_legal(item_id):
		return [ActionResult.ILLEGAL_ITEM, 0.0]

	if not planet.inventory.has(item_id, amount):
		return [ActionResult.NOT_ENOUGH_STOCK, 0.0]

	var unit_price := PriceCalculator.get_buy_price(planet, item_id, player.salesman)
	var total: float = snapped(unit_price * amount, 0.1)

	if not player.inventory.has(&"gold", total):
		return [ActionResult.NOT_ENOUGH_GOLD, 0.0]

	# Gold purchases don't take cargo space (gold→gold), but other items do
	if item_id != &"gold" and amount > player.inventory.get_free_space() + 0.001:
		return [ActionResult.NO_CARGO_SPACE, 0.0]

	player.inventory.remove(&"gold", total)
	planet.inventory.add(&"gold", total)
	planet.inventory.remove(item_id, amount)

	# Update cost basis (weighted average)
	var old_amount := player.inventory.get_amount(item_id)
	var old_basis: float = player.cost_basis.get(item_id, 0.0)
	player.inventory.add(item_id, amount)
	var new_total := old_amount + amount
	if new_total > 0.001:
		player.cost_basis[item_id] = snapped((old_basis * old_amount + unit_price * amount) / new_total, 0.1)

	return [ActionResult.OK, total]

## Sell an item to the player's current planet.
## Returns [ActionResult, total_price].
static func sell(player: Player, galaxy: Galaxy, item_id: StringName, amount: float) -> Array:
	if amount <= 0:
		return [ActionResult.INVALID_AMOUNT, 0.0]

	var planet := galaxy.get_planet(player.current_planet_id)
	if not planet:
		return [ActionResult.NO_PLANET, 0.0]

	if not planet.is_item_legal(item_id):
		return [ActionResult.ILLEGAL_ITEM, 0.0]

	if not player.inventory.has(item_id, amount):
		return [ActionResult.NOT_ENOUGH_STOCK, 0.0]

	var unit_price := PriceCalculator.get_sell_price(planet, item_id, player.salesman)
	var total: float = snapped(unit_price * amount, 0.1)

	player.inventory.remove(item_id, amount)
	# Clear cost basis if fully sold
	if player.inventory.get_amount(item_id) < 0.001:
		player.cost_basis.erase(item_id)
	# Planet pays from its gold; if it doesn't have enough, player still gets full price
	var planet_gold := planet.inventory.get_amount(&"gold")
	planet.inventory.remove(&"gold", minf(total, planet_gold))
	player.inventory.add(&"gold", total)

	return [ActionResult.OK, total]

## Move player to an adjacent planet. Does NOT advance the turn.
## Returns ActionResult.
static func move(player: Player, galaxy: Galaxy, planet_id: int) -> ActionResult:
	if not galaxy.are_adjacent(player.current_planet_id, planet_id):
		return ActionResult.NOT_ADJACENT
	player.current_planet_id = planet_id
	return ActionResult.OK

## Get the maximum amount of an item the player can buy on their current planet.
static func max_buyable(player: Player, galaxy: Galaxy, item_id: StringName) -> float:
	var planet := galaxy.get_planet(player.current_planet_id)
	if not planet:
		return 0.0
	var available := planet.inventory.get_amount(item_id)
	var unit_price := PriceCalculator.get_buy_price(planet, item_id, player.salesman)
	if unit_price <= 0:
		return 0.0
	var afford: float = snapped(player.inventory.get_amount(&"gold") / unit_price, 0.1)
	var space := player.inventory.get_free_space() if item_id != &"gold" else INF
	return snapped(minf(minf(available, afford), space), 0.1)

## Get the maximum amount of an item the player can sell.
static func max_sellable(player: Player, item_id: StringName) -> float:
	return player.inventory.get_amount(item_id)

## Upgrade the player's ship to the next tier.
static func upgrade_ship(player: Player) -> ActionResult:
	var next := UpgradeData.get_next_ship_tier(player.ship.tier)
	if next.is_empty():
		return ActionResult.ALREADY_MAX_TIER
	if not _can_afford(player, next):
		return ActionResult.NOT_ENOUGH_RESOURCES
	_pay_cost(player, next)
	player.ship.apply_tier(next)
	player.update_cargo_capacity()
	return ActionResult.OK

## Upgrade the player's salesman to the next tier.
static func upgrade_salesman(player: Player) -> ActionResult:
	var next := UpgradeData.get_next_salesman_tier(player.salesman.tier)
	if next.is_empty():
		return ActionResult.ALREADY_MAX_TIER
	if not _can_afford(player, next):
		return ActionResult.NOT_ENOUGH_RESOURCES
	_pay_cost(player, next)
	player.salesman.apply_tier(next)
	return ActionResult.OK

static func _can_afford(player: Player, tier_data: Dictionary) -> bool:
	var cost_gold: float = tier_data["cost_gold"]
	if player.inventory.get_amount(&"gold") < cost_gold - 0.001:
		return false
	var cost_items: Dictionary = tier_data["cost_items"]
	for item_id: StringName in cost_items:
		if player.inventory.get_amount(item_id) < float(cost_items[item_id]) - 0.001:
			return false
	return true

static func _pay_cost(player: Player, tier_data: Dictionary) -> void:
	var cost_gold: float = tier_data["cost_gold"]
	if cost_gold > 0:
		player.inventory.remove(&"gold", cost_gold)
	var cost_items: Dictionary = tier_data["cost_items"]
	for item_id: StringName in cost_items:
		player.inventory.remove(item_id, float(cost_items[item_id]))
