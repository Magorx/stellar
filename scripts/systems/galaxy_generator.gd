class_name GalaxyGenerator
extends RefCounted

const MIN_PLANETS := 8
const MAX_PLANETS := 14
const MAP_SIZE := 800.0
const MIN_DISTANCE := 120.0
const MAX_ADJACENCY_DISTANCE := 300.0
const MIN_ADJACENCIES := 2

# Population settings per archetype: {pop, max_pop}
const ARCHETYPE_POPULATION := {
	"mining": {"pop": 8.0, "max_pop": 12.0},
	"farming": {"pop": 12.0, "max_pop": 18.0},
	"industrial": {"pop": 10.0, "max_pop": 15.0},
	"high_tech": {"pop": 15.0, "max_pop": 22.0},
	"agri_processing": {"pop": 10.0, "max_pop": 15.0},
	"black_market": {"pop": 6.0, "max_pop": 10.0},
	"metropolis": {"pop": 18.0, "max_pop": 28.0},
	"frontier": {"pop": 6.0, "max_pop": 10.0},
	"refinery": {"pop": 8.0, "max_pop": 12.0},
	"pharma": {"pop": 10.0, "max_pop": 16.0},
	"military": {"pop": 12.0, "max_pop": 18.0},
	"resort": {"pop": 14.0, "max_pop": 22.0},
	"research": {"pop": 10.0, "max_pop": 15.0},
}

# Cultural wish pools per archetype.
# Each entry: [wish_id, amount_per_pop, weight]
const CULTURAL_WISH_POOLS := {
	"mining": [[&"tech", 0.04, 3], [&"comfort", 0.03, 2]],
	"farming": [[&"comfort", 0.03, 3], [&"tech", 0.04, 1]],
	"industrial": [[&"tech", 0.04, 3], [&"warfare", 0.03, 2]],
	"high_tech": [[&"tech", 0.05, 3], [&"luxury", 0.04, 2]],
	"agri_processing": [[&"comfort", 0.03, 3], [&"biotech", 0.03, 1]],
	"black_market": [[&"vice", 0.04, 3], [&"warfare", 0.03, 2]],
	"metropolis": [[&"luxury", 0.04, 3], [&"vice", 0.03, 2], [&"comfort", 0.03, 1]],
	"frontier": [[&"comfort", 0.03, 3], [&"tech", 0.03, 1]],
	"refinery": [[&"tech", 0.04, 3], [&"comfort", 0.03, 1]],
	"pharma": [[&"biotech", 0.04, 3], [&"comfort", 0.03, 2]],
	"military": [[&"warfare", 0.05, 3], [&"tech", 0.03, 2]],
	"resort": [[&"luxury", 0.04, 3], [&"vice", 0.04, 2]],
	"research": [[&"tech", 0.05, 3], [&"biotech", 0.04, 2]],
}

# Archetype spawn weights (higher = more likely)
const ARCHETYPE_WEIGHTS := {
	"mining": 3,
	"farming": 3,
	"industrial": 3,
	"high_tech": 2,
	"agri_processing": 2,
	"black_market": 3,
	"metropolis": 2,
	"frontier": 2,
	"refinery": 2,
	"pharma": 2,
	"military": 2,
	"resort": 1,
	"research": 1,
}

# Initial reputation range per archetype: [min, max]
const ARCHETYPE_REPUTATION := {
	"mining": [-10.0, 10.0],
	"farming": [20.0, 40.0],
	"industrial": [-10.0, 10.0],
	"high_tech": [10.0, 30.0],
	"agri_processing": [20.0, 40.0],
	"black_market": [-60.0, -40.0],
	"metropolis": [10.0, 30.0],
	"frontier": [-20.0, 0.0],
	"refinery": [-10.0, 10.0],
	"pharma": [10.0, 30.0],
	"military": [-20.0, 5.0],
	"resort": [20.0, 40.0],
	"research": [15.0, 35.0],
}

# Planet name parts for generation
const PREFIXES := ["Nova", "Kra", "Zel", "Ori", "Ven", "Tar", "Xen", "Sol",
	"Ash", "Bor", "Cyr", "Dex", "Eri", "Fen", "Gal", "Hel", "Ion", "Jax"]
const SUFFIXES := ["thos", "prime", "ium", "ara", "onis", "ux", "ion",
	"heim", "dar", "vex", "nis", "tor", "lis", "rak", "phos", "zar"]

# Planet archetypes: define what converters and starting resources each type gets
const ARCHETYPES := {
	"mining": {
		"converters": [&"mine", &"smelter"],
		"stock": {&"ore": 15.0, &"gold": 5.0, &"metal": 3.0}
	},
	"farming": {
		"converters": [&"farm", &"food_processor", &"gourmet_kitchen"],
		"stock": {&"crops": 12.0, &"gold": 5.0, &"food": 3.0, &"chemicals": 2.0}
	},
	"industrial": {
		"converters": [&"chemical_plant", &"smelter", &"machine_works", &"weapons_forge", &"fuel_refinery"],
		"stock": {&"ore": 8.0, &"metal": 4.0, &"gold": 10.0, &"chemicals": 5.0, &"machinery": 3.0, &"fuel": 2.0}
	},
	"high_tech": {
		"converters": [&"machine_works", &"electronics_lab", &"drone_factory"],
		"stock": {&"metal": 5.0, &"machinery": 3.0, &"gold": 15.0, &"chemicals": 3.0, &"electronics": 2.0}
	},
	"agri_processing": {
		"converters": [&"farm", &"food_processor", &"medicine_lab"],
		"stock": {&"crops": 10.0, &"food": 3.0, &"gold": 8.0, &"chemicals": 3.0}
	},
	"black_market": {
		"converters": [&"organ_lab", &"clone_vat", &"drug_lab"],
		"stock": {&"organs": 6.0, &"clones": 2.0, &"gold": 20.0, &"chemicals": 5.0, &"crops": 4.0}
	},
	"metropolis": {
		"converters": [&"pop_center", &"tax_office", &"bandwidth_hub"],
		"stock": {&"food": 8.0, &"electronics": 5.0, &"machinery": 3.0, &"metal": 3.0, &"gold": 25.0}
	},
	"frontier": {
		"converters": [&"mine", &"farm", &"smelter", &"food_processor"],
		"stock": {&"ore": 8.0, &"crops": 6.0, &"gold": 3.0, &"metal": 2.0, &"food": 2.0}
	},
	"refinery": {
		"converters": [&"mine", &"chemical_plant", &"smelter", &"fuel_refinery"],
		"stock": {&"ore": 10.0, &"chemicals": 4.0, &"gold": 8.0, &"metal": 3.0, &"fuel": 2.0}
	},
	"pharma": {
		"converters": [&"farm", &"chemical_plant", &"medicine_lab", &"drug_lab"],
		"stock": {&"crops": 8.0, &"chemicals": 5.0, &"gold": 10.0, &"medicine": 2.0}
	},
	"military": {
		"converters": [&"mine", &"machine_works", &"weapons_forge"],
		"stock": {&"ore": 10.0, &"metal": 5.0, &"chemicals": 4.0, &"gold": 12.0, &"weapons": 3.0, &"machinery": 2.0}
	},
	"resort": {
		"converters": [&"farm", &"gourmet_kitchen", &"drug_lab"],
		"stock": {&"crops": 6.0, &"food": 5.0, &"chemicals": 4.0, &"gold": 15.0, &"drugs": 2.0}
	},
	"research": {
		"converters": [&"chemical_plant", &"electronics_lab", &"medicine_lab"],
		"stock": {&"chemicals": 5.0, &"metal": 4.0, &"machinery": 3.0, &"gold": 12.0, &"electronics": 2.0, &"medicine": 1.0}
	},
}

static func generate(rng: RandomNumberGenerator = null) -> Galaxy:
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()

	GameData.load_all()

	var galaxy := Galaxy.new()
	var count := rng.randi_range(MIN_PLANETS, MAX_PLANETS)
	var positions := _generate_positions(rng, count)
	var archetype_keys := ARCHETYPES.keys()

	for i in positions.size():
		var planet := Planet.new()
		planet.id = i
		planet.planet_name = _generate_name(rng)
		planet.position = positions[i]

		# Assign archetype (weighted)
		var arch_key: String = _pick_weighted_archetype(archetype_keys, rng)
		planet.archetype = arch_key
		var arch: Dictionary = ARCHETYPES[arch_key]
		for cid: StringName in arch["converters"]:
			planet.converter_ids.append(cid)
			planet.converter_durability[cid] = rng.randf_range(40.0, ConverterRunner.DURABILITY_MAX)
		for item_id: StringName in arch["stock"]:
			planet.inventory.add(item_id, arch["stock"][item_id])

		# Initial reputation
		var rep_range: Array = ARCHETYPE_REPUTATION[arch_key]
		planet.reputation = rng.randf_range(rep_range[0], rep_range[1])
		planet.conviction = absf(planet.reputation) * 0.3

		# Population & civ wishes
		_generate_civ_wishes(planet, arch_key, rng)

		# Per-planet price personality: each item gets a persistent offset
		for item_id: StringName in GameData.items:
			planet.price_offsets[item_id] = rng.randf_range(0.85, 1.15)

		galaxy.planets[i] = planet

	_ensure_all_extractors(galaxy, rng)
	_add_fuel_refineries(galaxy, rng)
	_generate_adjacencies(galaxy)
	_ensure_connected(galaxy)
	return galaxy

static func _generate_positions(rng: RandomNumberGenerator, count: int) -> Array[Vector2]:
	var positions: Array[Vector2] = []
	var attempts := 0
	while positions.size() < count and attempts < 1000:
		var candidate := Vector2(
			rng.randf_range(50, MAP_SIZE - 50),
			rng.randf_range(50, MAP_SIZE - 50)
		)
		var valid := true
		for existing in positions:
			if candidate.distance_to(existing) < MIN_DISTANCE:
				valid = false
				break
		if valid:
			positions.append(candidate)
		attempts += 1
	return positions

static func _generate_adjacencies(galaxy: Galaxy) -> void:
	var planets: Array = galaxy.get_all_planets()
	# Connect planets within MAX_ADJACENCY_DISTANCE
	for i in planets.size():
		for j in range(i + 1, planets.size()):
			var a: Planet = planets[i]
			var b: Planet = planets[j]
			if a.position.distance_to(b.position) <= MAX_ADJACENCY_DISTANCE:
				if a.id not in b.adjacent_ids:
					b.adjacent_ids.append(a.id)
				if b.id not in a.adjacent_ids:
					a.adjacent_ids.append(b.id)

	# Ensure minimum connectivity: each planet has at least MIN_ADJACENCIES neighbors
	for planet: Planet in planets:
		while planet.adjacent_ids.size() < MIN_ADJACENCIES:
			var closest_id := _find_closest_unconnected(planet, galaxy)
			if closest_id < 0:
				break
			planet.adjacent_ids.append(closest_id)
			galaxy.get_planet(closest_id).adjacent_ids.append(planet.id)

static func _ensure_connected(galaxy: Galaxy) -> void:
	var planets: Array = galaxy.get_all_planets()
	if planets.is_empty():
		return
	# BFS to find connected components
	var visited: Dictionary = {}
	var components: Array[Array] = []
	for planet: Planet in planets:
		if planet.id in visited:
			continue
		var component: Array = []
		var queue: Array = [planet.id]
		visited[planet.id] = true
		while not queue.is_empty():
			var current_id: int = queue.pop_front()
			component.append(current_id)
			for adj_id: int in galaxy.get_planet(current_id).adjacent_ids:
				if adj_id not in visited:
					visited[adj_id] = true
					queue.append(adj_id)
		components.append(component)

	if components.size() <= 1:
		return

	# Connect each component to the first by finding closest pair
	var main_component: Array = components[0]
	for i in range(1, components.size()):
		var other: Array = components[i]
		var best_a_id := -1
		var best_b_id := -1
		var best_dist := INF
		for a_id: int in main_component:
			var a_pos: Vector2 = galaxy.get_planet(a_id).position
			for b_id: int in other:
				var d := a_pos.distance_to(galaxy.get_planet(b_id).position)
				if d < best_dist:
					best_dist = d
					best_a_id = a_id
					best_b_id = b_id
		if best_a_id >= 0:
			galaxy.get_planet(best_a_id).adjacent_ids.append(best_b_id)
			galaxy.get_planet(best_b_id).adjacent_ids.append(best_a_id)
			main_component.append_array(other)

static func _find_closest_unconnected(planet: Planet, galaxy: Galaxy) -> int:
	var best_id := -1
	var best_dist := INF
	for other: Planet in galaxy.get_all_planets():
		if other.id == planet.id or other.id in planet.adjacent_ids:
			continue
		var d := planet.position.distance_to(other.position)
		if d < best_dist:
			best_dist = d
			best_id = other.id
	return best_id

static func _generate_civ_wishes(planet: Planet, arch_key: String, rng: RandomNumberGenerator) -> void:
	var pop_data: Dictionary = ARCHETYPE_POPULATION[arch_key]
	planet.population = pop_data["pop"]
	planet.base_max_population = pop_data["max_pop"]
	planet.max_population = pop_data["max_pop"]

	# Sustenance is universal
	planet.civ_wishes.append({"wish_id": &"sustenance", "amount_per_pop": 0.10})

	# Pick 1-2 cultural wishes weighted by archetype
	var pool: Array = CULTURAL_WISH_POOLS[arch_key].duplicate()
	var num_picks: int = rng.randi_range(1, 2)
	for _i in num_picks:
		if pool.is_empty():
			break
		var total_weight := 0
		for entry: Array in pool:
			total_weight += entry[2]
		var roll := rng.randi_range(1, total_weight)
		var cumulative := 0
		for j in pool.size():
			cumulative += pool[j][2]
			if roll <= cumulative:
				planet.civ_wishes.append({"wish_id": pool[j][0], "amount_per_pop": pool[j][1]})
				pool.remove_at(j)
				break

static func _pick_weighted_archetype(keys: Array, rng: RandomNumberGenerator) -> String:
	var total := 0
	for key: String in keys:
		total += ARCHETYPE_WEIGHTS.get(key, 1)
	var roll := rng.randi_range(1, total)
	var cumulative := 0
	for key: String in keys:
		cumulative += ARCHETYPE_WEIGHTS.get(key, 1)
		if roll <= cumulative:
			return key
	return keys[0]

## Give 50% chance of fuel_refinery to planets with chemical_plant that don't already have one.
static func _add_fuel_refineries(galaxy: Galaxy, rng: RandomNumberGenerator) -> void:
	for planet: Planet in galaxy.get_all_planets():
		if &"fuel_refinery" in planet.converter_ids:
			continue
		if &"chemical_plant" in planet.converter_ids and rng.randf() < 0.5:
			planet.converter_ids.append(&"fuel_refinery")
			planet.converter_durability[&"fuel_refinery"] = rng.randf_range(40.0, ConverterRunner.DURABILITY_MAX)
			planet.inventory.add(&"fuel", 1.0)

static func _ensure_all_extractors(galaxy: Galaxy, rng: RandomNumberGenerator) -> void:
	# Extractors are converters with no inputs — every type must exist on at least one planet.
	var extractor_ids: Array[StringName] = [&"mine", &"farm", &"chemical_plant"]
	for ext_id: StringName in extractor_ids:
		var found := false
		for planet: Planet in galaxy.get_all_planets():
			if ext_id in planet.converter_ids:
				found = true
				break
		if not found:
			# Pick a random planet and add the missing extractor
			var planets: Array = galaxy.get_all_planets()
			var target: Planet = planets[rng.randi_range(0, planets.size() - 1)]
			target.converter_ids.append(ext_id)
			target.converter_durability[ext_id] = rng.randf_range(40.0, ConverterRunner.DURABILITY_MAX)

static func _generate_name(rng: RandomNumberGenerator) -> String:
	var prefix: String = PREFIXES[rng.randi_range(0, PREFIXES.size() - 1)]
	var suffix: String = SUFFIXES[rng.randi_range(0, SUFFIXES.size() - 1)]
	return prefix + suffix
