extends Node

const SIM_TURNS := 10

func _ready() -> void:
	print("=== STELLAR SIMULATION START ===")
	GameData.load_all()

	var galaxy := GalaxyGenerator.generate()
	var player := Player.new()
	player.inventory.add(&"gold", 15.0)
	player.current_planet_id = galaxy.get_all_planets()[0].id

	_print_galaxy(galaxy)
	_print_player(player, galaxy)

	# Run full turns (each turn = Extraction + Production + Trade)
	for i in SIM_TURNS:
		TurnManager.execute_turn(galaxy)
		print("\n--- Turn %d complete ---" % galaxy.current_turn)
		_print_planet_summary(galaxy)

	# Test player actions via ActionHandler
	var current_planet: Planet = galaxy.get_planet(player.current_planet_id)
	print("\n=== ACTION TESTS ===")
	print("Player gold before: %.1f" % player.inventory.get_amount(&"gold"))

	# Test buy
	var max_ore := ActionHandler.max_buyable(player, galaxy, &"ore")
	print("Max ore buyable: %.1f" % max_ore)
	if max_ore >= 2.0:
		var result: Array = ActionHandler.buy(player, galaxy, &"ore", 2.0)
		var status: ActionHandler.ActionResult = result[0]
		print("Buy 2t ore: %s (cost: %.1f$)" % [ActionHandler.ActionResult.keys()[status], result[1]])
	else:
		print("Cannot buy 2t ore (max buyable: %.1f)" % max_ore)

	# Test sell
	var ore_held := player.inventory.get_amount(&"ore")
	print("Player ore held: %.1f" % ore_held)

	# Test move to adjacent planet
	if current_planet.adjacent_ids.size() > 0:
		var next_id: int = current_planet.adjacent_ids[0]
		var next_planet: Planet = galaxy.get_planet(next_id)
		var move_result := ActionHandler.move(player, galaxy, next_id)
		print("\nMove to %s: %s" % [next_planet.planet_name, ActionHandler.ActionResult.keys()[move_result]])

		# Sell ore on new planet
		if ore_held > 0:
			var sell_result: Array = ActionHandler.sell(player, galaxy, &"ore", ore_held)
			var sell_status: ActionHandler.ActionResult = sell_result[0]
			print("Sell %.1ft ore: %s (earned: %.1f$)" % [ore_held, ActionHandler.ActionResult.keys()[sell_status], sell_result[1]])

	# Test invalid actions
	print("\n=== ERROR HANDLING TESTS ===")
	var bad_move := ActionHandler.move(player, galaxy, -999)
	print("Move to invalid planet: %s" % ActionHandler.ActionResult.keys()[bad_move])

	var bad_buy: Array = ActionHandler.buy(player, galaxy, &"ore", -1.0)
	print("Buy negative amount: %s" % ActionHandler.ActionResult.keys()[bad_buy[0]])

	var bad_sell: Array = ActionHandler.sell(player, galaxy, &"machinery", 9999.0)
	print("Sell item we don't have: %s" % ActionHandler.ActionResult.keys()[bad_sell[0]])

	# Test upgrades
	print("\n=== UPGRADE TESTS ===")
	print("Ship tier: %d (%s)" % [player.ship.tier, player.ship.tier_name])
	print("Salesman tier: %d (%s)" % [player.salesman.tier, player.salesman.tier_name])

	# Give player resources for testing upgrades
	player.inventory.capacity = 999.0  # temp boost so adds don't fail
	player.inventory.add(&"gold", 200.0)
	player.inventory.add(&"refined_metal", 20.0)
	player.inventory.add(&"cogs", 10.0)
	player.inventory.add(&"machinery", 20.0)
	player.inventory.add(&"electronics", 20.0)
	player.inventory.add(&"food", 10.0)

	var ship_up := ActionHandler.upgrade_ship(player)
	print("Upgrade ship: %s → %s (cargo: %.0ft)" % [ActionHandler.ActionResult.keys()[ship_up], player.ship.tier_name, player.ship.cargo_capacity])

	var sal_up := ActionHandler.upgrade_salesman(player)
	print("Upgrade salesman: %s → %s (buy -%.0f%%, sell +%.0f%%)" % [ActionHandler.ActionResult.keys()[sal_up], player.salesman.tier_name, player.salesman.buy_discount * 100, player.salesman.sell_bonus * 100])

	# Test max tier
	for i in 5:
		ActionHandler.upgrade_ship(player)
		ActionHandler.upgrade_salesman(player)
	var max_ship := ActionHandler.upgrade_ship(player)
	var max_sal := ActionHandler.upgrade_salesman(player)
	print("Ship at max: %s (tier %d)" % [ActionHandler.ActionResult.keys()[max_ship], player.ship.tier])
	print("Salesman at max: %s (tier %d)" % [ActionHandler.ActionResult.keys()[max_sal], player.salesman.tier])

	_print_player(player, galaxy)
	print("\n=== STELLAR SIMULATION COMPLETE ===")
	get_tree().quit(0)

func _print_galaxy(galaxy: Galaxy) -> void:
	print("\n%s" % galaxy)
	for planet: Planet in galaxy.get_all_planets():
		print("  [%d] %s at (%.0f, %.0f) | adj: %s | converters: %s" % [
			planet.id, planet.planet_name,
			planet.position.x, planet.position.y,
			str(planet.adjacent_ids),
			str(planet.converter_ids)
		])
		print("      stock: %s" % planet.inventory)

func _print_player(player: Player, galaxy: Galaxy) -> void:
	print("\n%s" % player)
	print("  On: %s" % galaxy.get_planet(player.current_planet_id).planet_name)
	print("  Inventory: %s" % player.inventory)

func _print_planet_summary(galaxy: Galaxy) -> void:
	for planet: Planet in galaxy.get_all_planets():
		var gold := planet.inventory.get_amount(&"gold")
		var ore := planet.inventory.get_amount(&"ore")
		var crops := planet.inventory.get_amount(&"crops")
		print("  %s: gold=%.1f ore=%.1f crops=%.1f" % [planet.planet_name, gold, ore, crops])
