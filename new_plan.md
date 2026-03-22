# Game Concept Research: Survivors + Factory + Tech Tree

## The Three Pillars

| Pillar | Reference | Core Loop | Why It Works |
|--------|-----------|-----------|--------------|
| **Survivors-like simplicity** | Vampire Survivors, Brotato, Soulstone Survivors | Move, auto-attack, pick upgrades, survive waves | Instant dopamine, zero friction, "one more run" |
| **Factory-driven core** | Mindustry, Factorio, Shapez | Place buildings, route resources, optimize throughput | Deep emergent complexity from simple rules, "the machine" satisfaction |
| **Tech tree progression** | Beyond the Sun, Civilization, Terraforming Mars | Research unlocks that branch and specialize | Strategic identity, meaningful long-term choices, "my build" ownership |

---

## Pairwise Combinations

### Combo A: Survivors + Factory

**Concept:** You're a lone operator defending an auto-growing factory. Waves of enemies approach. Instead of picking weapon upgrades from a menu, you *build* your defenses — conveyor belts feed ammo to turrets, refineries convert raw drops into better ammo types. Your character still moves freely, but the "weapons" are the factory you construct between waves.

**Why it works:**
- Survivors provides the *pressure* and *pacing* — you never have time to over-optimize, forcing satisficing over perfecting
- Factory provides the *depth* — instead of "pick 1 of 3 upgrades," you're making spatial, logistical decisions
- The factory IS the build. Each run produces a different machine. Replayability is enormous
- Enemies dropping raw materials that feed your factory creates a beautiful feedback loop: kill more -> more resources -> bigger factory -> kill more

**The feeling:** Frantic improvisation. You're an engineer under siege. The joy of watching a janky, duct-taped factory somehow hold the line against impossible odds. Think "Factorio speedrun meets bullet heaven."

**Risks:** Factory building needs simplification or it breaks the survivors pacing. Solution: snap-grid placement, pre-fab modules, very few building types (5-8 max).

**Visual style:** Top-down, slightly zoomed out. Clean pixel art or vector. Factory parts glow when active. Conveyor belts are visible arteries. Enemies are swarms of colored dots/shapes (abstract, like Vampire Survivors). Screen fills with projectiles and particle effects. Think Mindustry's clean aesthetic + Vampire Survivors' chaos.

---

### Combo B: Survivors + Tech Tree

**Concept:** A roguelike survivors game where between runs (or during longer runs) you navigate a branching tech tree. Each branch commits you to a playstyle — not just "fire rate +10%" but unlocking entirely new mechanics (summoning, terrain manipulation, time powers). The tech tree is persistent across runs (meta-progression) but each run you can only go down 1-2 branches, forcing specialization.

**Why it works:**
- Survivors gives the moment-to-moment action and accessibility
- Tech tree gives the *strategic depth* that survivors games typically lack — instead of random upgrade rolls, you plan a path
- Beyond the Sun's genius is that researching a tech *also* gives you an action — so the tree isn't just passive unlocks but active decisions
- Creates "build identity" — "I'm doing a summoner run" vs "I'm doing a pyro run" — with genuine mechanical differences, not just stat tweaks

**The feeling:** Mastery and identity. You feel like a specialist, not a generalist. The tech tree gives weight to decisions that survivors games usually make throwaway. "I chose this path and now I'm reaping the rewards."

**Risks:** Can feel like just another roguelike meta-progression (Hades, etc). Differentiation comes from making the tech tree *visible and central* during gameplay, not hidden in a menu. Maybe it's literally on-screen, and you "walk" through it.

**Visual style:** The tech tree could be the literal game map — you move through nodes, each node is an arena/wave. Branching paths visible ahead. Clean 2D with glowing node connections. Character in center, enemies from edges. UI-forward design where the tree diagram is always partially visible.

---

### Combo C: Factory + Tech Tree

**Concept:** A factory builder where your production chains are *unlocked* through a branching tech tree. You don't start with all buildings — you research them. Each branch of the tree opens fundamentally different production philosophies (biological vs mechanical vs energy-based). Resources you produce feed back into research speed. The tree isn't linear — it's a web, and you can't unlock everything in one game.

**Why it works:**
- Factory gives the satisfying optimization loop
- Tech tree gives *direction* and *identity* to the factory — you're not just optimizing, you're choosing WHAT to optimize
- Beyond the Sun's tech tree has the property that early picks shape late options — applied to factory, this means your early research commits your entire production topology
- Creates natural difficulty curve: early game is simple (few buildings), complexity grows as you research

**The feeling:** Architect's vision. You're not just building a machine, you're designing a civilization's industrial philosophy. Deep, contemplative, strategic. The tech tree makes every factory unique.

**Risks:** Pacing can be slow. No inherent pressure/threat. Needs either enemies (becomes tower defense), competition (multiplayer/AI), or resource scarcity to create tension.

**Visual style:** Zoomed-out schematic view. Factory floor as a blueprint/diagram. Tech tree as a side panel or overlay. Clean, information-dense UI. Muted colors with highlight colors for active production chains. Think Shapez meets a board game tableau.

---

## The Triple Fusion: Survivors + Factory + Tech Tree

### Core Concept: "The Architect Under Siege"

You are an engineer crash-landed on a hostile world. Waves of creatures attack your position. You move freely (survivors-style), but your main power comes from the **factory** you build around you — turrets, walls, refineries, conveyor systems. Your factory's capabilities are determined by your **tech tree** — a branching research system where each path unlocks fundamentally different building types and strategies.

### How the Three Interact

```
        TECH TREE
       /         \
      /           \
 unlocks &      unlocks &
 specializes    specializes
    /               \
FACTORY ──────── SURVIVORS
  builds          creates pressure
  defenses        drops resources
  processes       forces improvisation
  loot
```

1. **Survivors -> Factory:** Enemy waves drop raw materials. Killing creates resources. Pressure forces you to build fast and messy, not perfect.

2. **Factory -> Survivors:** Your factory IS your weapon. Turrets, traps, automated drones — all built and supplied by your production chains. Your character's direct combat is weak; the factory does the heavy lifting.

3. **Tech Tree -> Factory:** You don't have access to all buildings. Research unlocks new building types, new resource chains, new turret types. Going down the "bio" branch gives you organic turrets that regenerate but are weak to fire. "Mech" branch gives you heavy turrets that need ammo supply chains. "Energy" branch gives you tesla coils that need power grids.

4. **Tech Tree -> Survivors:** Research also unlocks personal abilities for your character. Bio path: healing aura, spore clouds. Mech path: dash, shield. Energy path: EMP burst, teleport.

5. **Factory -> Tech Tree:** Your factory produces "research points" or specific materials needed to advance the tech tree. Choosing what to produce = choosing what to research next.

6. **Survivors -> Tech Tree:** Killing specific enemy types or surviving certain waves unlocks tech tree nodes. Combat achievements gate research.

### The Run Structure

```
PHASE 1: Scavenge (30 sec)
  - Calm. Pick starting tech branch. Place first buildings.
  - Tutorial-gentle. 2-3 resource nodes nearby.

PHASE 2-N: Wave + Build (repeating)
  - WAVE: 60-90 sec of combat. Move, dodge, let factory fight.
  - BREATHE: 20-30 sec between waves. Build, research, expand.
  - Each wave escalates. New enemy types counter your factory style.

BOSS WAVES: Every 5 waves
  - Massive enemy. Tests your factory's throughput.
  - Drops rare resource for deep tech tree unlocks.

RUN END: ~20-30 minutes
  - Death or victory (survive wave 20/25).
  - Meta-progression: unlock new starting tech branches.
```

### What the Player Feels

**Minutes 1-3: "Oh this is simple and fun"**
The survivors hook. Move around, things die, pick up resources. Place your first turret. Dopamine.

**Minutes 3-8: "Wait, I can BUILD that?"**
The factory hook. You realize conveyor belts can feed turrets automatically. You build your first ammo chain. The factory starts doing work FOR you. The "aha" moment.

**Minutes 8-15: "I'm going deep on bio-tech, my spore turrets are insane"**
The tech tree hook. Your choices have created a unique build. You have organic walls that heal, mushroom turrets that spread, and your character leaves toxic trails. No other player's run looks like this.

**Minutes 15-25: "HOLD THE LINE"**
The convergence. Your factory is a sprawling, pulsing organism. Waves are relentless. You're frantically patching holes, rerouting supply lines, popping your abilities. The factory is barely holding. It's beautiful chaos.

**After death: "Next run I'm trying the energy path"**
The meta-hook. You saw energy-path buildings in the tree but couldn't reach them. Curiosity + "what if" drives the next run. The tech tree's branching guarantees you can't see everything in one run.

### The Emotional Arc

| Emotion | Source | Timing |
|---------|--------|--------|
| Accessibility | Survivors simplicity | First 60 seconds |
| Curiosity | Tech tree branches | Minutes 2-5 |
| Creativity | Factory building | Minutes 3-10 |
| Pride | "My machine works!" | Minutes 8-15 |
| Tension | Escalating waves | Minutes 10-20 |
| Flow state | All three merging | Minutes 12-25 |
| Loss aversion | Invested in factory | Late game |
| "One more run" | Tech paths unexplored | Post-death |

### Visual Design

**Perspective:** Top-down, slight camera zoom that expands as your factory grows.

**Art direction: "Neon blueprint"** — dark background (deep navy/charcoal), buildings rendered as clean geometric shapes with glowing outlines. Three color families for three tech branches:
- **Bio:** Green/teal, organic shapes, pulsing animations
- **Mech:** Orange/amber, angular shapes, piston animations
- **Energy:** Purple/blue, circular shapes, arc/spark animations

**Key visual elements:**
- Conveyor belts as glowing lines connecting buildings (like circuit traces)
- Resources as small colored dots flowing along belts (satisfying to watch)
- Enemy swarms as abstract shapes (red-tinted, contrast with factory colors)
- Tech tree as a radial diagram in corner of screen, branches lighting up as researched
- Screen shake + particle bursts on kills (survivors juice)
- Factory "hum" — idle buildings subtly pulse, active ones glow brighter

**UI philosophy:** Minimal HUD. Tech tree accessible with one key. Building placement is drag-and-snap. No menus during waves. Everything readable at a glance.

**Reference mood board:**
- Mindustry's clean top-down factory aesthetic
- Vampire Survivors' screen-filling chaos
- Transistor's neon-on-dark color palette
- Nova Drift's geometric enemy design

---

## Adjacent Ideas and Hooks

### Mechanical Hooks

- **Factory mutations:** Between runs, your factory blueprints "evolve." You can save one factory layout as a template and start next run with a mutated version of it (some buildings swapped/upgraded randomly). Breeds attachment to your designs.

- **Enemy adaptation:** Enemies evolve to counter your factory. If you use lots of fire turrets, later waves bring fire-resistant enemies. Forces you to diversify or go deeper into one counter-strategy via tech tree.

- **Blueprints as loot:** Rare enemy drops = pre-built factory modules you can stamp down. Bridges the gap between "I want to build" and "I don't have time during waves."

- **The factory as character:** Your factory has a "health" — if core buildings are destroyed, you lose production. Protecting your factory IS the game. Your character is fragile; the factory is what matters.

- **Cooperative mode:** Two players, one shared factory, different tech paths. One goes bio, one goes mech. Their production chains interleave. Social + strategic.

- **Factory replay:** After a run, watch your factory being built in timelapse. Shareable. Social media fuel.

### Narrative Hooks

- **The planet fights back:** Waves aren't "enemies" — they're the planet's immune system reacting to your industrial pollution. Tech tree branches represent different relationships with the planet: exploit (mech), symbiose (bio), transcend (energy). Gives meaning to tech choice.

- **Transmissions:** Between waves, you receive garbled transmissions. They hint at lore but also at tech tree secrets — hidden branches unlocked by specific conditions.

- **The factory remembers:** Meta-progression framed as your factory's "memory" — it's an AI that learns from each run. Tech tree unlocks are the AI "remembering" solutions from past attempts.

### Monetization / Retention Hooks (if commercial)

- **Daily challenge:** Fixed seed, fixed tech tree path. Leaderboard for wave survived + factory efficiency score.

- **Factory showcase:** Players can share factory screenshots/layouts. Community votes on "most elegant" or "most chaotic." Weekly featured builds.

- **Seasonal tech branches:** New tech tree branches added each season. Keeps the possibility space expanding.

### Nearby Games to Study

| Game | What to Learn |
|------|--------------|
| **Vampire Survivors** | Pacing, simplicity, upgrade dopamine |
| **Mindustry** | Factory building in hostile environment |
| **Nova Drift** | Tech tree as build identity in action game |
| **Dome Keeper** | Mining + defense loop, wave pressure |
| **Shapez** | Pure factory satisfaction, visual clarity |
| **Brotato** | Character builds, short run length |
| **Factorio + Space Exploration mod** | Tech tree gating factory complexity |
| **Beyond the Sun** | Branching tech with action-on-research |
| **Loop Hero** | Indirect combat, "building the arena" |
| **Dungeon Keeper** | Building the thing enemies walk through |
| **They Are Billions** | Base building under swarm pressure |
| **Luck be a Landlord** | Roguelike with emergent system interactions |

---

## Summary Matrix

| Aspect | Survivors Only | +Factory | +Tech Tree | All Three |
|--------|---------------|----------|------------|-----------|
| Depth | Low | High | Medium | Very High |
| Accessibility | Very High | Medium | Medium | Medium-High |
| Session length | 15-30 min | 30-60 min | 20-40 min | 20-30 min |
| Replayability | Medium | High | High | Very High |
| Skill ceiling | Low | Very High | Medium | Very High |
| "One more run" | High | Medium | High | Very High |
| Streamability | High | High | Medium | Very High |
| Unique selling point | — | "Build your weapons" | "Choose your path" | "Architect Under Siege" |

The triple fusion's strength: it layers accessibility (survivors) -> creativity (factory) -> strategic identity (tech tree) in a natural learning curve. New players enjoy the action. Intermediate players discover the factory. Veterans master the tech tree meta. Each layer reveals the next.
