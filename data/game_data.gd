class_name GameData
extends RefCounted

# Centralised registry for all items and converters.
# Call GameData.load_all() at startup to populate.

static var items: Dictionary = {}       # id -> ItemDef
static var converters: Dictionary = {}  # id -> ConverterDef
static var _loaded: bool = false

static func load_all() -> void:
	if _loaded:
		return
	_register_items()
	_register_converters()
	_loaded = true

# ---- Items ----

static func _register_items() -> void:
	_item(&"gold",          "Gold",           1.0,  false)
	_item(&"ore",           "Ore",            0.2,  false)
	_item(&"refined_metal", "Refined Metal",  0.5,  false)
	_item(&"cogs",          "Cogs",           0.8,  false)
	_item(&"machinery",     "Machinery",      2.0,  false)
	_item(&"crops",         "Crops",          0.3,  false)
	_item(&"food",          "Top-grade Food", 1.5,  false)
	_item(&"clones",        "Clones",         5.0,  true)
	_item(&"organs",        "Organs",         3.0,  true)
	_item(&"electronics",   "Electronics",    1.2,  false)

static func _item(id: StringName, item_name: String, price: float, illegal: bool) -> void:
	var d := ItemDef.new()
	d.id = id
	d.name = item_name
	d.standard_price = price
	d.is_illegal = illegal
	items[id] = d

# ---- Converters ----

static func _register_converters() -> void:
	_converter(&"mine", "Mine",
		{},
		{&"ore": 2.0},
		{&"cogs": 5.0, &"gold": 10.0})

	_converter(&"farm", "Farm",
		{},
		{&"crops": 3.0},
		{&"cogs": 3.0, &"gold": 5.0})

	_converter(&"ore_refinery", "Ore Refinery",
		{&"ore": 4.0, &"gold": 1.0},
		{&"refined_metal": 2.0},
		{&"cogs": 10.0, &"machinery": 10.0, &"gold": 30.0})

	_converter(&"cog_factory", "Cog Factory",
		{&"refined_metal": 2.0},
		{&"cogs": 3.0},
		{&"machinery": 5.0, &"gold": 20.0})

	_converter(&"machine_works", "Machine Works",
		{&"cogs": 3.0, &"refined_metal": 1.0},
		{&"machinery": 1.0},
		{&"machinery": 10.0, &"gold": 50.0})

	_converter(&"food_processor", "Food Processor",
		{&"crops": 3.0, &"gold": 0.5},
		{&"food": 1.0},
		{&"machinery": 5.0, &"gold": 15.0})

	_converter(&"electronics_lab", "Electronics Lab",
		{&"refined_metal": 1.0, &"cogs": 1.0},
		{&"electronics": 1.0},
		{&"machinery": 10.0, &"gold": 40.0})

	_converter(&"clone_vat", "Clone Vat",
		{&"organs": 2.0, &"gold": 3.0},
		{&"clones": 1.0},
		{&"machinery": 20.0, &"gold": 100.0})

	# Consumers (items -> gold sinks, creating demand)
	_converter(&"population_center", "Population Center",
		{&"food": 1.0, &"electronics": 0.5},
		{&"gold": 3.0},
		{&"machinery": 5.0, &"gold": 20.0})

	_converter(&"military_base", "Military Base",
		{&"machinery": 1.0, &"refined_metal": 0.5},
		{&"gold": 4.0},
		{&"machinery": 10.0, &"gold": 40.0})

	_converter(&"luxury_market", "Luxury Market",
		{&"clones": 1.0, &"food": 0.5},
		{&"gold": 10.0},
		{&"machinery": 15.0, &"gold": 60.0})

	_converter(&"construction_yard", "Construction Yard",
		{&"cogs": 2.0, &"refined_metal": 1.0},
		{&"gold": 3.0},
		{&"machinery": 8.0, &"gold": 30.0})

static func _converter(id: StringName, conv_name: String, inputs: Dictionary, outputs: Dictionary, cost: Dictionary) -> void:
	var d := ConverterDef.new()
	d.id = id
	d.name = conv_name
	d.inputs = inputs
	d.outputs = outputs
	d.creation_cost = cost
	converters[id] = d
