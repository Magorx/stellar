class_name Planet
extends RefCounted

var id: int
var planet_name: String
var position: Vector2
var inventory: Inventory
var archetype: String = ""
var converter_ids: Array[StringName] = []  # references into GameData.converters
var adjacent_ids: Array[int] = []          # planet ids
var laws: Dictionary = {}  # item_id -> {price_mod: float, legal_override: Variant(bool/null)}
var price_offsets: Dictionary = {}  # item_id -> float (persistent per-planet price personality, ~0.85-1.15)
var price_noise: Dictionary = {}   # item_id -> float (per-turn random fluctuation, ~0.92-1.08)
var active_events: Array[Dictionary] = []  # [{type, item_id, turns_remaining, magnitude, description}]

# Population system
var population: float = 10.0
var base_max_population: float = 20.0
var max_population: float = 20.0  # base + converter bonuses (recalculated each turn)
var civ_wishes: Array[Dictionary] = []  # [{wish_id: StringName, amount_per_pop: float}]
var satisfaction: float = 1.0  # cached for UI (0.0-1.0)
var converter_bonuses: Dictionary = {}  # accumulator reset each turn {max_pop: float, tax_bonus: float}

# Governor system
var turn_plan  # PlanetGovernor.TurnPlan — set each turn during Planning phase
var manual_pricing_enabled: bool = false
var price_overrides: Dictionary = {}  # item_id -> float (governor-set prices)
var favour: Dictionary = {}  # planet_id -> float (gained by relaying for free)
var route_reserved: Dictionary = {}  # item_id -> float (earmarked for trade routes)
var converter_durability: Dictionary = {}  # converter_id -> float (0.0-100.0)
var reputation: float = 0.0  # -100.0 to +100.0 (dark to light)
var conviction: float = 0.0  # 0.0 to 50.0 — alignment momentum (resists opposing rep changes)
var known_thieves: Dictionary = {}  # planet_id -> last_theft_turn (int)

func _init() -> void:
	inventory = Inventory.new()
	inventory.capacity = -1.0  # unlimited for planets

func get_converters() -> Array[ConverterDef]:
	var result: Array[ConverterDef] = []
	for cid in converter_ids:
		if GameData.converters.has(cid):
			result.append(GameData.converters[cid])
	return result

func get_generators() -> Array[ConverterDef]:
	var result: Array[ConverterDef] = []
	for c in get_converters():
		if c.is_generator():
			result.append(c)
	return result

func get_producers() -> Array[ConverterDef]:
	var result: Array[ConverterDef] = []
	for c in get_converters():
		if not c.is_generator():
			result.append(c)
	return result

## Returns true if this planet has a wish that includes the given item.
func desires_item(item_id: StringName) -> bool:
	for wish_entry: Dictionary in civ_wishes:
		var wish_def: WishDef = GameData.wishes.get(wish_entry["wish_id"])
		if wish_def and item_id in wish_def.tiers:
			return true
	return false

## Returns stock available for local use (inventory minus route-reserved transit cargo).
func get_available(item_id: StringName) -> float:
	return maxf(0.0, inventory.get_amount(item_id) - route_reserved.get(item_id, 0.0))

func is_item_legal(item_id: StringName) -> bool:
	if laws.has(item_id) and laws[item_id].has("legal_override"):
		var override = laws[item_id]["legal_override"]
		if override != null:
			return override
	if GameData.items.has(item_id):
		return not GameData.items[item_id].is_illegal
	return true

func get_price_law_modifier(item_id: StringName) -> float:
	if laws.has(item_id) and laws[item_id].has("price_mod"):
		return laws[item_id]["price_mod"]
	return 1.0

func _to_string() -> String:
	return planet_name
