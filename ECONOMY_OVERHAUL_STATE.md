# Economy Overhaul — Progress Tracker

## Status: PART 2 COMPLETE

## Part 1: Planet Governors
- [x] Create `scripts/models/trade_order.gd` (TradeOrder data class)
- [x] Create `scripts/systems/planet_governor.gd` (core decision engine)
- [x] Add governor fields to `scripts/models/planet.gd` (turn_plan, manual_pricing_enabled, price_overrides)
- [x] Add Planning phase to `scripts/systems/turn_manager.gd`
- [x] Refactor `scripts/systems/converter_runner.gd` to take governor decisions
- [x] Rewrite `scripts/systems/trade_system.gd` for order-based local trade
- [x] Wire up governor (stateless static — no GalaxyGenerator changes needed)
- [x] Add price override support to `scripts/systems/price_calculator.gd`
- [x] Update `scripts/systems/save_manager.gd` for new planet fields
- [x] Add GOV tab to debug panel (extraction, production, buy/sell orders)
- [x] Run testsim — PASSED
- [ ] Tune constants until economy feels right

## Part 2: Trade Routes
- [x] Create `scripts/models/trade_route.gd` (route data class)
- [x] Create `scripts/systems/trade_route_manager.gd` (matching, pathfinding, execution)
- [x] Add trade_routes to `scripts/models/galaxy.gd`
- [x] Add favour + route_reserved to `scripts/models/planet.gd`
- [x] Extend governor with global orders + relay evaluation
- [x] Add Route Matching + Route Execution + Route Evaluation phases to turn_manager
- [x] Update save_manager for routes, favour, route_reserved
- [x] Add ROUTES tab to debug panel
- [ ] Add route visualization to galaxy map UI (skipped — nice-to-have)
- [x] Run testsim and verify routes form and execute correctly
- [ ] Tune route constants (max hops, bandwidth, tax)

## Notes
- After Part 1, economy should work identically or better than before (governor replaces heuristics)
- Part 2 builds on governor's order system — if governor API feels wrong after Part 1, refactor before starting Part 2
