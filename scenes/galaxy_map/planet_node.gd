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
const _PlanetColorschemes := preload("res://addons/space_generator/BackgroundGenerator/planet_colorschemes.gd")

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
var _population: float = 0.0
var _satisfaction: float = 1.0
var _reputation: float = 0.0

# Parallax offset applied to labels by galaxy map
var label_parallax_offset := Vector2.ZERO

@onready var _planet_sprite: Sprite2D = %PlanetSprite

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
	_setup_planet_sprite()

func _determine_archetype(converter_ids: Array[StringName]) -> void:
	var has_mine := &"mine" in converter_ids
	var has_farm := &"farm" in converter_ids
	var has_refinery := &"smelter" in converter_ids or &"machine_works" in converter_ids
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

func _setup_planet_sprite() -> void:
	if not _planet_sprite:
		return
	# Deterministic seed from planet_id
	var colorscheme := _PlanetColorschemes.get_colorscheme(archetype_color)
	_planet_sprite.setup_with_seed(float(planet_id) * 3.17, 100, colorscheme)
	# Scale sprite to match RADIUS (100x100 texture, we want RADIUS*2 diameter)
	var sprite_scale := (RADIUS * 2.0) / 100.0
	_planet_sprite.scale = Vector2(sprite_scale, sprite_scale)
	_planet_sprite.position = size / 2.0

func update_stats(pop: float, sat: float, rep: float = 0.0) -> void:
	_population = pop
	_satisfaction = sat
	_reputation = rep
	queue_redraw()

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

	# Planet sprite renders the main circle — no need for draw_circle

	# Archetype ring patterns
	for i in _ring_count:
		var ring_r: float = RADIUS * (0.5 + 0.2 * i)
		var arc_start: float = TAU * 0.1 * i
		var arc_len: float = TAU * 0.4
		draw_arc(center, ring_r, arc_start, arc_start + arc_len, 24, Color(archetype_color, 0.25), 1.0)

	# Current planet ring
	if is_current:
		var ring_r: float = RADIUS + 4 + 2.0 * sin(_pulse_time * PULSE_SPEED)
		draw_arc(center, ring_r, 0, TAU, 48, Color(COLOR_CURRENT, 0.6), 1.5)

	# Reputation ring
	var rep_t: float = (_reputation + 100.0) / 200.0
	var rep_color: Color
	if rep_t >= 0.5:
		var t: float = (rep_t - 0.5) / 0.5
		rep_color = Color(0.5, 0.5, 0.5).lerp(Color(0.2, 0.9, 0.3), t)
	else:
		var t: float = rep_t / 0.5
		rep_color = Color(0.9, 0.2, 0.2).lerp(Color(0.5, 0.5, 0.5), t)
	var rep_alpha: float = clampf(absf(_reputation) / 100.0 * 0.5 + 0.15, 0.15, 0.65)
	draw_arc(center, RADIUS + 2, 0, TAU, 36, Color(rep_color, rep_alpha), 2.0)

	# Population & satisfaction & reputation labels above (with parallax offset)
	var font := ThemeDB.fallback_font
	var p_off := label_parallax_offset
	if Settings.show_population_labels:
		var stat_font_size := 9
		var pop_text := "%.0f" % _population
		var sat_text := "%.0f%%" % (_satisfaction * 100.0)
		var rep_text := "%+.0f" % _reputation
		var sep := " | "
		var full_text := pop_text + sep + sat_text + sep + rep_text
		var full_size := font.get_string_size(full_text, HORIZONTAL_ALIGNMENT_CENTER, -1, stat_font_size)
		var x_cursor: float = center.x - full_size.x / 2.0 + p_off.x
		var y_pos: float = -4.0 + p_off.y
		# Population: green
		var pop_color := Color(0.2, 0.85, 0.3, 0.85)
		draw_string(font, Vector2(x_cursor, y_pos), pop_text, HORIZONTAL_ALIGNMENT_LEFT, -1, stat_font_size, pop_color)
		x_cursor += font.get_string_size(pop_text, HORIZONTAL_ALIGNMENT_LEFT, -1, stat_font_size).x
		# Separator
		var sep_color := Color(0.6, 0.6, 0.6, 0.5)
		draw_string(font, Vector2(x_cursor, y_pos), sep, HORIZONTAL_ALIGNMENT_LEFT, -1, stat_font_size, sep_color)
		x_cursor += font.get_string_size(sep, HORIZONTAL_ALIGNMENT_LEFT, -1, stat_font_size).x
		# Satisfaction
		var sat_color: Color
		if _satisfaction >= 0.5:
			var t: float = (_satisfaction - 0.5) / 0.5
			sat_color = Color(0.9, 0.9, 0.2).lerp(Color(0.2, 0.9, 0.3), t)
		else:
			var t: float = _satisfaction / 0.5
			sat_color = Color(0.9, 0.2, 0.2).lerp(Color(0.9, 0.9, 0.2), t)
		sat_color.a = 0.85
		draw_string(font, Vector2(x_cursor, y_pos), sat_text, HORIZONTAL_ALIGNMENT_LEFT, -1, stat_font_size, sat_color)
		x_cursor += font.get_string_size(sat_text, HORIZONTAL_ALIGNMENT_LEFT, -1, stat_font_size).x
		# Separator
		draw_string(font, Vector2(x_cursor, y_pos), sep, HORIZONTAL_ALIGNMENT_LEFT, -1, stat_font_size, sep_color)
		x_cursor += font.get_string_size(sep, HORIZONTAL_ALIGNMENT_LEFT, -1, stat_font_size).x
		# Reputation
		var rep_t2: float = (_reputation + 100.0) / 200.0
		var rep_label_color: Color
		if rep_t2 >= 0.5:
			var t: float = (rep_t2 - 0.5) / 0.5
			rep_label_color = Color(0.9, 0.9, 0.2).lerp(Color(0.2, 0.9, 0.3), t)
		else:
			var t: float = rep_t2 / 0.5
			rep_label_color = Color(0.9, 0.2, 0.2).lerp(Color(0.9, 0.9, 0.2), t)
		rep_label_color.a = 0.85
		draw_string(font, Vector2(x_cursor, y_pos), rep_text, HORIZONTAL_ALIGNMENT_LEFT, -1, stat_font_size, rep_label_color)

	# Label below (with parallax offset)
	var font_size := 11
	var text_size := font.get_string_size(planet_name, HORIZONTAL_ALIGNMENT_CENTER, -1, font_size)
	var text_pos := Vector2(center.x - text_size.x / 2.0 + p_off.x, size.y + 12 + p_off.y)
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
