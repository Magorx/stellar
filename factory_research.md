# Factory Core Gameplay: Fresh Takes on Source-Conveyor-Converter

## The Formula We're Reinventing

Every factory game reduces to:

```
SOURCE → TRANSPORT → TRANSFORM → TRANSPORT → ... → SINK
```

Factorio, Mindustry, Shapez, Satisfactory, Dyson Sphere Program — they all share this skeleton. The differences are in theme, scale, and complexity, but the *interaction* is the same: place buildings, draw belts, optimize throughput.

**The question:** What would make this formula feel genuinely NEW? Not "Factorio but in space" — fundamentally different interactions with the same underlying satisfaction.

---

## Why Factory Games Feel Good (The Atomic Pleasures)

Before reinventing, understand what we're preserving:

| Pleasure | Description | Must Preserve? |
|----------|-------------|---------------|
| **Watching flow** | Seeing items move along paths you created | YES — this is the #1 dopamine source |
| **Solving throughput** | "My iron line is bottlenecked, I need a splitter" | YES — optimization is the core puzzle |
| **The "it works" moment** | First time a complex chain produces output | YES — peak satisfaction |
| **Scaling up** | "I need 10x more copper" — expanding feels powerful | Partially — can be replaced with other growth |
| **Aesthetic layouts** | Making the factory "pretty" or symmetrical | Nice to have — some players' entire motivation |
| **Debugging** | "Why is this belt backed up?" — detective work | YES — this IS the gameplay for many |

**The one thing every idea below must have:** visible, animated flow of *something* through a network you designed.

---

## Fresh Idea 1: "Living Conveyors" — The Factory is an Organism

### The Twist: Conveyors are alive. They grow, branch, mutate, and die.

You don't *place* belts — you **grow** them. Plant a seed at a resource node. The vine/tendril/root grows outward. You guide its direction with pheromone markers. Where two tendrils meet, a natural "converter" node forms — a symbiotic organ that transforms what flows through it.

**Core interactions:**
- **Plant** seeds at resource nodes (sources)
- **Guide** growth with attractors/repellors (conveyor routing)
- **Graft** two tendrils together to create converter organs
- **Prune** dead or inefficient branches
- **Feed** the organism — it needs some of its own output to stay alive (maintenance cost built into the metaphor)

**What's new:**
- Conveyors aren't instant or free — they GROW over time. You plan ahead.
- The organism has its own "wants" — it tries to grow toward resources. You work WITH it, not against it.
- Converter types emerge from WHICH tendrils you graft (iron tendril + copper tendril = bronze organ). Combinatorial discovery.
- The factory can get "sick" — parasites, blockages that spread, requiring you to prune and re-route. Debugging becomes surgery.
- Aesthetic satisfaction shifts from geometric tidiness to organic beauty — sprawling, pulsing networks of glowing veins.

**The feeling:** Gardener, not engineer. Patient cultivation instead of precise placement. The factory feels alive and slightly unpredictable. You're collaborating with a living system.

**Visual style:** Dark soil/space background. Bioluminescent tendrils pulsing with flowing resources (colored particles). Converter organs as glowing bulbs at intersections. Gentle ambient sounds — heartbeat, flowing liquid. Think Creeper World meets a nature documentary about mycorrhizal networks.

---

## Fresh Idea 2: "Gravity Factory" — Resources Fall, You Build the Slopes

### The Twist: Everything obeys gravity. Resources flow DOWNHILL. Conveyors are ramps, slides, funnels.

The map is a vertical cross-section (side view, not top-down). Resources spawn at various heights. They fall. Your job: build slopes, channels, funnels, and machines that catch falling resources, transform them, and redirect them.

**Core interactions:**
- **Carve** slopes and channels in terrain (like Lemmings level design)
- **Place** catchers/funnels at strategic points to collect falling resources
- **Build** converters that sit in the flow path — resources fall IN, transformed resources fall OUT
- **Redirect** flow with bumpers, fans, magnets (each works on different resource types)
- **Stack** converters vertically — output of one falls into input of the next

**What's new:**
- No explicit "conveyors" — gravity IS the conveyor. Physics does the work.
- Spatial puzzle is fundamentally different: vertical thinking, not horizontal. Waterfalls of resources.
- Converters can be chained by literal vertical stacking — feels like building a Rube Goldberg machine
- Mixing happens naturally when two streams merge at a junction
- Speed is variable — steep = fast, shallow = slow. Throughput is controlled by ANGLE, not belt speed
- Failures are spectacular — a misplaced ramp sends resources cascading off in wrong directions

**The feeling:** Rube Goldberg toybox. The joy of watching things fall through an intricate machine. Less "optimize spreadsheet," more "physics sandbox." Playful, experimental, surprising.

**Visual style:** Side-view, dark cavern or cliff face. Resources as glowing orbs/droplets flowing like water. Machines as steampunk-ish contraptions bolted to the rock. Particle-heavy — splashes when resources hit converters, sparks when they transform. Think Noita's physics + Factorio's purpose.

---

## Fresh Idea 3: "Signal Factory" — You Route Information, Not Items

### The Twist: Resources are invisible. You only see and control the SIGNALS.

The raw materials exist and flow automatically through a fixed physical infrastructure. But the infrastructure is dumb — it doesn't know what to do. You design the SIGNAL NETWORK that tells machines what to process, when, and where to send output.

**Core interactions:**
- **Wire** signal lines between machines (this is your "conveyor" — but it carries instructions, not items)
- **Program** each converter with simple rules: "when signal A arrives, process iron into steel"
- **Route** signals with logic gates: splitters, filters, priorities, timers
- **Monitor** dashboards showing throughput, bottlenecks, queue depths
- **Debug** signal chains when things go wrong (the factory does weird things because YOUR logic is wrong)

**What's new:**
- The physical factory is pre-built or auto-builds. You're not placing machines — you're programming them.
- The visible layer is an abstract signal network — clean lines, logic gates, data flow. Like programming but spatial.
- Bottlenecks are LOGICAL, not physical — "my priority signal is starving machine B" instead of "belt too slow"
- Complexity comes from signal interactions, race conditions, feedback loops — emergent behavior from simple rules
- Debugging is watching signal propagation, not item flow. You see pulses traveling through your logic network.

**The feeling:** Hacker / systems designer. You're programming a city's industrial brain. The satisfaction is intellectual — when your logic network handles a complex scenario perfectly, it feels like writing elegant code. When it fails, the detective work is reading signal traces.

**Visual style:** Dual-layer view. Background: dim, physical factory (machines, pipes, smoke). Foreground: bright, clean signal network (neon lines, logic gates, data pulses). Toggle between layers. The signal layer looks like a circuit diagram or a visual programming language. Think SHENZHEN I/O meets Factorio.

---

## Fresh Idea 4: "Momentum Factory" — Nothing Stops, Everything Curves

### The Twist: There are no belts. Resources are projectiles. You build deflectors.

Resources launch from sources at fixed intervals in fixed directions. They're in constant motion. You don't stop them or put them on a belt — you REDIRECT them with mirrors, bumpers, curves, and gravity wells. Converters are placed where two resource streams intersect.

**Core interactions:**
- **Place deflectors** (mirrors, bumpers, curves) to redirect resource projectiles
- **Position converters** at intersection points where two streams cross
- **Tune** deflector angles precisely to hit targets
- **Chain** reflections — a resource might bounce 5 times before reaching its destination
- **Time** intersections — two resources need to arrive at a converter simultaneously

**What's new:**
- Transport is a PUZZLE, not a pipe. Getting resource A to machine B requires geometric/physics thinking.
- Timing matters — resources move at different speeds. Synchronizing arrivals is a core challenge.
- The factory is DYNAMIC — resources are always in flight. It looks like a pinball machine or a Rube Goldberg marble run.
- No belts means no belt spaghetti. The visual language is trajectories, arcs, bounces.
- Expanding the factory means solving increasingly complex deflection puzzles, not just copying a blueprint.
- Failures are visible and physical — a missed deflection sends resources flying off-screen.

**The feeling:** Billiards meets engineering. Precision, timing, geometry. The "it works" moment is amplified because the margin for error is visible — you can SEE how close the resource came to missing the converter. Tense, satisfying, kinetic.

**Visual style:** Clean dark background (space or void). Resources as bright, color-coded orbs with motion trails. Deflectors as sleek metallic surfaces. Trajectory lines shown as dotted guides while placing. Converters glow when successfully receiving inputs. The whole screen is crisscrossed with glowing arcs of moving resources. Think mini-golf course design meets a particle physics simulation.

---

## Fresh Idea 5: "Negotiation Factory" — Conveyors are Contracts

### The Twist: You don't own the whole factory. You own ONE machine. Conveyors are trade agreements with other players/AI.

Each player/agent controls a single converter (or small cluster). Resources exist in a shared world. To get inputs, you negotiate supply contracts with neighbors. To sell outputs, you negotiate delivery contracts. The "conveyor" is a trade deal that moves goods between players.

**Core interactions:**
- **Upgrade** your personal converter (specialize: faster, more versatile, higher quality)
- **Negotiate** input contracts: "I'll buy 5 iron/turn from you at price X"
- **Negotiate** output contracts: "I'll supply you 3 steel/turn at price Y"
- **Optimize** your conversion ratio and margins
- **Compete** for supply (limited resources) and demand (limited buyers)
- **Chain** — you're one link in a larger production chain. Your supplier has a supplier.

**What's new:**
- The factory is SOCIAL. Other nodes are agents with their own goals.
- Conveyors (trade routes) can be broken, renegotiated, undercut by competitors.
- Throughput optimization becomes ECONOMIC optimization — margins, pricing, reliability.
- You see the whole supply chain but only control your piece. The factory is collaborative/competitive.
- Bottlenecks are political: "My iron supplier is prioritizing someone else."

**The feeling:** Market maker / trader. The factory satisfaction comes from being an efficient, profitable link in a chain. But the human/social element adds unpredictability. Alliances form around supply chains. Betrayal = rerouting your supply to a competitor.

**Adaptation for single-player:** AI agents with personalities — the reliable supplier, the price gouger, the quality obsessive. You manage relationships, not just logistics.

---

## Fresh Idea 6: "Decay Factory" — Everything Rots, Conveyors are Time

### The Twist: All resources and machines decay. The conveyor problem isn't space — it's TIME.

Resources degrade every tick. Raw iron becomes oxidized iron becomes rust becomes nothing. Machines wear down and need rebuilt. The core challenge: get resources from source to final product BEFORE they decay, using machines that are themselves decaying.

**Core interactions:**
- **Place** machines, but they start degrading immediately
- **Route** resources, but every second in transit = quality loss
- **Choose** between short routes (preserve quality) and long routes (more processing)
- **Maintain** machines — divert some output to repair your infrastructure
- **Rush** vs **quality** — fast sloppy chains produce low-quality goods, slow careful chains produce high-quality but risk total decay
- **Recycle** — degraded resources can be fed back through as low-grade inputs

**What's new:**
- Time pressure is BUILT INTO the physics, not an external threat
- Conveyor LENGTH has a real cost beyond space — longer belt = more decay
- Creates a constant tension: expand (more processing = better product) vs compress (shorter chains = less decay)
- The factory is never "done" — machines decay, you're always rebuilding, rerouting, optimizing
- Quality as a spectrum, not binary. A "barely functional" product vs a "pristine" product from the same chain based on how well you managed decay

**The feeling:** Racing against entropy. Bittersweet — your perfect factory is always crumbling. The satisfaction is in the FLOW, not the endpoint. You don't build a monument; you sustain a process. Meditative yet urgent.

**Visual style:** Machines and belts visually age — shiny when new, tarnished, rusted, crumbling. Resources change color as they decay (bright → dim → gray). The factory has a patina of age everywhere except where you just rebuilt. Beautiful in a wabi-sabi way. Think "a factory in autumn."

---

## Fresh Idea 7: "Recursive Factory" — The Output IS More Factory

### The Twist: Your factory produces machines. Those machines become part of your factory.

The primary output of your factory isn't a "product" — it's more factory components. Conveyors produce conveyor segments. Converters produce converter parts. Your factory literally BUILDS ITSELF.

**Core interactions:**
- **Bootstrap** from a tiny starter kit (1 converter, 1 source, 2 belt segments)
- **Produce** factory components (belts, machines, splitters) as your main output
- **Place** produced components to expand
- **Decide** allocation: what % of output goes to expansion vs scoring products?
- **Cascade** — a new machine starts producing its own type of component, exponential growth potential

**What's new:**
- The factory's output loop is CLOSED — it feeds itself
- Growth is exponential if you invest in expansion, but you need to also produce "victory products" to actually win
- The core tension: grow vs score. Every machine you place for expansion is a machine NOT producing points.
- There's a tipping point — early game is slow (small factory), then explosive growth, then a scoring sprint
- Self-replication as a visual and mechanical spectacle — watching your factory BUILD ITSELF

**The feeling:** Playing God with a Von Neumann machine. The exponential growth moment — when your factory crosses the tipping point and starts expanding faster than you can plan — is exhilarating and slightly terrifying. Then the strategic pivot to scoring creates a satisfying arc.

---

## Combining Ideas: Strongest Pairs

| Combo | Result |
|-------|--------|
| Living + Decay | An organism that ages. You cultivate, it grows, it dies, you regrow. Life cycle as factory cycle. Deeply evocative. |
| Gravity + Momentum | Full physics sandbox factory. Resources fall, bounce, fly. Pure Rube Goldberg. Maximum spectacle. |
| Signal + Negotiation | You're programming trade AI. Write the logic that negotiates, routes, optimizes. The factory runs itself; you write its brain. |
| Recursive + Decay | Self-replicating factory fighting entropy. It builds itself faster than it decays — or tries to. A losing battle you try to delay as long as possible. |
| Living + Recursive | The organism reproduces. Organs bud off, grow into new organisms. Your factory is an ecosystem. |

---

## What Makes Each Idea a 30-Minute Game

| Idea | Session Structure | End Condition |
|------|-------------------|---------------|
| **Living** | Grow organism to reach 3 distant resource nodes. Prune and guide for 20 turns. | Organism connects all targets OR dies |
| **Gravity** | 12 levels. Each level: build a machine from source to sink with limited parts. | Complete all levels or best score |
| **Signal** | Program a factory to handle 5 increasingly complex order types. | All orders fulfilled or time runs out |
| **Momentum** | Puzzle levels. Route N resources to M targets with K deflectors. | All targets receiving or give up |
| **Negotiation** | 15 trading rounds. Maximize profit. Market shifts each round. | Most profitable player wins |
| **Decay** | Sustain production of a target product for 20 turns despite entropy. | Production maintained or factory collapses |
| **Recursive** | 10 turns to grow, then 10 turns to score. Fixed resources. | Highest score after 20 turns |

---

## The "Feel Amazing Anew" Checklist

For any factory reinvention to feel genuinely fresh, it needs at least 3 of these:

- [ ] **Different primary verb.** Not "place belt." Grow / deflect / program / negotiate / prune.
- [ ] **Different failure mode.** Not "belt too slow." Organism dies / signal race condition / timing miss / decay.
- [ ] **Different aesthetic.** Not industrial/mechanical. Organic / physics-sim / neon-circuit / market.
- [ ] **Different core tension.** Not "throughput vs space." Time vs quality / grow vs score / precision vs coverage.
- [ ] **Different mastery curve.** Not "learn ratios." Learn timing / learn negotiation / learn pruning / learn geometry.
- [ ] **The flow is visible but DIFFERENT.** Not items on belts. Particles in veins / orbs in arcs / signals in wires / water down slopes.

The factory genre's stagnation comes from treating the SOURCE-BELT-CONVERTER formula as literal. The formula is actually **GENERATE → TRANSPORT → TRANSFORM** — and each of those three verbs can be radically reinterpreted.

Generate: mining → growing / spawning / negotiating for / catching
Transport: belts → gravity / projectiles / signals / biological flow / trade routes
Transform: machines → organs / intersections / logic rules / time pressure / self-replication

The combinations are vast. The genre has barely started.
