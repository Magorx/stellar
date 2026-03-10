class_name TurnManager
extends RefCounted

signal phase_started(phase: Galaxy.Phase)
signal phase_ended(phase: Galaxy.Phase)
signal turn_completed(turn: int)

## Execute a full turn: Events → Noise → Planning → Extraction → Production → Population → Trade.
## Returns the new turn number.
static func execute_turn(galaxy: Galaxy) -> int:
	galaxy.current_turn += 1
	DebugLog.begin_turn(galaxy.current_turn)

	# Update galaxy-wide mean gold for inflation pricing
	galaxy.update_mean_gold()

	# Randomize per-turn price noise
	EventSystem.randomize_price_noise(galaxy)

	# Process random events (new events + tick existing ones)
	var event_messages: Array[String] = EventSystem.process_events(galaxy)
	galaxy.last_event_messages = event_messages

	# Reset reputation tracking for this turn
	ReputationSystem.reset_turn_tracking()

	# Planning phase: each governor produces a TurnPlan
	for planet: Planet in galaxy.get_all_planets():
		planet.turn_plan = PlanetGovernor.plan_turn(planet, galaxy)
		DebugLog.record_governor(planet.id, planet.turn_plan.extraction_ids, planet.turn_plan.production_ids, planet.turn_plan.buy_orders, planet.turn_plan.sell_orders, planet.turn_plan.repair_ids)

	# Route Matching phase: create new trade routes from global orders
	TradeRouteManager.match_global_orders(galaxy)

	# Repair phase: fix degraded converters before production
	for planet: Planet in galaxy.get_all_planets():
		if planet.turn_plan:
			for conv_id: StringName in planet.turn_plan.repair_ids:
				ConverterRunner.repair_converter(planet, conv_id)

	# Extraction phase: run generators approved by governor
	for planet: Planet in galaxy.get_all_planets():
		if planet.turn_plan:
			ConverterRunner.run_extraction(planet, planet.turn_plan.extraction_ids, galaxy)

	# Production phase: run converters approved by governor (profit-ranked)
	for planet: Planet in galaxy.get_all_planets():
		planet.converter_bonuses = {}
	for planet: Planet in galaxy.get_all_planets():
		if planet.turn_plan:
			ConverterRunner.run_production(planet, planet.turn_plan.production_ids)

	# Population phase: consume goods, collect taxes, grow/decline, decay perishables
	for planet: Planet in galaxy.get_all_planets():
		PopulationSystem.process_population(planet, galaxy)

	# Trade phase: order-based matching between adjacent planets
	TradeSystem.run_trade(galaxy)

	# Route Execution phase: move cargo along trade routes
	TradeRouteManager.execute_routes(galaxy)

	# Route Evaluation phase: cancel unprofitable routes
	TradeRouteManager.evaluate_routes(galaxy)

	# Reputation phase: update planet reputations based on this turn's activity
	ReputationSystem.update_reputations(galaxy)

	return galaxy.current_turn
