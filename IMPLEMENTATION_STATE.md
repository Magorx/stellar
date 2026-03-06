# Stellar Implementation State

## Completed: Batch 1 — Core Data Models & Config

### Files created:
```
scripts/models/
  item_def.gd          — ItemDef resource (id, name, standard_price, is_illegal)
  converter_def.gd     — ConverterDef resource (inputs, outputs, creation_cost, can_run())
  inventory.gd         — Inventory class (Dictionary-based, capacity support, add/remove/transfer)
  ship_stats.gd        — ShipStats (cargo_capacity=20, speed=1)
  salesman_stats.gd    — SalesmanStats (buy_discount, sell_bonus, multiplier methods)
  planet.gd            — Planet (name, position, inventory, converter_ids, adjacent_ids, laws)
  player.gd            — Player (inventory, ship, salesman, current_planet_id)
  galaxy.gd            — Galaxy (planets dict, current_turn)

scripts/systems/
  price_calculator.gd  — Dynamic pricing: base * supply_demand * law_mod * salesman
  converter_runner.gd  — run_extraction() and run_production() on planets
  trade_system.gd      — Auto planet-to-planet trade along routes (surplus→deficit)
  galaxy_generator.gd  — Random galaxy: 8-14 planets, 6 archetypes, name gen, adjacency

scripts/
  game_manager.gd      — Turn loop, buy/sell/move actions, signals

data/
  game_data.gd         — Static registry: 10 items, 8 converters

scenes/
  main.tscn            — Entry point (runs game_manager.gd)
  testing/
    game_sim_runner.tscn + .gd — Headless test: generates galaxy, runs 10 turns, tests trade
```

### Key decisions baked in:
- Gold takes cargo space (15$ starting gold, 20t cargo capacity)
- Prices: base_price * demand_factor(0.3–3.0) * law_mod, with 10% buy markup / 10% sell markdown
- Planet trade: 30% of surplus difference transferred per route, capped at 3t/item/route/turn
- All quantities snapped to 0.1 granularity
- `snapped()` returns require explicit `float` type annotation (Godot 4.5 treats as Variant warning→error)

### Known issues: None. Simulation passes clean.

---

## Completed: Batch 2 — Turn Loop & Game Logic

### New files:
```
scripts/systems/
  turn_manager.gd      — TurnManager: executes full turn (Extraction → Production → Trade)
  action_handler.gd    — ActionHandler: processes player actions with typed result codes
```

### Modified files:
```
scripts/game_manager.gd  — Refactored to delegate to TurnManager and ActionHandler
scripts/models/galaxy.gd — Removed per-phase cycling (Phase.IDLE gone, get_current_phase() gone)
scenes/testing/game_sim_runner.gd — Updated for new turn system, tests ActionHandler directly
```

### Key changes:
- **Full turns:** Each turn now runs all 3 phases (Extraction → Production → Trade) instead of cycling one phase per turn
- **TurnManager.execute_turn(galaxy):** Static method runs all planet phases in sequence, returns new turn number
- **ActionHandler:** Static class with buy/sell/move actions returning typed ActionResult enums:
  - `ActionResult { OK, NO_PLANET, NOT_ENOUGH_STOCK, NOT_ENOUGH_GOLD, NO_CARGO_SPACE, NOT_ADJACENT, ILLEGAL_ITEM, INVALID_AMOUNT }`
  - `buy()` / `sell()` return `[ActionResult, total_price]`
  - `move()` returns `ActionResult` (does NOT auto-advance turn — caller decides)
  - `max_buyable()` / `max_sellable()` helper methods for UI
- **Legality check:** ActionHandler enforces `planet.is_item_legal()` on buy/sell
- **game_manager.gd:** Thin orchestrator — delegates to TurnManager for turns, ActionHandler for actions, emits signals for UI
- **Galaxy.Phase.IDLE removed:** No longer needed since turns are full cycles

### Known issues: None. Simulation passes clean.

---

## Completed: Batch 3 — Galaxy Map UI

### New files:
```
scenes/galaxy_map/
  galaxy_map.tscn       — Main galaxy map scene (Control, full-screen, dark bg)
  galaxy_map.gd         — GalaxyMap controller: builds map, pan/zoom, route drawing, planet state management
  planet_node.tscn      — Planet visual node scene
  planet_node.gd        — PlanetNode: custom-drawn circle with glow, hover, pulsing ring for current planet
  routes_layer.gd       — Draws dashed trade route lines between connected planets
```

### Modified files:
```
scripts/game_manager.gd  — Now extends Control; wires GalaxyMap signals, updates map on player move
scenes/main.tscn         — Control root with GalaxyMap instance (full-screen anchored)
```

### What was implemented:
- **Visual galaxy map:** Dark navy background, planets rendered as glowing circles with custom _draw()
- **Planet states:** Current planet = bright cyan with pulsing ring, adjacent = green highlight, others = dim
- **Trade routes:** Dashed lines between adjacent planets, brighter for routes from current planet
- **Interactions:** Click adjacent planet to move (triggers turn advance), hover highlights planet
- **Pan/zoom:** Middle-mouse drag to pan, scroll wheel to zoom (0.3x–3.0x range)
- **Planet labels:** Planet names drawn below each node in monospace font with green/cyan tint
- **Style:** Retro/AI terminal aesthetic — dark bg, cyan/green color palette, glow effects
- **Test compatibility:** game_manager uses get_node_or_null for GalaxyMap so headless tests still work

### Known issues: None. Simulation passes clean.

---

## Completed: Batch 4 — Trading UI & HUD

### New files:
```
scenes/ui/
  hud.tscn + hud.gd              — HUD top bar: turn counter, gold balance, cargo usage, end turn button
  planet_panel.tscn + planet_panel.gd  — Right side panel: planet name, item table (stock/buy/sell prices), converters list
  trade_dialog.tscn + trade_dialog.gd  — Center modal: buy/sell dialog with amount slider, total price, confirm/cancel
  player_panel.tscn + player_panel.gd  — Left side panel: player inventory list, ship stats, salesman stats
```

### Modified files:
```
scripts/game_manager.gd  — Added @onready refs for all UI panels, wired signals (buy/sell requests, trade confirmation, end turn), added _refresh_ui() method
scenes/main.tscn         — Restructured layout: VBox(HUD + HBox(PlayerPanel + GalaxyMap + PlanetPanel)) + centered TradeDialog overlay
```

### What was implemented:
- **HUD bar:** Displays turn number, gold balance, cargo used/max. "END TURN" button to skip without moving
- **Planet info panel:** Shows current planet's name, all items with stock amounts, buy/sell price buttons (color-coded: green=profitable, red=loss vs standard price), active converters list
- **Trade dialog:** Modal popup with item name, unit price, amount slider (0.1 step), total cost, confirm/cancel buttons. Opens from planet panel buy/sell price clicks
- **Player panel:** Shows player inventory with item names and amounts, ship stats (tier, cargo, speed), salesman stats (tier, discounts)
- **Signal flow:** PlanetPanel buy/sell buttons → GameManager opens TradeDialog → TradeDialog confirm → GameManager executes ActionHandler.buy/sell → _refresh_ui()
- **Layout:** Full-screen VBox with HUD on top, then HBox of PlayerPanel (left) + GalaxyMap (center, expanding) + PlanetPanel (right), TradeDialog centered overlay
- **Style:** Consistent retro/AI terminal aesthetic — dark backgrounds, cyan/green text, styled panel borders, flat buttons
- **Test compatibility:** All UI refs use get_node_or_null so headless simulation still works

### Known issues: None. Simulation passes clean.

---

## Completed: Batch 5 — Polish & Game Feel (Audio Deferred)

### New files:
```
scenes/ui/
  turn_overlay.gd         — TurnOverlay: ">> TURN X <<" banner with fade-in/out tween animation
  notification_log.gd     — NotificationLog: VBox of fading notification labels (max 5, auto-fade after 3s)
  start_screen.gd         — StartScreen: title screen with "S T E L L A R", lore, NEW GAME + CONTINUE buttons

scripts/systems/
  save_manager.gd         — SaveManager: JSON serialization of full game state to user://stellar_save.json
```

### Modified files:
```
scenes/galaxy_map/planet_node.gd  — Archetype-based procedural planet colors (mining=brown, farming=green, industrial=gray, high-tech=purple, agri=yellow-green, black_market=red) + decorative ring arcs. setup() now takes converter_ids param
scenes/galaxy_map/galaxy_map.gd   — Ship travel animation (yellow triangle tweens along route ~0.5s), input blocking during animation, passes converter_ids to PlanetNode
scripts/game_manager.gd            — Start screen flow, save/load integration, travel animation await, turn overlay display, market price change notifications, is_connected() guards for signal wiring
scenes/main.tscn                   — Added TurnOverlay, NotificationLog, StartScreen nodes with unique names
```

### What was implemented:
1. **Planet procedural visuals:** Each planet colored by archetype (derived from converters). Mining = brown/orange, Farming = green, Industrial = steel gray, High-tech = blue-purple, Agri-processing = yellow-green, Black market = dark red. Decorative concentric arc patterns vary by type (1-3 rings). Archetype color blends with state color (current/adjacent/hover)
2. **Travel animation:** Procedural yellow triangle ship icon tweens from source to destination planet over 0.5s (sine ease). Input blocked during animation. Ship has glow effect
3. **Turn transition overlay:** ">> TURN X <<" text banner fades in (0.15s), holds (0.25s), fades out (0.3s) with dark background overlay
4. **Market notifications:** After each turn, prices on current planet compared before/after. Items with >20% price change trigger notification (e.g. "Ore price surged +45% on Borzar"). Notifications auto-fade after 3s, max 5 visible
5. **Start screen:** Title "S T E L L A R" (large, bright cyan), subtitle, lore text, NEW GAME button, CONTINUE button (visible only if save exists). Retro terminal aesthetic matching existing UI
6. **Save/Load system:** Full game state serialized to JSON (galaxy with all planets/inventories/converters/adjacencies, player inventory/stats/position, turn number). Auto-saves after each turn. CONTINUE loads from save. SaveManager with has_save/save_game/load_game/delete_save

### Audio: Deferred to future batch. No SFX or music implemented.

### Known issues: None. Simulation passes clean.

---

## Completed: Batch 6 — Ship & Salesman Upgrades

### New files:
```
data/
  upgrade_data.gd          — UpgradeData: static tier definitions for ship (4 tiers) and salesman (4 tiers) with gold + item costs

scenes/ui/
  upgrade_panel.tscn + .gd — UpgradePanel: left-side panel showing current stats, next tier info, cost breakdown, upgrade buttons (disabled when unaffordable)
```

### Modified files:
```
scripts/models/ship_stats.gd      — Added tier field (int) and apply_tier() method
scripts/models/salesman_stats.gd  — Added tier field (int) and apply_tier() method
scripts/systems/action_handler.gd — Added upgrade_ship(), upgrade_salesman(), _can_afford(), _pay_cost() methods; new ActionResult enums ALREADY_MAX_TIER, NOT_ENOUGH_RESOURCES
scripts/systems/save_manager.gd   — Saves/loads tier field for ship and salesman (backward-compatible default 0)
scripts/game_manager.gd           — Wired UpgradePanel signals, added _on_upgrade_ship/_on_upgrade_salesman handlers, upgrade notifications
scenes/main.tscn                  — Added LeftColumn VBox wrapping PlayerPanel + UpgradePanel
scenes/testing/game_sim_runner.gd — Added upgrade tests (buy upgrades, max tier check)
```

### Ship tiers:
| Tier | Name           | Cargo | Speed | Cost                              |
|------|----------------|-------|-------|-----------------------------------|
| 0    | Basic Shuttle  | 20t   | 1.0   | (starting)                        |
| 1    | Cargo Freighter| 30t   | 1.0   | 25$ + 5t Refined Metal + 3t Cogs  |
| 2    | Heavy Hauler   | 45t   | 1.0   | 60$ + 10t Refined Metal + 3t Machinery |
| 3    | Star Barge     | 65t   | 1.0   | 120$ + 8t Machinery + 5t Electronics |

### Salesman tiers:
| Tier | Name            | Buy Disc | Sell Bonus | Cost                              |
|------|-----------------|----------|------------|-----------------------------------|
| 0    | Novice          | 0%       | 0%         | (starting)                        |
| 1    | Trader          | 5%       | 5%         | 20$ + 2t Electronics              |
| 2    | Merchant        | 10%      | 10%        | 50$ + 5t Electronics + 3t Food    |
| 3    | Master Merchant | 15%      | 15%        | 100$ + 10t Electronics + 5t Machinery |

### Key design decisions:
- Upgrades available at all times (no planet restriction) — simplifies UX for now
- Costs paid from player inventory (gold + items consumed)
- Tier data stored as static arrays in UpgradeData for easy tuning
- Save/load backward-compatible: missing tier field defaults to 0
- UpgradePanel placed below PlayerPanel in left column

### Known issues: None. Simulation passes clean.

---

## Next: Batch 7 — Player-built Converters

Copy this into the next conversation:

```
Continue implementing Stellar (space trading game in Godot 4). Read IMPLEMENTATION_PLAN.md and IMPLEMENTATION_STATE.md to understand what's done and what's next. Also read memory/MEMORY.md. The next task is Batch 7: Player-built converters on planets. Use `bash testsim.sh --no-color` to test. After implementing, update IMPLEMENTATION_STATE.md with what was done.
```
