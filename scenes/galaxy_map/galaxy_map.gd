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
const StellarColorscheme := preload("res://addons/space_generator/BackgroundGenerator/StellarColorscheme.tres")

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

# Parallax
const BG_PARALLAX := 0.2
const LABEL_PARALLAX := 0.05

# Background color drift
var _bg_rng := RandomNumberGenerator.new()
var _current_colors: PackedColorArray  # 8 gradient stops
var _target_colors: PackedColorArray
var _drift_turn: int = 0          # current turn within drift cycle
var _drift_duration: int = 60     # turns to reach target
var _live_gradient: GradientTexture1D  # mutable gradient we update each turn

@onready var _background_layer = %BackgroundLayer
@onready var _routes_layer := %RoutesLayer
@onready var _planets_layer := %PlanetsLayer
@onready var _cargo_layer := %CargoLayer

func _ready() -> void:
	clip_contents = true
	_planets_layer.mouse_filter = Control.MOUSE_FILTER_PASS
	_background_layer.visible = Settings.show_space_background

func setup(galaxy: Galaxy, player_planet_id: int) -> void:
	_galaxy = galaxy
	_player_planet_id = player_planet_id
	_adjacent_ids = []
	var current := galaxy.get_planet(player_planet_id)
	if current:
		_adjacent_ids = current.adjacent_ids.duplicate()

	_setup_background()
	_build_map()

func _setup_background() -> void:
	if not _background_layer:
		return
	_background_layer.visible = Settings.show_space_background
	if not Settings.show_space_background:
		return
	# Use deterministic seed from galaxy planet count (stable per galaxy)
	var bg_seed: float = _galaxy.get_all_planets().size() * 7.31
	_bg_rng.seed = int(bg_seed * 1000.0)

	# Initialize mutable gradient from the base Stellar colorscheme
	_live_gradient = GradientTexture1D.new()
	_live_gradient.gradient = StellarColorscheme.gradient.duplicate()
	_current_colors = StellarColorscheme.gradient.colors.duplicate()
	_target_colors = _generate_random_palette()
	_drift_turn = 0
	_drift_duration = _bg_rng.randi_range(30, 100)

	_background_layer.set_colors(_live_gradient, BG_COLOR)
	_background_layer.set_background_color(BG_COLOR)
	_background_layer.get_node("StarStuff").material.set_shader_parameter("reduce_background", true)
	_background_layer.get_node("Nebulae").material.set_shader_parameter("reduce_background", true)
	_background_layer.generate_with_seed(bg_seed)

func _generate_random_palette() -> PackedColorArray:
	# Generate a random 8-stop space palette matching the intensity of StellarColorscheme.
	# The initial palette goes from ~(0.02,0.04,0.08) to ~(0.3,0.7,0.6).
	# We sample the initial palette's brightness per stop and preserve it.
	var ref_colors := StellarColorscheme.gradient.colors
	var hue := _bg_rng.randf()
	var sat := _bg_rng.randf_range(0.4, 0.85)
	# Secondary hue for two-tone variation
	var hue2 := fmod(hue + _bg_rng.randf_range(0.15, 0.4), 1.0)

	var colors := PackedColorArray()
	for i in 8:
		var t := i / 7.0
		# Blend between two hues across the gradient
		var h := lerpf(hue, hue2, t)
		# Match the brightness of the reference palette at this stop
		var ref_v: float = ref_colors[i].get_luminance()
		var c := Color.from_hsv(fmod(h, 1.0), sat * (1.0 - t * 0.3), ref_v * 1.1 + 0.02)
		colors.append(c)
	return colors

func advance_background_drift() -> void:
	if not _background_layer or not _background_layer.visible:
		return
	if not _live_gradient:
		return

	_drift_turn += 1
	var t := clampf(float(_drift_turn) / float(_drift_duration), 0.0, 1.0)

	# Lerp each gradient stop toward target
	var grad := _live_gradient.gradient
	var new_colors := PackedColorArray()
	for i in _current_colors.size():
		new_colors.append(_current_colors[i].lerp(_target_colors[i], t))
	grad.colors = new_colors

	# Update shader references
	_background_layer.set_colors(_live_gradient, BG_COLOR)

	# When we reach the target, pick a new one
	if _drift_turn >= _drift_duration:
		_current_colors = new_colors.duplicate()
		_target_colors = _generate_random_palette()
		_drift_turn = 0
		_drift_duration = _bg_rng.randi_range(30, 100)

func update_player_position(planet_id: int) -> void:
	_player_planet_id = planet_id
	_adjacent_ids = []
	var current := _galaxy.get_planet(planet_id)
	if current:
		_adjacent_ids = current.adjacent_ids.duplicate()
	_update_planet_states()
	_routes_layer.queue_redraw()

func animate_travel(from_id: int, to_id: int, speed_scale: float = 1.0) -> void:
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
	tween.tween_property(self, "_ship_pos", to_node.get_center(), 0.5 / speed_scale).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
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

	# --- Phase 1: Collect active routes and their edge usage ---
	var route_infos: Array[Dictionary] = []
	for route: TradeRoute in _galaxy.trade_routes:
		if not route.active:
			continue
		var item_def: ItemDef = GameData.items.get(route.item_id)
		if not item_def:
			continue
		var edges: Array[Dictionary] = []
		for i in range(route.path.size() - 1):
			var a: int = route.path[i]
			var b: int = route.path[i + 1]
			var lo := mini(a, b)
			var hi := maxi(a, b)
			var side_char := "f" if a == lo else "b"
			edges.append({"edge_key": "%d-%d" % [lo, hi], "side_char": side_char, "hop_from": a, "hop_to": b})
		if not edges.is_empty():
			route_infos.append({"route": route, "item_def": item_def, "edges": edges})

	# --- Phase 2: Greedy lane assignment ---
	var edge_lanes: Dictionary = {}
	var route_lanes: Array[int] = []
	for info: Dictionary in route_infos:
		var lane := 0
		while true:
			var fits := true
			for e: Dictionary in info["edges"]:
				var key: String = e["edge_key"] + ":" + e["side_char"]
				var taken: Array = edge_lanes.get(key, [])
				if lane in taken:
					fits = false
					break
			if fits:
				break
			lane += 1
		route_lanes.append(lane)
		for e: Dictionary in info["edges"]:
			var key: String = e["edge_key"] + ":" + e["side_char"]
			if not edge_lanes.has(key):
				edge_lanes[key] = []
			edge_lanes[key].append(lane)

	# --- Phase 3: Determine outermost lane per edge-side for labeling ---
	var outermost_lane: Dictionary = {}
	for key: String in edge_lanes:
		var lanes: Array = edge_lanes[key]
		var max_lane := 0
		for l: int in lanes:
			if l > max_lane:
				max_lane = l
		outermost_lane[key] = max_lane

	# --- Phase 4: Draw ---
	for ri in route_infos.size():
		var info: Dictionary = route_infos[ri]
		var route: TradeRoute = info["route"]
		var item_def: ItemDef = info["item_def"]
		var lane: int = route_lanes[ri]
		var route_color := Color(item_def.color, 0.5)
		var label_text := "%s %.1ft @%.1f$" % [item_def.name, route.amount_per_turn, route.agreed_price]
		var label_color := Color(item_def.color, 0.8)
		var label_drawn := false
		for e: Dictionary in info["edges"]:
			var from_node: PlanetNode = _planet_nodes.get(e["hop_from"])
			var to_node: PlanetNode = _planet_nodes.get(e["hop_to"])
			if not from_node or not to_node:
				continue
			var from_pos := from_node.get_center()
			var to_pos := to_node.get_center()
			var flow_dir := (to_pos - from_pos).normalized()
			var canonical_perp: Vector2
			if e["side_char"] == "f":
				canonical_perp = flow_dir.rotated(PI / 2.0)
			else:
				canonical_perp = (-flow_dir).rotated(PI / 2.0)
			var side := -1.0 if e["side_char"] == "f" else 1.0
			var edge_dir := flow_dir
			var edge_perp := flow_dir.rotated(PI / 2.0)
			var dist := 4.0 + lane * 4.0
			var offset := canonical_perp * side * dist
			var p0 := from_pos + offset
			var p1 := to_pos + offset
			canvas.draw_line(p0, p1, route_color, 1.5)
			# Arrow
			var mid := (p0 + p1) * 0.5
			var arrow_size := 5.0
			var arrow_tip := mid + edge_dir * arrow_size
			var arrow_base := mid - edge_dir * arrow_size
			var arrow_left := arrow_base + edge_perp * arrow_size * 0.5
			var arrow_right := arrow_base - edge_perp * arrow_size * 0.5
			canvas.draw_colored_polygon(PackedVector2Array([arrow_tip, arrow_left, arrow_right]), route_color)
			# Label: only on first eligible edge, only if this is the outermost route on this side
			if not label_drawn:
				var side_key: String = e["edge_key"] + ":" + e["side_char"]
				if outermost_lane.get(side_key, -1) == lane:
					label_drawn = true
					var angle := edge_dir.angle()
					var flipped := angle > PI / 2.0 or angle < -PI / 2.0
					if flipped:
						angle += PI
					var label_dist := dist + 2.0
					var nudge := side * label_dist
					if (side > 0.0) != flipped:
						nudge += side * font_size * 0.8
					var label_pos := mid + canonical_perp * nudge
					var icon_sz := 12.0
					var icon_gap := 2.0
					var text_size := font.get_string_size(label_text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
					var total_w := icon_sz + icon_gap + text_size.x
					canvas.draw_set_transform(label_pos, angle)
					var x_start := -total_w * 0.5
					if item_def.sprite:
						canvas.draw_texture_rect(item_def.sprite, Rect2(x_start, -icon_sz * 0.5 - font_size * 0.25, icon_sz, icon_sz), false)
					canvas.draw_string(font, Vector2(x_start + icon_sz + icon_gap, 0), label_text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, label_color)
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
	# Parallax background — moves at reduced rate
	if _background_layer and _background_layer.visible:
		_background_layer.position = _pan_offset * BG_PARALLAX
	# Update label parallax on planet nodes
	var label_offset := _pan_offset * LABEL_PARALLAX / _zoom
	for node: PlanetNode in _planet_nodes.values():
		node.label_parallax_offset = label_offset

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
			node.update_stats(planet.population, planet.satisfaction, planet.reputation)
	_routes_layer.queue_redraw()
	advance_background_drift()

func animate_cargo(moves: Array[Dictionary], speed_scale: float = 1.0) -> void:
	if moves.is_empty():
		return
	var stagger := 0.12 / speed_scale
	var travel_time := 0.8 / speed_scale
	var edge_counts: Dictionary = {}
	var tweens: Array = []
	for move: Dictionary in moves:
		var from_node: PlanetNode = _planet_nodes.get(move.from_id)
		var to_node: PlanetNode = _planet_nodes.get(move.to_id)
		if not from_node or not to_node:
			continue
		var item_def: ItemDef = GameData.items.get(move.item_id)
		if not item_def:
			continue
		var edge_key := "%d:%d" % [move.from_id, move.to_id]
		var idx: int = edge_counts.get(edge_key, 0)
		edge_counts[edge_key] = idx + 1
		var delay := idx * stagger
		var dot := _CargoIcon.new(item_def)
		dot.modulate.a = 0.0
		_cargo_layer.add_child(dot)
		var half := Vector2(_CargoIcon.CARGO_SIZE / 2.0, _CargoIcon.CARGO_SIZE / 2.0)
		dot.position = from_node.get_center() - half
		var tw := create_tween()
		if delay > 0.0:
			tw.tween_interval(delay)
		tw.tween_property(dot, "modulate:a", 1.0, 0.0)
		tw.tween_property(dot, "position", to_node.get_center() - half, travel_time).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tw.tween_callback(dot.queue_free)
		tweens.append(tw)
	if not tweens.is_empty():
		await tweens.back().finished

class _CargoIcon extends TextureRect:
	const CARGO_SIZE := 24
	func _init(item_def: ItemDef) -> void:
		if item_def and item_def.sprite:
			texture = item_def.sprite
		custom_minimum_size = Vector2(CARGO_SIZE, CARGO_SIZE)
		size = custom_minimum_size
		stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
		mouse_filter = Control.MOUSE_FILTER_IGNORE
