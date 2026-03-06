class_name TurnManager
extends RefCounted

signal phase_started(phase: Galaxy.Phase)
signal phase_ended(phase: Galaxy.Phase)
signal turn_completed(turn: int)

## Execute a full turn: Extraction → Production → Trade for all planets.
## Returns the new turn number.
static func execute_turn(galaxy: Galaxy) -> int:
	galaxy.current_turn += 1

	# Extraction phase: run all generators on every planet
	for planet: Planet in galaxy.get_all_planets():
		ConverterRunner.run_extraction(planet)

	# Production phase: run all non-generator converters
	for planet: Planet in galaxy.get_all_planets():
		ConverterRunner.run_production(planet)

	# Trade phase: auto-trade between adjacent planets
	TradeSystem.run_trade(galaxy)

	return galaxy.current_turn
