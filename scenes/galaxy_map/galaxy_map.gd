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
@onready var _cargo_layer := %CargoLayer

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

	# Draw active trade routes
	if Settings.show_trade_routes:
		_draw_trade_routes(canvas)

func _draw_trade_routes(canvas: CanvasItem) -> void:
	if not _galaxy:
		return
	var font := ThemeDB.fallback_font
	var font_size := 9
	# Track how many routes per edge (max 2: one above, one below)
	var edge_counts: Dictionary = {}  # edge_key -> int (0 or 1)
	for route: TradeRoute in _galaxy.trade_routes:
		if not route.active:
			continue
		var item_def: ItemDef = GameData.items.get(route.item_id)
		if not item_def:
			continue
		var route_color := Color(item_def.color, 0.5)
		var label_text := "%s %.1ft @%.1f$" % [item_def.name, route.amount_per_turn, route.agreed_price]
		var label_color := Color(item_def.color, 0.8)
		var label_edge_idx := 0
		for i in range(route.path.size() - 1):
			var from_node: PlanetNode = _planet_nodes.get(route.path[i])
			var to_node: PlanetNode = _planet_nodes.get(route.path[i + 1])
			if not from_node or not to_node:
				continue
			var from_pos := from_node.get_center()
			var to_pos := to_node.get_center()
			var lo := mini(route.path[i], route.path[i + 1])
			var hi := maxi(route.path[i], route.path[i + 1])
			var edge_key := "%d-%d" % [lo, hi]
			# Determine side by flow direction: lo->hi goes above, hi->lo goes below
			var goes_forward := route.path[i] == lo
			var side_key := edge_key + ("f" if goes_forward else "b")
			if edge_counts.has(side_key):
				continue  # Already have a route on this side of this edge
			var total: int = edge_counts.get(edge_key + "f", 0) + edge_counts.get(edge_key + "b", 0)
			if total >= 2:
				continue
			edge_counts[side_key] = 1
			var side := -1.0 if goes_forward else 1.0
			var edge_dir := (to_pos - from_pos).normalized()
			var edge_perp := edge_dir.rotated(PI / 2.0)
			var offset := edge_perp * side * 4.0
			var p0 := from_pos + offset
			var p1 := to_pos + offset
			canvas.draw_line(p0, p1, route_color, 1.5)
			# Arrow at midpoint — clear directional chevron
			var mid := (p0 + p1) * 0.5
			var arrow_size := 5.0
			var arrow_tip := mid + edge_dir * arrow_size
			var arrow_base := mid - edge_dir * arrow_size
			var arrow_left := arrow_base + edge_perp * arrow_size * 0.5
			var arrow_right := arrow_base - edge_perp * arrow_size * 0.5
			canvas.draw_colored_polygon(PackedVector2Array([arrow_tip, arrow_left, arrow_right]), route_color)
			# Label aligned along the edge, snug against the line
			if i == label_edge_idx:
				var angle := edge_dir.angle()
				var flipped := angle > PI / 2.0 or angle < -PI / 2.0
				if flipped:
					angle += PI
				# Place label just outside the route line (line is at side*4, add 2px gap)
				var nudge := side * 6.0 if not flipped else side * 6.0
				# For text below the line, account for font ascent
				if (side > 0.0) != flipped:
					nudge += side * font_size * 0.8
				var label_pos := mid + edge_perp * nudge
				var text_size := font.get_string_size(label_text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
				# Center text along the edge direction (in rotated space, shift left by half width)
				canvas.draw_set_transform(label_pos, angle)
				canvas.draw_string(font, Vector2(-text_size.x * 0.5, 0), label_text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, label_color)
				canvas.draw_set_transform(Vector2.ZERO, 0.0)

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
	_cargo_layer.position = _pan_offset
	_cargo_layer.scale = Vector2(_zoom, _zoom)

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

func refresh_planet_stats() -> void:
	if not _galaxy:
		return
	for id: int in _planet_nodes:
		var planet := _galaxy.get_planet(id)
		var node: PlanetNode = _planet_nodes[id]
		if planet:
			node.update_stats(planet.population, planet.satisfaction)
	_routes_layer.queue_redraw()

func animate_cargo(moves: Array[Dictionary]) -> void:
	if moves.is_empty():
		return
	var tweens: Array = []
	for move: Dictionary in moves:
		var from_node: PlanetNode = _planet_nodes.get(move.from_id)
		var to_node: PlanetNode = _planet_nodes.get(move.to_id)
		if not from_node or not to_node:
			continue
		var item_def: ItemDef = GameData.items.get(move.item_id)
		if not item_def:
			continue
		var dot := _CargoCircle.new(item_def.color)
		_cargo_layer.add_child(dot)
		dot.position = from_node.get_center()
		var tw := create_tween()
		tw.tween_property(dot, "position", to_node.get_center(), 0.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tw.tween_callback(dot.queue_free)
		tweens.append(tw)
	if not tweens.is_empty():
		await tweens.back().finished

class _CargoCircle extends Control:
	var _color: Color
	func _init(c: Color) -> void:
		_color = c
		custom_minimum_size = Vector2(8, 8)
		size = custom_minimum_size
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		draw_circle(Vector2(4, 4), 4.0, _color)
		draw_circle(Vector2(4, 4), 6.0, Color(_color, 0.2))
