class_name GalaxyMap
extends Control

signal planet_clicked(planet_id: int)
signal planet_inspected(planet_id: int)
signal planet_hovered(planet_id: int)
signal planet_unhovered(planet_id: int)
signal travel_finished

const ROUTE_COLOR := Color(0.3, 0.6, 0.5, 0.3)
const ROUTE_COLOR_ADJACENT := Color(0.3, 0.9, 0.5, 0.5)
const BG_COLOR := Color(0.02, 0.03, 0.06, 1.0)
const MAP_PADDING := 60.0
const SHIP_COLOR := Color(1.0, 0.9, 0.3, 0.9)

const PlanetNodeScene := preload("res://scenes/galaxy_map/planet_node.tscn")

var _planet_nodes: Dictionary = {}  # planet_id -> PlanetNode
var _galaxy: Galaxy
var _player_planet_id: int = -1
var _adjacent_ids: Array = []
var _animating := false

# Camera / pan-zoom state
var _zoom: float = 1.0
var _pan_offset := Vector2.ZERO
var _dragging := false
var _drag_start := Vector2.ZERO

# Ship travel animation
var _ship_pos := Vector2.ZERO
var _ship_visible := false

@onready var _routes_layer := %RoutesLayer
@onready var _planets_layer := %PlanetsLayer

func _ready() -> void:
	clip_contents = true
	_planets_layer.mouse_filter = Control.MOUSE_FILTER_PASS

func setup(galaxy: Galaxy, player_planet_id: int) -> void:
	_galaxy = galaxy
	_player_planet_id = player_planet_id
	_adjacent_ids = []
	var current := galaxy.get_planet(player_planet_id)
	if current:
		_adjacent_ids = current.adjacent_ids.duplicate()

	_build_map()

func update_player_position(planet_id: int) -> void:
	_player_planet_id = planet_id
	_adjacent_ids = []
	var current := _galaxy.get_planet(planet_id)
	if current:
		_adjacent_ids = current.adjacent_ids.duplicate()
	_update_planet_states()
	_routes_layer.queue_redraw()

func animate_travel(from_id: int, to_id: int) -> void:
	var from_node: PlanetNode = _planet_nodes.get(from_id)
	var to_node: PlanetNode = _planet_nodes.get(to_id)
	if not from_node or not to_node:
		travel_finished.emit()
		return

	_animating = true
	_ship_visible = true
	_ship_pos = from_node.get_center()
	queue_redraw()

	var tween := create_tween()
	tween.tween_property(self, "_ship_pos", to_node.get_center(), 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_callback(func():
		_ship_visible = false
		_animating = false
		queue_redraw()
		travel_finished.emit()
	)

func is_animating() -> bool:
	return _animating

func _build_map() -> void:
	# Clear existing
	for child in _planets_layer.get_children():
		child.queue_free()
	_planet_nodes.clear()

	# Create planet nodes
	for planet: Planet in _galaxy.get_all_planets():
		var node: PlanetNode = PlanetNodeScene.instantiate()
		_planets_layer.add_child(node)
		node.setup(planet.id, planet.planet_name, planet.position, planet.converter_ids)
		node.clicked.connect(_on_planet_clicked)
		node.inspected.connect(_on_planet_inspected)
		node.hovered.connect(_on_planet_hovered)
		node.unhovered.connect(_on_planet_unhovered)
		_planet_nodes[planet.id] = node

	_update_planet_states()
	_routes_layer.queue_redraw()

func _update_planet_states() -> void:
	for id: int in _planet_nodes:
		var node: PlanetNode = _planet_nodes[id]
		node.set_state(id == _player_planet_id, id in _adjacent_ids)

func _on_planet_clicked(planet_id: int) -> void:
	if _animating:
		return
	planet_clicked.emit(planet_id)

func _on_planet_inspected(planet_id: int) -> void:
	planet_inspected.emit(planet_id)

func _on_planet_hovered(planet_id: int) -> void:
	planet_hovered.emit(planet_id)

func _on_planet_unhovered(planet_id: int) -> void:
	planet_unhovered.emit(planet_id)

## Called by RoutesLayer _draw
func draw_routes(canvas: CanvasItem) -> void:
	if not _galaxy:
		return
	var drawn: Dictionary = {}  # "min_id-max_id" -> true
	for planet: Planet in _galaxy.get_all_planets():
		for adj_id: int in planet.adjacent_ids:
			var key := "%d-%d" % [mini(planet.id, adj_id), maxi(planet.id, adj_id)]
			if key in drawn:
				continue
			drawn[key] = true

			var from_node: PlanetNode = _planet_nodes.get(planet.id)
			var to_node: PlanetNode = _planet_nodes.get(adj_id)
			if not from_node or not to_node:
				continue

			var from_pos := from_node.get_center()
			var to_pos := to_node.get_center()
			var is_player_route := (planet.id == _player_planet_id or adj_id == _player_planet_id)
			var color := ROUTE_COLOR_ADJACENT if is_player_route else ROUTE_COLOR

			# Draw dashed line
			_draw_dashed_line(canvas, from_pos, to_pos, color, 1.0, 6.0, 4.0)

func _draw_dashed_line(canvas: CanvasItem, from: Vector2, to: Vector2, color: Color, width: float, dash: float, gap: float) -> void:
	var dir := (to - from)
	var length := dir.length()
	if length < 0.01:
		return
	dir = dir / length
	var d: float = 0.0
	while d < length:
		var seg_end := minf(d + dash, length)
		canvas.draw_line(from + dir * d, from + dir * seg_end, color, width)
		d = seg_end + gap

func _process(_delta: float) -> void:
	if _ship_visible:
		queue_redraw()

# Pan / zoom input
func _gui_input(event: InputEvent) -> void:
	if _animating:
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			_apply_zoom(1.1, mb.position)
			accept_event()
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			_apply_zoom(0.9, mb.position)
			accept_event()
		elif mb.button_index == MOUSE_BUTTON_LEFT:
			_dragging = mb.pressed
			if mb.pressed:
				_drag_start = mb.position
			accept_event()
	elif event is InputEventMouseMotion and _dragging:
		var mm := event as InputEventMouseMotion
		_pan_offset += mm.relative
		_apply_transform()
		accept_event()
	elif event is InputEventMagnifyGesture:
		var mg := event as InputEventMagnifyGesture
		_apply_zoom(mg.factor, mg.position)
		accept_event()
	elif event is InputEventPanGesture:
		var pg := event as InputEventPanGesture
		# Two-finger vertical pan on trackpad = zoom
		_apply_zoom(1.0 - pg.delta.y * 0.1, pg.position)
		accept_event()

func _apply_zoom(factor: float, around: Vector2) -> void:
	var old_zoom := _zoom
	_zoom = clampf(_zoom * factor, 0.3, 3.0)
	var actual_factor := _zoom / old_zoom
	_pan_offset = around + (_pan_offset - around) * actual_factor
	_apply_transform()

func _apply_transform() -> void:
	_planets_layer.position = _pan_offset
	_planets_layer.scale = Vector2(_zoom, _zoom)
	_routes_layer.position = _pan_offset
	_routes_layer.scale = Vector2(_zoom, _zoom)

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), BG_COLOR)

	# Draw ship icon during travel
	if _ship_visible:
		var screen_pos := _pan_offset + _ship_pos * _zoom
		var s: float = 6.0 * _zoom
		var points := PackedVector2Array([
			screen_pos + Vector2(0, -s),
			screen_pos + Vector2(s * 0.6, s * 0.5),
			screen_pos + Vector2(-s * 0.6, s * 0.5),
		])
		draw_colored_polygon(points, SHIP_COLOR)
		# Glow
		draw_circle(screen_pos, s * 1.5, Color(SHIP_COLOR, 0.15))
