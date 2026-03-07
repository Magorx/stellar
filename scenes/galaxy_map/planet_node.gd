class_name PlanetNode
extends Control

signal clicked(planet_id: int)
signal inspected(planet_id: int)
signal hovered(planet_id: int)
signal unhovered(planet_id: int)

const RADIUS := 18.0
const COLOR_NORMAL := Color(0.2, 0.8, 0.9, 0.9)
const COLOR_ADJACENT := Color(0.3, 0.9, 0.5, 0.7)
const COLOR_CURRENT := Color(0.1, 1.0, 0.8, 1.0)
const COLOR_DEFAULT := Color(0.4, 0.5, 0.6, 0.6)
const PULSE_SPEED := 3.0
const LABEL_COLOR := Color(0.6, 0.9, 0.7, 0.85)

var planet_id: int = -1
var planet_name: String = ""
var is_current: bool = false
var is_adjacent: bool = false
var _hover: bool = false
var _press_start := Vector2.ZERO
var _pressed := false
var _pulse_time: float = 0.0
var archetype_color := Color(0.5, 0.6, 0.7)
var _ring_count: int = 2

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size = Vector2(RADIUS * 2 + 4, RADIUS * 2 + 20)
	size = custom_minimum_size
	pivot_offset = size / 2.0

func setup(p_id: int, p_name: String, map_position: Vector2, converter_ids: Array[StringName] = []) -> void:
	planet_id = p_id
	planet_name = p_name
	position = map_position - size / 2.0
	_determine_archetype(converter_ids)

func _determine_archetype(converter_ids: Array[StringName]) -> void:
	var has_mine := &"mine" in converter_ids
	var has_farm := &"farm" in converter_ids
	var has_refinery := &"ore_refinery" in converter_ids or &"cog_factory" in converter_ids
	var has_hightech := &"machine_works" in converter_ids or &"electronics_lab" in converter_ids
	var has_food := &"food_processor" in converter_ids
	var has_clone := &"clone_vat" in converter_ids

	if has_clone:
		archetype_color = Color(0.8, 0.2, 0.3)
		_ring_count = 3
	elif has_hightech:
		archetype_color = Color(0.5, 0.4, 0.9)
		_ring_count = 3
	elif has_farm and has_food:
		archetype_color = Color(0.6, 0.8, 0.2)
		_ring_count = 2
	elif has_refinery:
		archetype_color = Color(0.6, 0.6, 0.7)
		_ring_count = 2
	elif has_farm:
		archetype_color = Color(0.3, 0.8, 0.3)
		_ring_count = 1
	elif has_mine:
		archetype_color = Color(0.8, 0.5, 0.2)
		_ring_count = 1
	else:
		archetype_color = Color(0.5, 0.6, 0.7)
		_ring_count = 2

func set_state(current: bool, adjacent: bool) -> void:
	is_current = current
	is_adjacent = adjacent
	queue_redraw()

func _process(delta: float) -> void:
	if is_current or _hover:
		_pulse_time += delta
		queue_redraw()

func _draw() -> void:
	var center := size / 2.0
	var state_color: Color
	if is_current:
		state_color = COLOR_CURRENT
	elif is_adjacent:
		state_color = COLOR_ADJACENT
	elif _hover:
		state_color = COLOR_NORMAL
	else:
		state_color = COLOR_DEFAULT

	# Outer glow — tinted by archetype
	var glow_alpha := 0.15
	if is_current:
		glow_alpha = 0.12 + 0.08 * sin(_pulse_time * PULSE_SPEED)
	elif _hover:
		glow_alpha = 0.2
	draw_circle(center, RADIUS + 8, Color(archetype_color, glow_alpha))

	# Main circle — blend archetype with state
	var blended := archetype_color.lerp(state_color, 0.4)
	draw_circle(center, RADIUS, blended)

	# Archetype ring patterns
	for i in _ring_count:
		var ring_r: float = RADIUS * (0.5 + 0.2 * i)
		var arc_start: float = TAU * 0.1 * i
		var arc_len: float = TAU * 0.4
		draw_arc(center, ring_r, arc_start, arc_start + arc_len, 24, Color(archetype_color, 0.25), 1.0)

	# Inner highlight
	draw_circle(center - Vector2(3, 3), RADIUS * 0.35, Color(1, 1, 1, 0.2))

	# Current planet ring
	if is_current:
		var ring_r: float = RADIUS + 4 + 2.0 * sin(_pulse_time * PULSE_SPEED)
		draw_arc(center, ring_r, 0, TAU, 48, Color(COLOR_CURRENT, 0.6), 1.5)

	# Label below
	var font := ThemeDB.fallback_font
	var font_size := 11
	var text_size := font.get_string_size(planet_name, HORIZONTAL_ALIGNMENT_CENTER, -1, font_size)
	var text_pos := Vector2(center.x - text_size.x / 2.0, size.y + 12)
	draw_string(font, text_pos, planet_name, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, LABEL_COLOR)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_pressed = true
				_press_start = mb.global_position
			elif _pressed:
				_pressed = false
				if mb.global_position.distance_to(_press_start) < 5.0:
					clicked.emit(planet_id)
				accept_event()
		elif mb.button_index == MOUSE_BUTTON_RIGHT and not mb.pressed:
			inspected.emit(planet_id)
			accept_event()
	# Don't consume motion events — let galaxy map handle panning

func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_ENTER:
		_hover = true
		hovered.emit(planet_id)
		queue_redraw()
	elif what == NOTIFICATION_MOUSE_EXIT:
		_hover = false
		unhovered.emit(planet_id)
		queue_redraw()

func get_center() -> Vector2:
	return position + size / 2.0
