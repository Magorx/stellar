class_name EventSystem
extends RefCounted

# Event type constants
const BOOM := &"boom"
const BUST := &"bust"
const SUPPLY_SURGE := &"supply_surge"
const SHORTAGE := &"shortage"
const EMBARGO := &"embargo"
const GOLD_RUSH := &"gold_rush"

# Per-planet per-turn probabilities
static var EVENT_CHANCES: Dictionary = {}

static func _get_event_chances() -> Dictionary:
	if EVENT_CHANCES.is_empty():
		EVENT_CHANCES = {
			BOOM: 0.08,
			BUST: 0.08,
			SUPPLY_SURGE: 0.05,
			SHORTAGE: 0.05,
			EMBARGO: 0.03,
			GOLD_RUSH: 0.03,
		}
	return EVENT_CHANCES

## Process events for all planets. Returns array of notification strings.
static func process_events(galaxy: Galaxy) -> Array[String]:
	var notifications: Array[String] = []

	# Tick down existing events and expire
	for planet: Planet in galaxy.get_all_planets():
		_tick_events(planet)

	# Roll for new events
	var chances := _get_event_chances()
	for planet: Planet in galaxy.get_all_planets():
		for event_type: StringName in chances:
			if randf() < chances[event_type]:
				var msg := _create_event(planet, event_type)
				if not msg.is_empty():
					notifications.append(msg)

	return notifications

## Decrement turns_remaining on active events, remove expired ones, undo temporary effects.
static func _tick_events(planet: Planet) -> void:
	var i := planet.active_events.size() - 1
	while i >= 0:
		var evt: Dictionary = planet.active_events[i]
		evt["turns_remaining"] -= 1
		if evt["turns_remaining"] <= 0:
			_expire_event(planet, evt)
			planet.active_events.remove_at(i)
		i -= 1

static func _expire_event(planet: Planet, evt: Dictionary) -> void:
	var item_id: StringName = evt.get("item_id", &"")
	match evt["type"]:
		BOOM:
			# Remove the temporary price offset boost
			if planet.price_offsets.has(item_id):
				planet.price_offsets[item_id] -= evt["magnitude"]
		BUST:
			# Remove the temporary price offset drop
			if planet.price_offsets.has(item_id):
				planet.price_offsets[item_id] += evt["magnitude"]
		EMBARGO:
			# Restore legality
			if planet.laws.has(item_id):
				planet.laws.erase(item_id)

static func _create_event(planet: Planet, event_type: StringName) -> String:
	# Pick a random non-gold item
	var item_ids: Array = []
	for id: StringName in GameData.items:
		if id != &"gold" and not GameData.items[id].is_consumable:
			item_ids.append(id)
	var item_id: StringName = item_ids[randi() % item_ids.size()]
	var item_name: String = GameData.items[item_id].name
	var pname: String = planet.planet_name

	# Check if planet already has an event of the same type for the same item
	for evt: Dictionary in planet.active_events:
		if evt["type"] == event_type and evt.get("item_id", &"") == item_id:
			return ""

	var duration := randi_range(2, 4)

	match event_type:
		BOOM:
			var mag: float = randf_range(0.15, 0.35)
			planet.price_offsets[item_id] = planet.price_offsets.get(item_id, 1.0) + mag
			planet.active_events.append({"type": BOOM, "item_id": item_id, "turns_remaining": duration, "magnitude": mag})
			return "%s boom on %s! (+%.0f%% for %d turns)" % [item_name, pname, mag * 100, duration]
		BUST:
			var mag: float = randf_range(0.15, 0.35)
			planet.price_offsets[item_id] = planet.price_offsets.get(item_id, 1.0) - mag
			planet.active_events.append({"type": BUST, "item_id": item_id, "turns_remaining": duration, "magnitude": mag})
			return "%s crash on %s! (-%.0f%% for %d turns)" % [item_name, pname, mag * 100, duration]
		SUPPLY_SURGE:
			var stock := planet.inventory.get_amount(item_id)
			var bonus: float = snapped(stock * randf_range(0.5, 1.5), 0.1)
			bonus = maxf(bonus, 2.0)
			planet.inventory.add(item_id, bonus)
			# No duration — instant effect
			return "%s supply surge on %s! (+%.1ft)" % [item_name, pname, bonus]
		SHORTAGE:
			var stock := planet.inventory.get_amount(item_id)
			if stock < 1.0:
				return ""
			var loss_frac: float = randf_range(0.3, 0.7)
			var loss: float = snapped(stock * loss_frac, 0.1)
			planet.inventory.remove(item_id, loss)
			return "%s shortage on %s! (-%.1ft)" % [item_name, pname, loss]
		EMBARGO:
			# Don't embargo items that are already illegal
			if not planet.is_item_legal(item_id):
				return ""
			planet.laws[item_id] = {"legal_override": false}
			planet.active_events.append({"type": EMBARGO, "item_id": item_id, "turns_remaining": duration, "magnitude": 0.0})
			return "Trade embargo on %s at %s! (%d turns)" % [item_name, pname, duration]
		GOLD_RUSH:
			var bonus: float = snapped(randf_range(5.0, 20.0), 0.1)
			planet.inventory.add(&"gold", bonus)
			return "Gold rush on %s! (+%.1f gold)" % [pname, bonus]

	return ""

## Randomize per-turn price noise for all planets.
static func randomize_price_noise(galaxy: Galaxy) -> void:
	for planet: Planet in galaxy.get_all_planets():
		for item_id: StringName in GameData.items:
			planet.price_noise[item_id] = randf_range(0.92, 1.08)
