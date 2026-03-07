# Economy Overhaul: Governors + Trade Routes

## Overview

Replace the current hardcoded economic heuristics with a goal-driven **Planet Governor** system and persistent **Trade Routes** that move goods across multiple hops.

**Core philosophy:** Each planet is an autonomous economic agent whose primary goal is maximizing gold, secondary goal is maximizing population. The governor makes all economic decisions. Trade routes emerge from governors negotiating with each other globally, with goods physically moving 1 hop/turn — visible and interceptable by the player.

---

## PART 1: Planet Governors

### Goal
Create a `PlanetGovernor` class that centralizes all per-planet economic decision-making, replacing the scattered heuristics in `ConverterRunner` and `TradeSystem`. The governor evaluates actions by expected profit/utility and picks the best ones.

### Architecture

```
PlanetGovernor (new class, one instance per planet)
├── evaluate_extractions(planet) -> Array[ExtractionDecision]
├── evaluate_productions(planet) -> Array[ProductionDecision]
├── evaluate_local_trades(planet, galaxy) -> Array[LocalTradeDecision]
├── get_buy_orders(planet) -> Array[BuyOrder]      # what this planet wants
├── get_sell_orders(planet) -> Array[SellOrder]     # what this planet offers
└── set_price_modifiers(planet)                     # optional manual pricing
```

### New Files

1. **`scripts/systems/planet_governor.gd`** — Core decision engine
2. **`scripts/models/trade_order.gd`** — BuyOrder / SellOrder data classes (used by both Part 1 local trade and Part 2 route matching)

### Changes to Existing Files

1. **`scripts/models/planet.gd`**
   - Add `var governor: PlanetGovernor` (initialized in galaxy generator)
   - Add `var manual_pricing_enabled: bool = false` (toggle for governor price control)
   - Add `var price_overrides: Dictionary = {}` (item_id -> {buy: float, sell: float}, only used if manual_pricing enabled)

2. **`scripts/systems/turn_manager.gd`**
   - New turn order: Events → **Planning** → Extraction → Production → Population → Trade
   - Planning phase: each governor decides what to do this turn
   - Extraction/Production: use governor decisions instead of running everything blindly
   - Trade: use governor's local trade decisions instead of the 3-priority heuristic

3. **`scripts/systems/converter_runner.gd`**
   - Simplify to just execute a given list of converters (governor decides which ones)
   - Remove `GENERATOR_STOCK_CAP` constant and throttling logic (governor handles this)
   - Keep `_run_once` and `_run_consumer` as execution helpers

4. **`scripts/systems/trade_system.gd`**
   - Rewrite to execute governor-decided local trades (neighbor-to-neighbor)
   - Remove the 3-priority buy logic
   - Keep `TRADE_BANDWIDTH` as a per-hop limit
   - Add order matching for local (adjacent) trades

5. **`scripts/systems/galaxy_generator.gd`**
   - Create a `PlanetGovernor` for each planet during generation

6. **`scripts/systems/save_manager.gd`**
   - Save/load governor state (manual_pricing_enabled, price_overrides)
   - Governor decisions are transient (recalculated each turn), no need to save

7. **`scripts/systems/price_calculator.gd`**
   - If `planet.manual_pricing_enabled`, use `planet.price_overrides` instead of formula
   - Otherwise unchanged

8. **`data/game_data.gd`**
   - No changes needed (governor reads existing data)

### Governor Decision Logic (Detail)

#### Planning Phase
The governor runs once per turn during the new Planning phase. It produces a `TurnPlan`:

```gdscript
class TurnPlan:
    var extractions: Array[StringName]    # converter_ids to run during extraction
    var productions: Array[StringName]    # converter_ids to run during production
    var buy_orders: Array[TradeOrder]     # items wanted (for local + future route matching)
    var sell_orders: Array[TradeOrder]    # items offered
```

#### Extraction Decisions
For each generator the planet has:
- Calculate output value = sum(output_amount * market_price) for each output
- Skip if all outputs are already overstocked (stock > 20, configurable)
- Score = output_value (simple for generators since they have no input cost)
- Run all generators with positive score (most generators should run)

#### Production Decisions
For each producer converter:
- Input cost = sum(input_amount * market_price_of_input)
- Output value = sum(output_amount * market_price_of_output)
- Profit = output_value - input_cost
- Skip if inputs unavailable
- For consumer converters: score by bonus utility (max_pop bonus valued at TAX_PER_POP * remaining_capacity, tax_bonus valued at population * bonus_amount)
- Run converters in descending profit order (most profitable first, to allocate shared inputs wisely)

#### Trade Decisions (Local)
For each item the planet has in surplus (stock > consumption needs for 2 turns):
- Create a SellOrder: item_id, amount (surplus above safety buffer), min_price
- min_price = market_price * 0.85 (willing to sell slightly below market)

For each item the planet needs:
- Needs come from: population wishes (2-turn buffer), converter inputs (2-run buffer), general stock targets
- Create a BuyOrder: item_id, amount, max_price
- max_price = market_price * 1.15 (willing to pay slightly above market)
- Priority: population needs > converter inputs > general stock

#### Price Override Logic (toggleable)
When `manual_pricing_enabled = true`:
- Governor sets buy/sell prices for each item based on supply/demand analysis
- Buy price = standard_price * demand_factor * governor_modifier
- Sell price = standard_price * supply_factor * governor_modifier
- Governor modifier adjusts based on gold reserves (rich planet = more aggressive buying)
- This affects what the PLAYER sees as buy/sell prices on the planet
- Default: OFF (uses existing PriceCalculator formula)

### Turn Flow (After Part 1)

```
1. Events        — price noise, random events (unchanged)
2. Planning      — each governor produces a TurnPlan
3. Extraction    — run only governor-approved generators
4. Production    — run governor-approved producers/consumers in profit order
5. Population    — consume wishes, taxes, growth (unchanged)
6. Local Trade   — match buy/sell orders between adjacent planets
```

### Testing Strategy
- Run `bash testsim.sh --no-color` after implementation
- Compare debug panel output: planets should still trade, grow population, run converters
- Gold should accumulate on well-managed planets (not drain to zero everywhere)
- No planet should starve if food is available on neighbors
- Governor decisions should be visible in debug panel (new PLANNING tab or extend PROD tab)

---

## PART 2: Trade Routes

### Goal
Allow planets to establish persistent multi-hop trade routes. Goods move 1 hop per turn along the route, visible on the galaxy map, interceptable by the player.

### Architecture

```
TradeRoute (new data model)
├── id: int
├── seller_planet_id: int
├── buyer_planet_id: int
├── item_id: StringName
├── amount_per_turn: float
├── agreed_price: float           # price buyer pays (at destination)
├── path: Array[int]              # ordered planet IDs from seller to buyer
├── hop_taxes: Dictionary         # planet_id -> tax_per_ton (intermediaries)
├── active: bool
├── cargo_in_transit: Dictionary   # planet_id -> float (goods currently at each hop)
└── turns_active: int

TradeRouteManager (new system)
├── match_global_orders(galaxy) -> Array[TradeRoute]    # match buy/sell orders
├── find_path(galaxy, from_id, to_id) -> Array[int]     # BFS shortest path
├── negotiate_intermediaries(route, galaxy) -> bool       # ask middle planets
├── execute_routes(galaxy)                                # move goods 1 hop
├── evaluate_routes(galaxy)                               # cancel unprofitable routes
└── get_routes_through(planet_id) -> Array[TradeRoute]   # for UI/interception
```

### New Files

1. **`scripts/models/trade_route.gd`** — TradeRoute data class
2. **`scripts/systems/trade_route_manager.gd`** — Route matching, pathfinding, execution

### Changes to Existing Files

1. **`scripts/models/galaxy.gd`**
   - Add `var trade_routes: Array[TradeRoute] = []`
   - Add `var next_route_id: int = 0`

2. **`scripts/models/planet.gd`**
   - Add `var favour: Dictionary = {}` (planet_id -> float, social capital from free relaying)

3. **`scripts/systems/planet_governor.gd`** (from Part 1)
   - Extend `get_buy_orders` / `get_sell_orders` to include "global" flag
   - Add `evaluate_relay_request(route) -> {accept: bool, tax: float}`
   - Add route profitability tracking to inform future order prices

4. **`scripts/systems/turn_manager.gd`**
   - New turn order: Events → Planning → **Route Matching** → Extraction → Production → Population → Local Trade → **Route Execution**
   - Route Matching: create new routes from unmatched global orders
   - Route Execution: move cargo 1 hop along each active route

5. **`scripts/systems/trade_system.gd`**
   - Local trade remains for adjacent planets (from Part 1)
   - Route-based trade handled by TradeRouteManager

6. **`scripts/systems/save_manager.gd`**
   - Save/load trade routes and favour

7. **`scripts/systems/debug_log.gd`** + **`scenes/ui/debug_panel.gd`**
   - New ROUTES tab showing active routes, cargo positions, taxes

### Route Lifecycle

#### 1. Order Posting (Planning Phase)
Governor identifies surplus/deficit that can't be filled locally:
- If no adjacent planet can sell what I need → post global BuyOrder
- If no adjacent planet wants what I have in surplus → post global SellOrder
- Orders include: item_id, amount_per_turn, price, planet_id

#### 2. Order Matching (Route Matching Phase)
For each item with both global buy and sell orders:
- Sort sellers by price ascending, buyers by price descending
- Match if buyer.max_price >= seller.min_price + estimated_shipping_cost
- Shipping cost estimate = hop_count * avg_tax_per_hop (start with 0.05 per hop per ton)
- Agreed price = midpoint of buyer.max and seller.min (after shipping)

#### 3. Path Finding
- BFS from seller to buyer using planet adjacency graph
- Choose shortest path
- If no path exists (disconnected graph), no route

#### 4. Intermediary Negotiation
For each planet on the path (excluding seller and buyer):
- Ask governor: `evaluate_relay_request(route)`
- Governor decides tax (0 = free relay for favour, or some % of goods value)
- If total path taxes make the route unprofitable, cancel it
- Favour: if tax = 0, seller and buyer both gain +favour toward the relaying planet

#### 5. Route Execution (Each Turn)
```
For each active route:
  1. Seller loads goods: remove amount from seller inventory, place at path[0]
  2. For each hop in path:
     - Move cargo from current planet to next planet
     - Intermediate planet collects tax (removes from cargo)
     - Cargo sits in transit (marked, not in planet's free inventory)
  3. When cargo reaches buyer:
     - Add items to buyer inventory
     - Remove gold from buyer, distribute to seller + intermediaries
```

**Key detail:** Cargo in transit IS in the intermediate planet's inventory (so player can see and buy it), but is "earmarked" for the route. If the player buys it, the route delivery fails for that turn — the route stays active but the shipment is lost. This creates the interception mechanic naturally.

#### 6. Route Evaluation (End of Turn)
Each turn, governors evaluate their active routes:
- Cancel if: route has been unprofitable for 3+ turns, or seller no longer has surplus, or buyer no longer has deficit
- Routes also break if an intermediate planet refuses to relay (they can withdraw)
- Natural lifespan: routes persist until cancelled, not indefinite-by-default

### Cargo In Transit: Implementation Detail

Two approaches (recommend Option A):

**Option A: Earmarked Inventory (Simple)**
- Cargo goes into the intermediate planet's normal inventory
- A separate `route_reserved: Dictionary` on Planet tracks how much of each item is reserved for routes
- When player tries to buy, they can buy reserved items too (interception!)
- If reserved items get bought, the route shipment is short that turn
- Governor can choose to replenish from own stock or let the shipment fail

**Option B: Separate Transit Storage (Complex)**
- Cargo stored in a separate `transit_inventory` on Planet
- Not visible to normal trade
- Player would need a special "intercept" action

Option A is simpler and creates more natural gameplay (player just buys normally, doesn't need to know about routes).

### Galaxy Map UI for Routes
- Draw lines between planets on active routes (thin, colored by item type)
- Animate a small dot/icon moving along the route (1 hop per turn)
- Tooltip on route line: "Item × Amount, Seller → Buyer, X hops remaining"
- Player can see what's coming through any planet they're on

### Favour System (Stub)
- `planet.favour[other_planet_id]: float` — accumulated social capital
- Gained by: relaying goods for free (tax = 0)
- Used for: nothing yet (future: priority trade access, alliance mechanics, quest triggers)
- Just track the number for now, no gameplay effect

---

## Constants & Tunables

```gdscript
# Governor
const STOCK_SAFETY_BUFFER_TURNS := 2      # keep N turns of consumption in stock
const OVERSTOCK_THRESHOLD := 20.0          # don't extract if output > this
const PROFIT_MARGIN_MIN := 0.1             # don't produce if profit margin < 10%
const GOVERNOR_BUY_PREMIUM := 1.15         # willing to pay up to 115% of market
const GOVERNOR_SELL_DISCOUNT := 0.85       # willing to sell at 85% of market

# Trade Routes
const ROUTE_MAX_HOPS := 5                  # don't create routes longer than this
const ROUTE_DEFAULT_TAX_PER_HOP := 0.05    # gold per ton per hop (default relay tax)
const ROUTE_CANCEL_AFTER_UNPROFITABLE := 3 # cancel route after N unprofitable turns
const ROUTE_MAX_PER_PLANET := 3            # max active routes a planet can participate in
const ROUTE_BANDWIDTH := 2.0               # max tons per route per turn
```

---

## Risk Assessment

**Part 1 risks:**
- Governor might make worse decisions than current heuristics initially → mitigate with debug panel visibility and tunable constants
- Breaking existing economy balance → run testsim frequently, compare before/after
- Scope creep in governor logic → keep scoring simple (profit = revenue - cost), don't add complex utility functions yet

**Part 2 risks:**
- Route pathfinding performance → BFS on 8-14 planets is trivial, no concern
- Too many routes cluttering the map → cap with ROUTE_MAX_PER_PLANET
- Player interception being too easy/hard → tune ROUTE_BANDWIDTH and how much cargo sits exposed
- Favour system feature creep → strictly stub it, just a counter

---

## What This Replaces

| Current | After Part 1 | After Part 2 |
|---------|-------------|-------------|
| `ConverterRunner` throttles extraction at stock cap 25 | Governor decides based on output value | Unchanged |
| `ConverterRunner` runs all producers blindly | Governor runs by profit rank | Unchanged |
| `TradeSystem` 3-priority neighbor buying | Governor buy/sell orders matched locally | + Global order matching for routes |
| No multi-hop trade | No multi-hop trade | Full route system |
| Prices: formula only | + Optional governor price overrides | Unchanged |
| No planning phase | Planning phase added | + Route matching phase |
