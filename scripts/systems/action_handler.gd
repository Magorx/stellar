class_name ActionHandler
extends RefCounted

enum ActionResult { OK, NO_PLANET, NOT_ENOUGH_STOCK, NOT_ENOUGH_GOLD, NO_CARGO_SPACE, NOT_ADJACENT, ILLEGAL_ITEM, INVALID_AMOUNT, ALREADY_MAX_TIER, NOT_ENOUGH_RESOURCES, NOT_ENOUGH_FUEL }

const FUEL_PER_JUMP_HOP := 1.0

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

	# Net cargo change: gaining item, losing gold. Check if it fits.
	if item_id != &"gold":
		var net_cargo := amount - total  # item gained minus gold spent
		if net_cargo > player.inventory.get_free_space() + 0.001:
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

	var unit_price := PriceCalculator.get_sell_price(planet, item_id, player.salesman, galaxy.mean_gold)
	var total: float = snapped(unit_price * amount, 0.1)

	# Planet must pay from its gold — limit to what it can afford
	var planet_gold := planet.inventory.get_amount(&"gold")
	if planet_gold < total - 0.001:
		return [ActionResult.NOT_ENOUGH_GOLD, 0.0]

	player.inventory.remove(item_id, amount)
	# Clear cost basis if fully sold
	if player.inventory.get_amount(item_id) < 0.001:
		player.cost_basis.erase(item_id)
	planet.inventory.remove(&"gold", total)
	planet.inventory.add(item_id, amount)
	player.inventory.add(&"gold", total)

	return [ActionResult.OK, total]

## Move player to an adjacent planet. Does NOT advance the turn.
## Returns ActionResult.
static func move(player: Player, galaxy: Galaxy, planet_id: int) -> ActionResult:
	if not galaxy.are_adjacent(player.current_planet_id, planet_id):
		return ActionResult.NOT_ADJACENT
	player.current_planet_id = planet_id
	return ActionResult.OK

## Hyper-jump player to any planet (costs fuel based on shortest path length).
## Returns ActionResult.
static func hyper_jump(player: Player, galaxy: Galaxy, target_planet_id: int) -> ActionResult:
	if player.current_planet_id == target_planet_id:
		return ActionResult.OK
	var path := TradeRouteManager.find_path(galaxy, player.current_planet_id, target_planet_id)
	if path.is_empty():
		return ActionResult.NOT_ADJACENT
	var hops: int = path.size() - 1
	var fuel_cost: float = snapped(hops * FUEL_PER_JUMP_HOP, 0.1)
	if player.inventory.get_amount(&"fuel") < fuel_cost - 0.001:
		return ActionResult.NOT_ENOUGH_FUEL
	player.inventory.remove(&"fuel", fuel_cost)
	player.current_planet_id = target_planet_id
	return ActionResult.OK

## Get the fuel cost for hyper-jumping to a target planet.
## Returns 0.0 if adjacent (use regular move), -1.0 if unreachable.
static func get_hyper_jump_cost(player: Player, galaxy: Galaxy, target_planet_id: int) -> float:
	if galaxy.are_adjacent(player.current_planet_id, target_planet_id):
		return 0.0
	var path := TradeRouteManager.find_path(galaxy, player.current_planet_id, target_planet_id)
	if path.is_empty():
		return -1.0
	return snapped((path.size() - 1) * FUEL_PER_JUMP_HOP, 0.1)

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
	# Cargo space: buying removes gold (freeing space) and adds item.
	# Net cargo change per unit = 1.0 - unit_price (item weight minus gold spent).
	# If unit_price >= 1.0, cargo decreases or stays same — no space limit.
	var space := INF
	if item_id != &"gold":
		var net_per_unit := 1.0 - unit_price
		if net_per_unit > 0.001:
			space = snapped(player.inventory.get_free_space() / net_per_unit, 0.1)
		# else: net_per_unit <= 0 means cargo doesn't increase, space is INF
	return snapped(minf(minf(available, afford), space), 0.1)

## Get the maximum amount of an item the player can sell.
static func max_sellable(player: Player, galaxy: Galaxy, item_id: StringName) -> float:
	var have := player.inventory.get_amount(item_id)
	var planet := galaxy.get_planet(player.current_planet_id)
	if not planet:
		return have
	var unit_price := PriceCalculator.get_sell_price(planet, item_id, player.salesman, galaxy.mean_gold)
	if unit_price <= 0.001:
		return 0.0
	var planet_afford: float = snapped(planet.inventory.get_amount(&"gold") / unit_price, 0.1)
	return snapped(minf(have, planet_afford), 0.1)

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
