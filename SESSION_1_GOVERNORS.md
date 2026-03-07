# Session 1: Implement Planet Governors

## Context
You are working on Stellar, a space trading game in Godot 4. Read `ECONOMY_OVERHAUL_PLAN.md` for the full design. Track progress in `ECONOMY_OVERHAUL_STATE.md`.

## Goal
Replace the current hardcoded economic heuristics with a goal-driven PlanetGovernor system. Each planet gets a governor that decides what to extract, produce, and trade — optimizing for gold (primary) and population (secondary).

## What to Build

### 1. TradeOrder model (`scripts/models/trade_order.gd`)
Simple data class with: item_id, amount, price, planet_id, is_buy (bool). Used for local trade matching now, global route matching later in Part 2.

### 2. PlanetGovernor (`scripts/systems/planet_governor.gd`)
Core class. One instance per planet. Key methods:
- `plan_turn(planet, galaxy) -> TurnPlan` — called during Planning phase
- Extraction decisions: run generators unless output overstocked (threshold ~20). Score by output market value.
- Production decisions: run converters ranked by profit (output_value - input_cost). Consumer converters scored by bonus utility. Skip if inputs unavailable or unprofitable.
- Trade decisions: create BuyOrders for items needed (population wishes 2-turn buffer, converter inputs 2-run buffer). Create SellOrders for surplus items (stock > 2-turn consumption). Buy premium 1.15x, sell discount 0.85x of market price.
- Optional price overrides: when `planet.manual_pricing_enabled`, governor sets buy/sell prices. Default OFF.

### 3. Modify Planet model
Add: `governor: PlanetGovernor`, `manual_pricing_enabled: bool = false`, `price_overrides: Dictionary = {}`

### 4. New Planning phase in TurnManager
Turn order becomes: Events → Planning → Extraction → Production → Population → Trade.
Planning: iterate all planets, call `governor.plan_turn()`.
Extraction/Production: use the governor's plan instead of running everything.

### 5. Refactor ConverterRunner
Change `run_extraction` and `run_production` to accept a list of converter_ids from the governor plan. Remove the stock cap throttling (governor handles it). Keep `_run_once` and `_run_consumer` as helpers.

### 6. Rewrite TradeSystem
Replace 3-priority buying with order matching: collect all buy/sell orders from governors, match between adjacent planets (best price first), execute trades. Keep TRADE_BANDWIDTH limit.

### 7. Wire up in GalaxyGenerator
Create PlanetGovernor for each planet.

### 8. PriceCalculator update
If `planet.manual_pricing_enabled` and `planet.price_overrides` has the item, use override prices. Otherwise existing formula.

### 9. SaveManager update
Save/load: manual_pricing_enabled, price_overrides. Governor itself is stateless (recalculates each turn).

### 10. Debug visibility
Extend debug panel to show governor decisions: which converters were approved, buy/sell orders posted, which matched.

## Key Files to Read First
- `scripts/systems/converter_runner.gd` — current extraction/production logic
- `scripts/systems/trade_system.gd` — current trade logic
- `scripts/systems/turn_manager.gd` — turn phase flow
- `scripts/models/planet.gd` — planet model
- `scripts/systems/price_calculator.gd` — pricing formula
- `scripts/systems/population_system.gd` — population consumption (informs governor needs)
- `data/game_data.gd` — all items, converters, wishes

## Constraints
- Run `bash testsim.sh --no-color` after implementation to verify no regressions
- Keep governor logic simple: profit = revenue - cost. No complex utility functions.
- The governor's buy/sell order API must be clean enough to extend for global route matching in Part 2.
- Manual pricing toggle must be easy to flip (single bool on Planet).

## Definition of Done
- All planets have governors making extraction, production, and trade decisions
- Economy functions at least as well as before (planets trade, grow, don't starve)
- Governor decisions visible in debug panel
- testsim passes
- TradeOrder data model is ready for Part 2 to use for global matching
