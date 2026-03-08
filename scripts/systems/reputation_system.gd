class_name ReputationSystem
extends RefCounted

## Planet reputation system: tracks dark activity and adjusts reputation per turn.
## Reputation ranges from -100.0 (dark) to +100.0 (light).
## All behavioral effects use continuous spectrum via darkness()/lightness().

# --- Reputation delta constants ---
const DARK_PRODUCTION_PENALTY := -4.0   # Per dark converter type run this turn
const DARK_TRADE_SELL_PENALTY := -3.0   # Selling illegal items in local trade
const DARK_TRADE_BUY_PENALTY := -2.0    # Buying illegal items in local trade
const LIGHT_PARTNER_BONUS := 0.2        # Trading with a light partner

# --- Recovery & drift ---
const CLEAN_TURN_BASE := 0.3
const CLEAN_TURN_DISTANCE_SCALE := 0.015  # bonus scales with |reputation|
const NATURAL_DRIFT_RATE := 0.2           # drift toward 0 per turn

# --- Theft (value-scaled) ---
const THEFT_REP_PER_GOLD := -0.5
const THEFT_REP_MIN := -1.0   # minimum penalty (small theft)
const THEFT_REP_MAX := -8.0   # cap (massive theft)

# --- Conviction (alignment momentum) ---
const CONVICTION_GAIN := 0.3        # per turn staying on same side
const CONVICTION_MAX := 50.0
const CONVICTION_SHIELD := 0.02     # each point reduces opposing external delta by 2%

# --- Legacy thresholds (kept for backward compat, prefer darkness/lightness) ---
const DARK_THRESHOLD := -30.0
const LIGHT_THRESHOLD := 30.0

## Track dark activity during a turn (populated by other systems, reset each turn)
static var _dark_producers: Dictionary = {}   # planet_id -> int (count of dark converter types run)
static var _dark_trades: Dictionary = {}      # planet_id -> Array[Dictionary] {is_buy: bool, partner_id: int, is_dark_item: bool}
static var _thefts: Dictionary = {}           # planet_id -> float (total cargo gold-value stolen)

static func reset_turn_tracking() -> void:
	_dark_producers.clear()
	_dark_trades.clear()
	_thefts.clear()

# --- Spectrum helpers ---

## 0.0 = max light, 1.0 = max dark. Neutral = 0.0.
static func darkness(planet: Planet) -> float:
	return clampf(-planet.reputation / 100.0, 0.0, 1.0)

## 0.0 = max dark, 1.0 = max light. Neutral = 0.0.
static func lightness(planet: Planet) -> float:
	return clampf(planet.reputation / 100.0, 0.0, 1.0)

## Legacy helpers — prefer darkness()/lightness() for spectrum behavior.
static func is_dark(planet: Planet) -> bool:
	return planet.reputation <= DARK_THRESHOLD

static func is_light(planet: Planet) -> bool:
	return planet.reputation >= LIGHT_THRESHOLD

# --- Recording ---

## Called by ConverterRunner when a converter produces dark output items.
static func record_dark_production(planet_id: int) -> void:
	_dark_producers[planet_id] = _dark_producers.get(planet_id, 0) + 1

## Called by TradeRouteManager when an intermediary steals cargo.
## cargo_value: gold-equivalent value of stolen goods.
static func record_theft(planet_id: int, cargo_value: float) -> void:
	_thefts[planet_id] = _thefts.get(planet_id, 0.0) + cargo_value

## Called by TradeSystem for every trade. is_dark_item=true only when item is illegal.
static func record_dark_trade(planet_id: int, is_buy: bool, partner_id: int, p_is_dark_item: bool = false) -> void:
	if not _dark_trades.has(planet_id):
		_dark_trades[planet_id] = []
	_dark_trades[planet_id].append({"is_buy": is_buy, "partner_id": partner_id, "is_dark_item": p_is_dark_item})

# --- Main per-turn update ---

static func update_reputations(galaxy: Galaxy) -> void:
	for planet: Planet in galaxy.get_all_planets():
		var external_delta := 0.0  # from production, trades, theft (subject to conviction)
		var passive_delta := 0.0   # from clean bonus, drift (not subject to conviction)
		var had_dark_activity := false

		# Theft penalty (value-scaled)
		var theft_value: float = _thefts.get(planet.id, 0.0)
		if theft_value > 0.0:
			external_delta += clampf(theft_value * THEFT_REP_PER_GOLD, THEFT_REP_MAX, THEFT_REP_MIN)
			had_dark_activity = true

		# Dark production penalty
		var dark_prod_count: int = _dark_producers.get(planet.id, 0)
		if dark_prod_count > 0:
			external_delta += DARK_PRODUCTION_PENALTY * dark_prod_count
			had_dark_activity = true

		# Trade-based reputation changes
		var trades: Array = _dark_trades.get(planet.id, [])
		for trade: Dictionary in trades:
			# Only illegal item trades count as dark activity
			if trade.get("is_dark_item", false):
				had_dark_activity = true
				if trade["is_buy"]:
					external_delta += DARK_TRADE_BUY_PENALTY
				else:
					external_delta += DARK_TRADE_SELL_PENALTY

			# Light partner bonus (always applies)
			var partner := galaxy.get_planet(trade["partner_id"])
			if partner and lightness(partner) > 0.3:
				external_delta += LIGHT_PARTNER_BONUS * lightness(partner)

		# Clean turn bonus (scales with distance from 0)
		if not had_dark_activity:
			passive_delta += CLEAN_TURN_BASE + absf(planet.reputation) * CLEAN_TURN_DISTANCE_SCALE

		# Natural drift toward 0
		if planet.reputation > 0.0:
			passive_delta -= minf(NATURAL_DRIFT_RATE, planet.reputation)
		elif planet.reputation < 0.0:
			passive_delta += minf(NATURAL_DRIFT_RATE, -planet.reputation)

		# Conviction shields opposing external changes
		var opposing := (planet.reputation > 0.0 and external_delta < 0.0) or (planet.reputation < 0.0 and external_delta > 0.0)
		if opposing and planet.conviction > 0.0:
			var shield: float = 1.0 - planet.conviction * CONVICTION_SHIELD
			external_delta *= clampf(shield, 0.0, 1.0)

		var total_delta := external_delta + passive_delta
		var new_rep := clampf(planet.reputation + total_delta, -100.0, 100.0)

		# Update conviction: grows when staying on same side, decays when crossing
		if (planet.reputation > 0.0 and new_rep > 0.0) or (planet.reputation < 0.0 and new_rep < 0.0):
			planet.conviction = minf(planet.conviction + CONVICTION_GAIN, CONVICTION_MAX)
		else:
			planet.conviction = maxf(planet.conviction - 1.0, 0.0)

		planet.reputation = new_rep
