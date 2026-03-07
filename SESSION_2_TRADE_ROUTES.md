# Session 2: Implement Trade Routes

## Context
You are working on Stellar, a space trading game in Godot 4. Read `ECONOMY_OVERHAUL_PLAN.md` for the full design. Track progress in `ECONOMY_OVERHAUL_STATE.md`.

**Prerequisite:** Part 1 (Planet Governors) must be complete. Governors already produce BuyOrders and SellOrders via `TradeOrder` model. This session extends that system for multi-hop global trade.

## Goal
Allow planets to establish persistent trade routes across multiple hops. Goods move 1 hop per turn, physically passing through intermediate planets (visible to and interceptable by the player). Intermediate planets can charge a relay tax or relay for free to gain "favour."

## What to Build

### 1. TradeRoute model (`scripts/models/trade_route.gd`)
Data class:
- id, seller_planet_id, buyer_planet_id, item_id
- amount_per_turn, agreed_price
- path: Array[int] (ordered planet IDs, seller first, buyer last)
- hop_taxes: Dictionary (planet_id -> tax_per_ton for intermediaries)
- active: bool
- cargo_in_transit: Dictionary (planet_id -> float, goods at each waypoint)
- turns_active: int

### 2. TradeRouteManager (`scripts/systems/trade_route_manager.gd`)
Core system. Key methods:
- `match_global_orders(galaxy)` — collect unmatched global buy/sell orders from governors, match by price (buyer.max_price >= seller.min_price + shipping_cost), create routes
- `find_path(galaxy, from_id, to_id) -> Array[int]` — BFS shortest path
- `negotiate_intermediaries(route, galaxy) -> bool` — ask each middle planet's governor for relay decision (accept + tax amount)
- `execute_routes(galaxy)` — move cargo 1 hop per turn along each route. Seller loads, intermediaries relay (take tax), buyer receives and pays.
- `evaluate_routes(galaxy)` — cancel unprofitable routes (3+ turns unprofitable, or seller/buyer no longer wants the deal)
- `get_routes_through(planet_id) -> Array[TradeRoute]` — query for UI

### 3. Extend Galaxy model
Add: `trade_routes: Array[TradeRoute]`, `next_route_id: int`

### 4. Extend Planet model
Add: `favour: Dictionary` (planet_id -> float). Stub for now — gained by relaying for free, no gameplay effect yet.

### 5. Extend PlanetGovernor
- `get_global_orders(planet, galaxy) -> Array[TradeOrder]` — orders that couldn't be filled locally (no adjacent supplier/buyer). Add `is_global: bool` flag to TradeOrder.
- `evaluate_relay_request(planet, route) -> Dictionary` — returns {accept: bool, tax: float}. Simple logic: accept if has bandwidth, set tax based on gold reserves (rich planets charge more, poor planets relay free for favour).
- Track route profitability to adjust future order prices.

### 6. New phases in TurnManager
Turn order: Events → Planning → **Route Matching** → Extraction → Production → Population → Local Trade → **Route Execution** → Route Evaluation
- Route Matching: `TradeRouteManager.match_global_orders(galaxy)`
- Route Execution: `TradeRouteManager.execute_routes(galaxy)`
- Route Evaluation: `TradeRouteManager.evaluate_routes(galaxy)` (end of turn cleanup)

### 7. Cargo in Transit (Earmarked Inventory approach)
- Cargo goes into intermediate planet's normal inventory (player can see and buy it)
- `planet.route_reserved: Dictionary` (item_id -> float) tracks how much is earmarked
- If player buys earmarked goods, that turn's shipment is short — route stays active but delivery reduced
- Governor can top up from own stock or accept partial delivery

### 8. SaveManager update
Save/load: trade_routes array, favour dictionaries, route_reserved.

### 9. Debug Panel — ROUTES tab
Show: active routes (seller → buyer, item, amount, path), cargo positions at each hop, taxes, turns active, profitability.

### 10. Galaxy Map UI — Route Visualization
- Draw thin colored lines along route paths on the galaxy map
- Small moving dot/icon representing cargo in transit
- Tooltip: "Item × Amount, Seller → Buyer"
- Player can see what's passing through any planet

## Key Constants
```
ROUTE_MAX_HOPS = 5
ROUTE_DEFAULT_TAX_PER_HOP = 0.05  # gold per ton
ROUTE_CANCEL_AFTER_UNPROFITABLE = 3
ROUTE_MAX_PER_PLANET = 3
ROUTE_BANDWIDTH = 2.0  # tons per route per turn
```

## Key Files to Read First
- `ECONOMY_OVERHAUL_PLAN.md` — full design
- `scripts/systems/planet_governor.gd` — governor from Part 1 (you'll extend it)
- `scripts/models/trade_order.gd` — order model from Part 1
- `scripts/systems/trade_system.gd` — local trade from Part 1
- `scripts/systems/turn_manager.gd` — current phase flow
- `scripts/models/galaxy.gd` — galaxy model
- `scripts/models/planet.gd` — planet model

## Constraints
- Run `bash testsim.sh --no-color` after implementation
- Cargo must physically exist at intermediate planets (not teleport) — this is the core player-facing mechanic
- Routes must be persistent (not recalculated every turn) — only created/destroyed during route matching/evaluation
- Keep favour as a simple float counter, no gameplay effect yet
- Route visualization on galaxy map is nice-to-have, skip if time-constrained

## Definition of Done
- Planets establish multi-hop trade routes for items no neighbor can supply
- Goods move 1 hop per turn, visible in intermediate planet inventories
- Intermediate planets charge tax or relay for free (gaining favour)
- Player can intercept route cargo by buying at waypoint planets
- Routes cancel when no longer profitable
- Debug panel shows route details
- testsim passes
- Galaxy map shows route lines (nice-to-have)
