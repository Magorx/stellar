class_name TurnManager
extends RefCounted

signal phase_started(phase: Galaxy.Phase)
signal phase_ended(phase: Galaxy.Phase)
signal turn_completed(turn: int)

## Execute a full turn: Events → Noise → Extraction → Production → Population → Trade.
## Returns the new turn number.
static func execute_turn(galaxy: Galaxy) -> int:
	galaxy.current_turn += 1
	DebugLog.begin_turn(galaxy.current_turn)

	# Randomize per-turn price noise
	EventSystem.randomize_price_noise(galaxy)

	# Process random events (new events + tick existing ones)
	var event_messages: Array[String] = EventSystem.process_events(galaxy)
	galaxy.last_event_messages = event_messages

	# Extraction phase: run all generators on every planet
	for planet: Planet in galaxy.get_all_planets():
		ConverterRunner.run_extraction(planet)

	# Production phase: run all non-generator converters (includes consumers)
	# Reset converter bonuses before production so consumers can accumulate fresh
	for planet: Planet in galaxy.get_all_planets():
		planet.converter_bonuses = {}
	for planet: Planet in galaxy.get_all_planets():
		ConverterRunner.run_production(planet)

	# Population phase: consume goods, collect taxes, grow/decline, decay perishables
	for planet: Planet in galaxy.get_all_planets():
		PopulationSystem.process_population(planet)

	# Trade phase: auto-trade between adjacent planets
	TradeSystem.run_trade(galaxy)

	return galaxy.current_turn
