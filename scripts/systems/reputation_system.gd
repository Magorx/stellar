class_name ReputationSystem
extends RefCounted

## Planet reputation system: tracks dark activity and adjusts reputation per turn.
## Reputation ranges from -100.0 (dark) to +100.0 (light).

const DARK_THRESHOLD := -30.0    # Below this = "dark" planet
const LIGHT_THRESHOLD := 30.0    # Above this = "light" planet

const DARK_PRODUCTION_PENALTY := -4.0   # Per dark converter type run this turn
const DARK_TRADE_SELL_PENALTY := -3.0   # Selling dark items in local trade
const DARK_TRADE_BUY_PENALTY := -2.0    # Buying dark items in local trade
const DARK_PARTNER_PENALTY := -1.5      # Any trade with a dark partner (regardless of item)
const LIGHT_PARTNER_BONUS := 0.2        # Trading with a light partner
const CLEAN_TURN_BONUS := 0.5           # No dark activity this turn
const NATURAL_DRIFT_RATE := 0.3         # Drift toward 0 per turn
const DARK_RECOVERY_DAMPING := 0.4      # Dark planets gain positive rep at 40% rate
const THEFT_PENALTY := -5.0             # Per theft event (stealing cargo from trade routes)

## Track dark activity during a turn (populated by other systems, reset each turn)
static var _dark_producers: Dictionary = {}   # planet_id -> int (count of dark converter types run)
static var _dark_trades: Dictionary = {}      # planet_id -> Array[Dictionary] {is_buy: bool, partner_id: int}
static var _thefts: Dictionary = {}           # planet_id -> int (count of theft events this turn)

static func reset_turn_tracking() -> void:
	_dark_producers.clear()
	_dark_trades.clear()
	_thefts.clear()

## Called by ConverterRunner when a converter produces dark output items.
static func record_dark_production(planet_id: int) -> void:
	_dark_producers[planet_id] = _dark_producers.get(planet_id, 0) + 1

## Called by TradeSystem when a trade involves dark items or dark partners.
## is_dark_item: true if the traded item itself is dark (organs, clones).
## Called by TradeRouteManager when an intermediary steals cargo.
static func record_theft(planet_id: int) -> void:
	_thefts[planet_id] = _thefts.get(planet_id, 0) + 1

static func record_dark_trade(planet_id: int, is_buy: bool, partner_id: int, p_is_dark_item: bool = true) -> void:
	if not _dark_trades.has(planet_id):
		_dark_trades[planet_id] = []
	_dark_trades[planet_id].append({"is_buy": is_buy, "partner_id": partner_id, "is_dark_item": p_is_dark_item})

## Main per-turn update: apply reputation changes to all planets.
static func update_reputations(galaxy: Galaxy) -> void:
	for planet: Planet in galaxy.get_all_planets():
		var delta := 0.0
		var had_dark_activity := false

		# Theft penalty
		var theft_count: int = _thefts.get(planet.id, 0)
		if theft_count > 0:
			delta += THEFT_PENALTY * theft_count
			had_dark_activity = true

		# Dark production penalty
		var dark_prod_count: int = _dark_producers.get(planet.id, 0)
		if dark_prod_count > 0:
			delta += DARK_PRODUCTION_PENALTY * dark_prod_count
			had_dark_activity = true

		# Trade-based reputation changes
		var trades: Array = _dark_trades.get(planet.id, [])
		for trade: Dictionary in trades:
			had_dark_activity = true
			# Dark item penalty (buying/selling organs, clones)
			if trade.get("is_dark_item", true):
				if trade["is_buy"]:
					delta += DARK_TRADE_BUY_PENALTY
				else:
					delta += DARK_TRADE_SELL_PENALTY

			# Partner reputation effect (always applies — trading with dark partners taints you)
			var partner := galaxy.get_planet(trade["partner_id"])
			if partner:
				if partner.reputation <= DARK_THRESHOLD:
					delta += DARK_PARTNER_PENALTY
				elif partner.reputation >= LIGHT_THRESHOLD:
					delta += LIGHT_PARTNER_BONUS

		# Clean turn bonus
		if not had_dark_activity:
			delta += CLEAN_TURN_BONUS

		# Natural drift toward 0
		if planet.reputation > 0.0:
			delta -= minf(NATURAL_DRIFT_RATE, planet.reputation)
		elif planet.reputation < 0.0:
			delta += minf(NATURAL_DRIFT_RATE, -planet.reputation)

		# Dark planets recover reputation much slower
		if planet.reputation <= DARK_THRESHOLD and delta > 0.0:
			delta *= DARK_RECOVERY_DAMPING

		planet.reputation = clampf(planet.reputation + delta, -100.0, 100.0)

## Helper: check if a planet is considered dark.
static func is_dark(planet: Planet) -> bool:
	return planet.reputation <= DARK_THRESHOLD

## Helper: check if a planet is considered light.
static func is_light(planet: Planet) -> bool:
	return planet.reputation >= LIGHT_THRESHOLD
