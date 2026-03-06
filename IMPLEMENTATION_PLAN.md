# Stellar Implementation Plan

This plan is divided into batches. Each batch should be implemented in one conversation session, then verified before moving on.

---

## Batch 1: Core Data Models & Config System

**Goal:** All game data structures and configuration files, no UI yet. The game should be runnable from tests/prints.

### Files to create:

```
res://
├── data/                        # JSON/Resource config files
│   ├── items.tres               # All item definitions
│   ├── converters.tres          # All converter definitions
│   └── galaxy_presets.tres      # Optional: hand-tuned galaxy configs
├── scripts/
│   ├── models/
│   │   ├── item_def.gd          # ItemDef resource: id, name, standard_price, is_illegal
│   │   ├── converter_def.gd     # ConverterDef resource: id, name, inputs[], outputs[], creation_cost[]
│   │   ├── inventory.gd         # Inventory class: Dictionary<item_id, float>. add/remove/has/transfer methods
│   │   ├── planet.gd            # Planet: name, position(V2), inventory, converters[], adjacencies[], laws[]
│   │   ├── player.gd            # Player: current_planet, inventory, ship_stats, salesman_stats
│   │   ├── ship_stats.gd        # ShipStats: cargo_capacity, speed. Designed for future extension to RPG
│   │   ├── salesman_stats.gd    # SalesmanStats: buy_discount, sell_bonus. Same extensibility note
│   │   └── galaxy.gd            # Galaxy: planets[], current_turn, phase_order
│   ├── systems/
│   │   ├── price_calculator.gd  # Calculates buy/sell prices factoring supply/demand, salesman, laws
│   │   ├── converter_runner.gd  # Runs converters on a planet (extraction & production phases)
│   │   ├── trade_system.gd      # Auto planet-to-planet trade based on supply/demand along routes
│   │   └── galaxy_generator.gd  # Generates galaxy: random planets, names, positions, adjacencies, initial resources
│   └── game_manager.gd          # Turn manager: orchestrates phases, player actions, win/lose conditions
```

### Item definitions to seed:

| Item           | Price ($) | Legal |
|----------------|-----------|-------|
| Gold           | 1.0       | yes   |
| Ore            | 0.2       | yes   |
| Refined Metal  | 0.5       | yes   |
| Cogs           | 0.8       | yes   |
| Machinery      | 2.0       | yes   |
| Crops          | 0.3       | yes   |
| Top-grade Food | 1.5       | yes   |
| Clones         | 5.0       | no    |
| Organs         | 3.0       | no    |
| Electronics    | 1.2       | yes   |

### Converter definitions to seed:

| Converter       | Input              | Output             | Build Cost              |
|-----------------|--------------------|--------------------|-------------------------|
| Mine            | —                  | 2t ore             | 5t cogs, 10$            |
| Farm            | —                  | 3t crops           | 3t cogs, 5$             |
| Ore Refinery    | 4t ore, 1$         | 2t refined metal   | 10t cogs, 10t machinery, 30$ |
| Cog Factory     | 2t refined metal   | 3t cogs            | 5t machinery, 20$       |
| Machine Works   | 3t cogs, 1t ref.metal | 1t machinery    | 10t machinery, 50$      |
| Food Processor  | 3t crops, 0.5$     | 1t top-grade food  | 5t machinery, 15$       |
| Electronics Lab | 1t ref.metal, 1t cogs | 1t electronics  | 10t machinery, 40$      |
| Clone Vat       | 2t organs, 3$      | 1t clones          | 20t machinery, 100$     |

### Key design decisions for this batch:
- All quantities are floats with 0.1 granularity
- Inventory is a simple `Dictionary` (item_id -> float amount)
- Price calculation: `base_price * (1 + demand_factor) * salesman_modifier * law_modifier`
  - demand_factor derived from how scarce/abundant item is on the planet vs its standard
- Planet-to-planet trade: each route transfers items from surplus planet to deficit planet, limited by a "trade bandwidth" per route
- Galaxy generation uses Poisson disk sampling on a 2D plane for natural spacing, then Delaunay/nearest-neighbor for adjacencies

---

## Batch 2: Turn Loop & Game Logic

**Goal:** Playable game loop in the console/debugger. All phases work, player can buy/sell/move.

### Files to create/modify:

```
├── scripts/
│   ├── systems/
│   │   ├── turn_manager.gd      # Executes full turn: planet phases then player phase
│   │   └── action_handler.gd    # Processes player actions: buy, sell, move
│   └── game_manager.gd          # Wire up turn loop, hold game state
├── scenes/
│   └── main.tscn                # Minimal scene to bootstrap game_manager
```

### What this batch implements:
1. **Turn sequence:** Extraction → Production → Trade → Player actions
2. **Planet phase execution:**
   - Extraction: run all zero-input converters once
   - Production: run all non-zero-input converters once (if inputs available)
   - Trade: auto-trade between adjacent planets
3. **Player actions:**
   - `buy(item_id, amount)` — pay gold, get item, respecting cargo capacity
   - `sell(item_id, amount)` — sell item, get gold
   - `move(planet_id)` — move to adjacent planet, ends turn
4. **Price system:** dynamic prices based on local supply vs galactic standard
5. **Cargo check:** player can't exceed ship cargo capacity

### Verification:
- Run 10 turns automatically, print planet inventories each turn
- Verify converters consume/produce correctly
- Verify trade flows make economic sense
- Verify player can profit from buy-low-sell-high

---

## Batch 3: Galaxy Map UI

**Goal:** Visual 2D galaxy map the player can see and interact with.

### Files to create:

```
├── scenes/
│   ├── galaxy_map/
│   │   ├── galaxy_map.tscn       # Main galaxy map scene (Control node)
│   │   ├── galaxy_map.gd         # Galaxy map controller
│   │   ├── planet_node.tscn      # Visual representation of a planet
│   │   ├── planet_node.gd        # Planet click handling, hover info
│   │   └── route_line.gd         # Draws trade route lines between planets
│   └── main.tscn                 # Updated to include galaxy map
├── themes/
│   └── main_theme.tres           # Base theme: clean modern with retro/AI aesthetic
├── assets/
│   └── fonts/
│       └── (monospace font)      # A good monospace font for the retro-AI feel
```

### Visual style:
- Dark background (deep space navy/black)
- Planets as glowing circles with scan-line or hologram effect
- Trade routes as thin dotted/dashed lines
- Current planet highlighted with a pulsing ring
- Adjacent planets subtly highlighted to show valid moves
- Labels in monospace font, slight green/cyan tint — "AI terminal" aesthetic
- Clean layout, no clutter

### Interactions:
- Click planet to see its summary (tooltip or side panel)
- Click adjacent planet to initiate move
- Zoom/pan with mouse wheel and drag

---

## Batch 4: Trading UI & HUD

**Goal:** Full trading interface, player inventory, planet info panel.

### Files to create:

```
├── scenes/
│   ├── ui/
│   │   ├── hud.tscn              # Top bar: turn counter, gold, cargo used/max
│   │   ├── hud.gd
│   │   ├── planet_panel.tscn     # Side panel: planet name, inventory, converters, prices
│   │   ├── planet_panel.gd
│   │   ├── trade_dialog.tscn     # Buy/sell dialog with amount slider
│   │   ├── trade_dialog.gd
│   │   ├── player_panel.tscn     # Player inventory, ship stats, salesman stats
│   │   └── player_panel.gd
│   └── main.tscn                 # Updated layout
```

### What this batch implements:
1. **HUD:** Turn number, current phase, gold balance, cargo X/Y
2. **Planet info panel:** Shows current planet's name, inventory with prices, active converters, laws
3. **Trading dialog:** Select item, see buy/sell price, slider for amount, confirm
4. **Player panel:** Inventory list, ship stats, salesman stats
5. **End turn button** (move to planet or "wait" to skip)
6. **Adjacent planet preview:** Hover on neighbor shows summarized info (what they have plenty of, what they need)

### Style:
- Panels with slight transparency and border glow
- Monospace text for numbers, clean sans-serif for labels
- Color coding: green = profit opportunity, red = loss, cyan = neutral
- Subtle animations on value changes (gold going up/down)

---

## Batch 5: Polish, Audio & Game Feel

**Goal:** Make it feel like a game, not a spreadsheet.

### What this batch implements:
1. **Planet generation visuals:** Each planet gets a procedural color/pattern based on its converters (mining = brown, farming = green, etc.)
2. **Travel animation:** Ship icon moving along route when player moves
3. **Turn transition:** Brief phase indicator ("EXTRACTION PHASE", "TRADE PHASE") with terminal-style text animation
4. **Sound effects:** Buy/sell beeps, turn advance, ship movement hum
5. **Music:** Ambient space synth (placeholder or generated)
6. **Notifications:** "Price of Ore rose on Planet X" style alerts for major market shifts
7. **Game start screen:** Title, "New Game" button, brief lore text
8. **Save/Load system:** Serialize full game state to JSON

---

## Batch 6: Ship & Salesman Upgrades

**Goal:** Player progression through upgrades.

### What this batch implements:
1. **Upgrade shop** (available at certain planets or all):
   - Ship upgrades: cargo capacity (+5t, +10t, etc.), speed (reduces travel turns)
   - Salesman upgrades: better buy discount, better sell bonus, home planet affinity
2. **Upgrade costs:** paid in items + gold
3. **Ship tiers:** Basic Shuttle → Cargo Freighter → Heavy Hauler → etc.
4. **Salesman tiers:** Novice → Trader → Merchant → Master Merchant
5. **UI for upgrades:** Panel showing current stats, available upgrades, costs
6. **Stats designed as Resources** so they can be extended to RPG-style later (XP, skill points, etc.)

---

## Future Batches (not for now):
- Batch 7: Player-built converters on planets
- Batch 8: Random events system
- Batch 9: Laws, illegal trade, pirate factions
- Batch 10: Planet sectors/alliances
- Batch 11: RPG conversion (XP, levels, skill trees for ship & salesman)
