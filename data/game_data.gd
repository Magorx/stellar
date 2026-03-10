class_name GameData
extends RefCounted

# Centralised registry for all items and converters.
# Call GameData.load_all() at startup to populate.

static var items: Dictionary = {}       # id -> ItemDef
static var converters: Dictionary = {}  # id -> ConverterDef
static var wishes: Dictionary = {}      # id -> WishDef
static var _loaded: bool = false

static func load_all() -> void:
	if _loaded:
		return
	_register_items()
	_register_converters()
	_register_wishes()
	_loaded = true

# ---- Items ----

static func _register_items() -> void:
	# Currency
	_item(&"gold",            "Gold",            1.0,  false, false, Color(1.0, 0.85, 0.2))

	# Tier 0 — Raw (extracted)
	_item(&"ore",             "Ore",             0.2,  false, false, Color(0.6, 0.4, 0.3))
	_item(&"crops",           "Crops",           0.3,  false, false, Color(0.4, 0.8, 0.2))
	_item(&"chemicals",       "Chemicals",       0.4,  false, false, Color(0.3, 0.9, 0.6))

	# Tier 1 — Basic processed
	_item(&"metal",           "Metal",           0.8,  false, false, Color(0.7, 0.7, 0.8))
	_item(&"food",            "Food",            0.8,  false, false, Color(0.9, 0.6, 0.1))
	_item(&"drugs",           "Drugs",           1.5,  true,  false, Color(0.8, 0.2, 0.8))
	_item(&"fuel",            "Fuel",            0.2,  false, false, Color(0.9, 0.5, 0.1))

	# Tier 2 — Intermediate
	_item(&"machinery",       "Machinery",       2.5,  false, false, Color(0.4, 0.5, 0.9))
	_item(&"weapons",         "Weapons",         2.0,  false, false, Color(0.9, 0.3, 0.3))
	_item(&"organs",          "Organs",          2.0,  true,  false, Color(0.9, 0.2, 0.2))
	_item(&"top_grade_food",  "Top-grade Food",  2.5,  false, false, Color(1.0, 0.8, 0.2))
	_item(&"medicine",        "Medicine",        1.5,  false, false, Color(0.2, 0.7, 0.9))

	# Tier 3 — Advanced
	_item(&"electronics",     "Electronics",     5.0,  false, false, Color(0.2, 0.8, 0.9))
	_item(&"clones",          "Clones",          5.0,  true,  false, Color(0.8, 0.2, 0.5))

	# Tier 4 — High-tech
	_item(&"drones",          "Drones",          10.0, false, false, Color(0.5, 0.5, 0.7))

	# Consumables
	_item(&"population_boost",  "Population Boost",  8.0,  false, true, Color(0.3, 1.0, 0.3))
	_item(&"tax_boost",         "Tax Boost",         16.0, false, true, Color(1.0, 0.9, 0.3))
	_item(&"bandwidth_boost",   "Bandwidth Boost",   13.0, false, true, Color(0.3, 0.6, 1.0))
	_item(&"transcendence",     "Transcendence",     25.0, false, true, Color(1.0, 0.5, 1.0))

static func _item(id: StringName, item_name: String, price: float, illegal: bool, consumable: bool, item_color: Color = Color.WHITE) -> void:
	var d := ItemDef.new()
	d.id = id
	d.name = item_name
	d.standard_price = price
	d.is_illegal = illegal
	d.is_consumable = consumable
	d.color = item_color
	var sprite_path := "res://assets/image/items/%s.png" % id
	if ResourceLoader.exists(sprite_path):
		d.sprite = load(sprite_path)
	elif ResourceLoader.exists("res://assets/image/items/box.png"):
		d.sprite = load("res://assets/image/items/box.png")
	items[id] = d

# ---- Converters ----

static func _register_converters() -> void:
	# Extractors (generators — no inputs)
	_converter(&"mine", "Mine",
		{},
		{&"ore": 2.0},
		{&"metal": 5.0, &"gold": 10.0}, 2.0)

	_converter(&"farm", "Farm",
		{},
		{&"crops": 3.0},
		{&"metal": 3.0, &"gold": 5.0}, 2.0)

	_converter(&"chemical_plant", "Chemical Plant",
		{},
		{&"chemicals": 1.5},
		{&"metal": 5.0, &"gold": 8.0}, 2.0)

	# Tier 1 Producers
	_converter(&"smelter", "Smelter",
		{&"ore": 3.0},
		{&"metal": 1.0},
		{&"machinery": 5.0, &"gold": 15.0})

	_converter(&"food_processor", "Food Processor",
		{&"crops": 2.0},
		{&"food": 1.0},
		{&"machinery": 3.0, &"gold": 10.0})

	_converter(&"drug_lab", "Drug Lab",
		{&"chemicals": 2.0},
		{&"drugs": 1.0},
		{&"machinery": 5.0, &"gold": 20.0})

	_converter(&"fuel_refinery", "Fuel Refinery",
		{&"chemicals": 1.0},
		{&"fuel": 5.0},
		{&"machinery": 3.0, &"gold": 12.0})

	# Tier 2 Producers
	_converter(&"machine_works", "Machine Works",
		{&"metal": 1.0, &"chemicals": 1.0},
		{&"machinery": 1.0},
		{&"machinery": 8.0, &"gold": 30.0})

	_converter(&"weapons_forge", "Weapons Forge",
		{&"metal": 1.0, &"chemicals": 1.0},
		{&"weapons": 1.0},
		{&"machinery": 6.0, &"gold": 25.0})

	_converter(&"organ_lab", "Organ Lab",
		{&"crops": 2.0, &"chemicals": 1.0},
		{&"organs": 1.0},
		{&"machinery": 8.0, &"gold": 25.0})

	_converter(&"gourmet_kitchen", "Gourmet Kitchen",
		{&"food": 1.0, &"chemicals": 1.0},
		{&"top_grade_food": 1.0},
		{&"machinery": 5.0, &"gold": 20.0})

	_converter(&"medicine_lab", "Medicine Lab",
		{&"crops": 1.0, &"chemicals": 1.0},
		{&"medicine": 1.0},
		{&"machinery": 4.0, &"gold": 15.0})

	# Tier 3 Producers
	_converter(&"electronics_lab", "Electronics Lab",
		{&"machinery": 1.0, &"metal": 1.0},
		{&"electronics": 1.0},
		{&"machinery": 10.0, &"gold": 50.0})

	_converter(&"clone_vat", "Clone Vat",
		{&"organs": 2.0},
		{&"clones": 1.0},
		{&"machinery": 15.0, &"gold": 80.0})

	# Tier 4 Producer
	_converter(&"drone_factory", "Drone Factory",
		{&"clones": 1.0, &"machinery": 1.0},
		{&"drones": 1.0},
		{&"machinery": 20.0, &"gold": 100.0})

	# Consumable Assemblers
	_converter(&"pop_center", "Population Center",
		{&"clones": 1.0, &"gold": 2.0},
		{&"population_boost": 1.0},
		{&"machinery": 10.0, &"gold": 40.0})

	_converter(&"tax_office", "Tax Office",
		{&"electronics": 1.0, &"drones": 1.0},
		{&"tax_boost": 1.0},
		{&"machinery": 15.0, &"gold": 60.0})

	_converter(&"bandwidth_hub", "Bandwidth Hub",
		{&"machinery": 1.0, &"drones": 1.0},
		{&"bandwidth_boost": 1.0},
		{&"machinery": 12.0, &"gold": 50.0})

	_converter(&"transcendence_lab", "Transcendence Lab",
		{&"electronics": 1.0, &"drones": 1.0, &"clones": 1.0, &"drugs": 1.0},
		{&"transcendence": 1.0},
		{&"machinery": 25.0, &"gold": 120.0})

static func _converter(id: StringName, conv_name: String, inputs: Dictionary, outputs: Dictionary, cost: Dictionary, dur_loss: float = 5.0, rep_cost: float = 0.2) -> void:
	var d := ConverterDef.new()
	d.id = id
	d.name = conv_name
	d.inputs = inputs
	d.outputs = outputs
	d.creation_cost = cost
	d.durability_loss = dur_loss
	d.repair_cost = rep_cost
	converters[id] = d

# ---- Wishes ----

static func _register_wishes() -> void:
	# Sustenance: top_grade_food (9x), food (3x), crops (1x) — processing pays off
	_wish(&"sustenance", "Sustenance", [&"top_grade_food", &"food", &"crops"], 0.10, true,
		{&"top_grade_food": 9.0, &"food": 3.0, &"crops": 1.0})
	_wish(&"tech",       "Technology", [&"electronics", &"machinery", &"metal"], 0.05, false)
	# Comfort: drugs (illegal) are 5x more effective than medicine
	_wish(&"comfort",    "Comfort",    [&"drugs", &"medicine", &"top_grade_food", &"machinery"], 0.04, false,
		{&"drugs": 5.0, &"medicine": 2.0, &"top_grade_food": 3.0})
	# Biotech: clones (illegal) are best, organs (illegal) next, medicine is legal fallback
	_wish(&"biotech",    "Biotech",    [&"clones", &"organs", &"medicine"], 0.03, false,
		{&"clones": 4.0, &"organs": 2.0})
	_wish(&"luxury",     "Luxury",     [&"electronics", &"drones", &"top_grade_food"], 0.04, false)
	# Vice: pure illegal desire — drugs and organs
	_wish(&"vice",       "Vice",       [&"drugs", &"organs", &"clones"], 0.04, false,
		{&"drugs": 1.0, &"organs": 2.0, &"clones": 3.0})
	# Warfare: weapons (legal), drones (legal), clones (illegal) for military
	_wish(&"warfare",    "Warfare",    [&"drones", &"weapons", &"clones"], 0.03, false,
		{&"drones": 3.0, &"clones": 2.0})

static func _wish(id: StringName, wish_name: String, tiers: Array[StringName], amount: float, primary: bool, multipliers: Dictionary = {}) -> void:
	var d := WishDef.new()
	d.id = id
	d.name = wish_name
	d.tiers = tiers
	d.base_amount_per_pop = amount
	d.is_primary = primary
	d.tier_multipliers = multipliers
	wishes[id] = d
