class_name NotificationLog
extends PanelContainer

const DIM_COLOR := Color(0.4, 0.6, 0.55, 0.5)
const HEADER_COLOR := Color(0.4, 0.95, 0.75, 1.0)
const SURGE_COLOR := Color(1.0, 0.6, 0.2, 0.9)
const DROP_COLOR := Color(0.3, 0.7, 1.0, 0.9)
const INFO_COLOR := Color(0.5, 0.9, 0.7, 0.9)
const ROW_HEIGHT := 22

const RESOURCE_COLORS: Dictionary = {
	&"gold": Color(1.0, 0.85, 0.2),
	&"ore": Color(0.65, 0.45, 0.25),
	&"metal": Color(0.75, 0.78, 0.82),
	&"chemicals": Color(0.3, 0.9, 0.6),
	&"crops": Color(0.3, 0.85, 0.3),
	&"food": Color(0.9, 0.6, 0.1),
	&"drugs": Color(0.8, 0.2, 0.8),
	&"fuel": Color(0.9, 0.5, 0.1),
	&"machinery": Color(0.3, 0.55, 1.0),
	&"weapons": Color(0.9, 0.3, 0.3),
	&"organs": Color(1.0, 0.5, 0.7),
	&"gmo_food": Color(1.0, 0.8, 0.2),
	&"medicine": Color(0.2, 0.7, 0.9),
	&"electronics": Color(0.2, 0.9, 0.9),
	&"clones": Color(0.7, 0.3, 1.0),
	&"drones": Color(0.5, 0.5, 0.7),
}

# Tab state
var _current_tab: int = 0  # 0=LOG, 1=GRAPHS
var _tab_bar: HBoxContainer

# LOG tab
var _log_container: VBoxContainer
var _log_scroll: SnappingScroll
var _log_vbox: VBoxContainer
var _log_entries: Array = []  # [{text, turn, color_hex}] for save/load

# GRAPHS tab
var _graph_container: VBoxContainer
var _scope_planet_btn: Button
var _scope_global_btn: Button
var _is_global: bool = false
var _resources_btn: Button
var _icon_grid: GridContainer
var _icon_panels: Dictionary = {}  # item_id -> PanelContainer
var _graph_canvas: Control
var _selected_items: Dictionary = {}  # item_id -> bool
var _icons_built: bool = false
var _hover_pos: Vector2 = Vector2(-1, -1)  # local to graph canvas, -1 = not hovering
var _graph_scroll: ScrollContainer

const ICON_SELECTED_BG := Color(0.1, 0.3, 0.15, 0.7)
const ICON_UNSELECTED_BG := Color(0.5, 0.15, 0.15, 0.5)
const ICON_GRID_SIZE := 28

# Context from game manager
var _planet: Planet
var _galaxy: Galaxy

func _ready() -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.02, 0.04, 0.08, 0.92)
	style.border_color = Color(0.1, 0.6, 0.5, 0.4)
	style.border_width_left = 1
	style.border_width_top = 1
	style.content_margin_left = 8
	style.content_margin_right = 8
	style.content_margin_top = 6
	style.content_margin_bottom = 6
	add_theme_stylebox_override("panel", style)

	custom_minimum_size = Vector2(270, 0)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	clip_contents = true

	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 4)
	outer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer.clip_contents = true
	add_child(outer)

	var header := Label.new()
	header.text = "EVENT LOG"
	header.add_theme_color_override("font_color", DIM_COLOR)
	header.add_theme_font_size_override("font_size", 11)
	outer.add_child(header)

	# Tab bar
	_tab_bar = HBoxContainer.new()
	_tab_bar.add_theme_constant_override("separation", 2)
	outer.add_child(_tab_bar)

	var sep := HSeparator.new()
	sep.add_theme_stylebox_override("separator", StyleBoxLine.new())
	outer.add_child(sep)

	# LOG tab content
	_log_container = VBoxContainer.new()
	_log_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer.add_child(_log_container)

	_log_scroll = SnappingScroll.new(ROW_HEIGHT, 8)
	_log_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_log_container.add_child(_log_scroll)

	_log_vbox = VBoxContainer.new()
	_log_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_log_vbox.add_theme_constant_override("separation", 0)
	_log_scroll.add_child(_log_vbox)

	# GRAPHS tab content — wrap in a scroll so checkboxes + canvas don't inflate panel height
	_graph_scroll = ScrollContainer.new()
	_graph_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_graph_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_graph_scroll.visible = false
	outer.add_child(_graph_scroll)

	_graph_container = VBoxContainer.new()
	_graph_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_graph_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_graph_scroll.add_child(_graph_container)

	_build_graph_controls()

	_refresh_tab_bar()

func _build_graph_controls() -> void:
	# Scope buttons — Planet / Global side by side
	var scope_row := HBoxContainer.new()
	scope_row.add_theme_constant_override("separation", 2)
	_graph_container.add_child(scope_row)

	_scope_planet_btn = Button.new()
	_scope_planet_btn.text = "Planet"
	_scope_planet_btn.add_theme_font_size_override("font_size", 10)
	_scope_planet_btn.pressed.connect(func() -> void: _set_scope(false))
	_suppress_focus(_scope_planet_btn)
	scope_row.add_child(_scope_planet_btn)

	_scope_global_btn = Button.new()
	_scope_global_btn.text = "Global"
	_scope_global_btn.add_theme_font_size_override("font_size", 10)
	_scope_global_btn.pressed.connect(func() -> void: _set_scope(true))
	_suppress_focus(_scope_global_btn)
	scope_row.add_child(_scope_global_btn)

	_resources_btn = Button.new()
	_resources_btn.text = "Resources"
	_resources_btn.toggle_mode = true
	_resources_btn.add_theme_font_size_override("font_size", 10)
	_resources_btn.toggled.connect(func(on: bool) -> void:
		_icon_grid.visible = on
		_style_tab_button(_resources_btn, on)
	)
	_suppress_focus(_resources_btn)
	scope_row.add_child(_resources_btn)

	_refresh_scope_buttons()
	_style_tab_button(_resources_btn, false)

	# Resource icon grid (built lazily after GameData is loaded)
	_icon_grid = GridContainer.new()
	_icon_grid.columns = 8
	_icon_grid.add_theme_constant_override("h_separation", 2)
	_icon_grid.add_theme_constant_override("v_separation", 2)
	_icon_grid.visible = false
	_graph_container.add_child(_icon_grid)

	# Graph canvas
	_graph_canvas = Control.new()
	_graph_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_graph_canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_graph_canvas.custom_minimum_size = Vector2(0, 120)
	_graph_canvas.draw.connect(_draw_graph)
	_graph_canvas.mouse_filter = Control.MOUSE_FILTER_STOP
	_graph_canvas.mouse_entered.connect(func() -> void:
		_hover_pos = _graph_canvas.get_local_mouse_position()
		_graph_canvas.queue_redraw()
	)
	_graph_canvas.mouse_exited.connect(func() -> void:
		_hover_pos = Vector2(-1, -1)
		_graph_canvas.queue_redraw()
	)
	_graph_canvas.gui_input.connect(_on_graph_input)
	_graph_container.add_child(_graph_canvas)

func _on_graph_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_hover_pos = event.position
		_graph_canvas.queue_redraw()

func _set_scope(global: bool) -> void:
	_is_global = global
	_refresh_scope_buttons()
	_graph_canvas.queue_redraw()

func _refresh_scope_buttons() -> void:
	_style_tab_button(_scope_planet_btn, not _is_global)
	_style_tab_button(_scope_global_btn, _is_global)

func update_context(planet: Planet, galaxy: Galaxy) -> void:
	_planet = planet
	_galaxy = galaxy
	_ensure_icons()
	if _current_tab == 1:
		_graph_canvas.queue_redraw()

const ICON_ORDER: Array[StringName] = [
	&"gold", &"fuel",
	&"ore", &"metal", &"machinery", &"electronics", &"drones",
	&"medicine", &"crops", &"food", &"gmo_food",
	&"chemicals", &"drugs", 
	&"weapons", &"organs", &"clones",
	&"population_boost", &"tax_boost", &"bandwidth_boost", &"transcendence",
]

func _ensure_icons() -> void:
	if _icons_built or GameData.items.is_empty():
		return
	_icons_built = true
	var ordered: Array[StringName] = []
	for id: StringName in ICON_ORDER:
		if GameData.items.has(id):
			ordered.append(id)
	for id: StringName in GameData.items:
		if id not in ordered:
			ordered.append(id)
	for item_id: StringName in ordered:
		var item_def: ItemDef = GameData.items[item_id]
		_selected_items[item_id] = false

		var panel := PanelContainer.new()
		panel.custom_minimum_size = Vector2(ICON_GRID_SIZE, ICON_GRID_SIZE)
		panel.tooltip_text = item_def.name
		panel.mouse_filter = Control.MOUSE_FILTER_STOP
		_style_icon_panel(panel, false)

		var icon := TextureRect.new()
		icon.custom_minimum_size = Vector2(ICON_GRID_SIZE - 4, ICON_GRID_SIZE - 4)
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if item_def.sprite:
			icon.texture = item_def.sprite
		panel.add_child(icon)

		var iid := item_id
		panel.gui_input.connect(func(event: InputEvent) -> void:
			if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
				_selected_items[iid] = not _selected_items[iid]
				_style_icon_panel(_icon_panels[iid], _selected_items[iid])
				_graph_canvas.queue_redraw()
		)

		_icon_grid.add_child(panel)
		_icon_panels[item_id] = panel

func _style_icon_panel(panel: PanelContainer, selected: bool) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = ICON_SELECTED_BG if selected else ICON_UNSELECTED_BG
	style.set_content_margin_all(2)
	style.set_corner_radius_all(3)
	panel.add_theme_stylebox_override("panel", style)

# ---- Tab switching ----

func _refresh_tab_bar() -> void:
	for child in _tab_bar.get_children():
		child.queue_free()
	var names := ["LOG", "GRAPHS"]
	for i in names.size():
		var btn := Button.new()
		btn.text = names[i]
		btn.add_theme_font_size_override("font_size", 11)
		var idx := i
		btn.pressed.connect(func() -> void: _select_tab(idx))
		_style_tab_button(btn, i == _current_tab)
		_suppress_focus(btn)
		_tab_bar.add_child(btn)

func _select_tab(idx: int) -> void:
	_current_tab = idx
	_log_container.visible = idx == 0
	_graph_scroll.visible = idx == 1
	_refresh_tab_bar()
	if idx == 1:
		_graph_canvas.queue_redraw()

func _style_tab_button(btn: Button, active: bool) -> void:
	var style := StyleBoxFlat.new()
	style.set_content_margin_all(4)
	style.set_border_width_all(1)
	if active:
		style.bg_color = Color(0.08, 0.25, 0.18, 0.9)
		style.border_color = Color(0.1, 0.6, 0.5, 0.6)
		btn.add_theme_color_override("font_color", HEADER_COLOR)
		btn.add_theme_color_override("font_pressed_color", HEADER_COLOR)
		btn.add_theme_color_override("font_hover_pressed_color", HEADER_COLOR)
	else:
		style.bg_color = Color(0.03, 0.08, 0.06, 0.6)
		style.border_color = Color(0.1, 0.3, 0.25, 0.3)
		btn.add_theme_color_override("font_color", DIM_COLOR)
		btn.add_theme_color_override("font_pressed_color", DIM_COLOR)
		btn.add_theme_color_override("font_hover_pressed_color", DIM_COLOR)
	btn.add_theme_stylebox_override("normal", style)
	btn.add_theme_stylebox_override("pressed", style)
	var hover := style.duplicate()
	hover.bg_color = Color(0.1, 0.3, 0.22, 0.9)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("hover_pressed", hover)

func _suppress_focus(ctrl: Control) -> void:
	var empty := StyleBoxEmpty.new()
	ctrl.add_theme_stylebox_override("focus", empty)

func _style_small_button(btn: Button) -> void:
	var style := StyleBoxFlat.new()
	style.set_content_margin_all(3)
	style.bg_color = Color(0.05, 0.12, 0.1, 0.8)
	style.set_border_width_all(1)
	style.border_color = Color(0.1, 0.4, 0.35, 0.4)
	btn.add_theme_stylebox_override("normal", style)
	btn.add_theme_color_override("font_color", HEADER_COLOR)
	var hover := style.duplicate()
	hover.bg_color = Color(0.1, 0.25, 0.2, 0.9)
	btn.add_theme_stylebox_override("hover", hover)

# ---- Graph drawing ----

func _draw_graph() -> void:
	var canvas := _graph_canvas
	var rect := canvas.get_rect()
	var margin_left := 40.0
	var margin_bottom := 18.0
	var margin_top := 4.0
	var margin_right := 4.0

	# Gather data
	var history: Dictionary = DebugLog.get_inventory_history()
	if history.is_empty():
		return

	var turns: Array = history.keys()
	turns.sort()
	if turns.size() < 2:
		return

	# Determine which items to plot
	var active_items: Array[StringName] = []
	for item_id: StringName in _selected_items:
		if _selected_items[item_id]:
			active_items.append(item_id)
	if active_items.is_empty():
		canvas.draw_string(ThemeDB.fallback_font, Vector2(margin_left + 4, margin_top + 14), "Select resources to plot", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, DIM_COLOR)
		return

	# Check if gold has its own axis
	var gold_selected: bool = &"gold" in active_items
	var other_items: Array[StringName] = []
	for item_id: StringName in active_items:
		if item_id != &"gold":
			other_items.append(item_id)
	var dual_axis: bool = gold_selected and not other_items.is_empty()

	if dual_axis:
		margin_right = 40.0

	var plot_w := rect.size.x - margin_left - margin_right
	var plot_h := rect.size.y - margin_top - margin_bottom

	if plot_w < 10 or plot_h < 10:
		return

	# Build series: item_id -> Array[float] (one value per turn)
	var series: Dictionary = {}  # item_id -> Array[float]
	var max_gold := 0.01
	var max_other := 0.01
	for item_id: StringName in active_items:
		var values: Array[float] = []
		for turn in turns:
			var turn_data: Dictionary = history[turn]
			var val := 0.0
			if _is_global:
				for planet_id in turn_data:
					var inv: Dictionary = turn_data[planet_id]
					val += inv.get(item_id, 0.0)
			else:
				if _planet and turn_data.has(_planet.id):
					var inv: Dictionary = turn_data[_planet.id]
					val = inv.get(item_id, 0.0)
			values.append(val)
			if dual_axis:
				if item_id == &"gold":
					if val > max_gold:
						max_gold = val
				else:
					if val > max_other:
						max_other = val
			else:
				if item_id == &"gold":
					if val > max_gold:
						max_gold = val
				if val > max_other:
					max_other = val
		series[item_id] = values

	# Compute axis maximums
	var max_left: float
	var max_right: float
	if dual_axis:
		max_left = _nice_ceil(max_other)
		max_right = _nice_ceil(max_gold)
	else:
		# Single axis — use whichever is relevant
		if gold_selected and other_items.is_empty():
			max_left = _nice_ceil(max_gold)
		else:
			max_left = _nice_ceil(max_other)
		max_right = max_left

	var turn_min: int = turns[0]
	var turn_max: int = turns[turns.size() - 1]

	# Draw axes
	var axis_color := Color(0.2, 0.4, 0.35, 0.5)
	var gold_axis_color := Color(1.0, 0.85, 0.2, 0.35)
	var font := ThemeDB.fallback_font
	canvas.draw_line(Vector2(margin_left, margin_top), Vector2(margin_left, margin_top + plot_h), axis_color)
	canvas.draw_line(Vector2(margin_left, margin_top + plot_h), Vector2(margin_left + plot_w, margin_top + plot_h), axis_color)
	if dual_axis:
		canvas.draw_line(Vector2(margin_left + plot_w, margin_top), Vector2(margin_left + plot_w, margin_top + plot_h), gold_axis_color)

	# Left Y axis labels
	for i in 5:
		var frac := float(i) / 4.0
		var y_pos := margin_top + plot_h * (1.0 - frac)
		var val := max_left * frac
		canvas.draw_string(font, Vector2(2, y_pos + 4), "%.0f" % val, HORIZONTAL_ALIGNMENT_LEFT, margin_left - 4, 8, DIM_COLOR)
		if i > 0 and i < 4:
			canvas.draw_line(Vector2(margin_left, y_pos), Vector2(margin_left + plot_w, y_pos), Color(0.15, 0.3, 0.25, 0.25))

	# Right Y axis labels (gold, with $ suffix)
	if dual_axis:
		for i in 5:
			var frac := float(i) / 4.0
			var y_pos := margin_top + plot_h * (1.0 - frac)
			var val := max_right * frac
			canvas.draw_string(font, Vector2(margin_left + plot_w + 4, y_pos + 4), "%.0f$" % val, HORIZONTAL_ALIGNMENT_LEFT, margin_right - 6, 8, gold_axis_color)

	# X axis labels (first and last turn)
	canvas.draw_string(font, Vector2(margin_left, margin_top + plot_h + 14), "T%d" % turn_min, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, DIM_COLOR)
	canvas.draw_string(font, Vector2(margin_left + plot_w - 20, margin_top + plot_h + 14), "T%d" % turn_max, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, DIM_COLOR)

	# Draw lines
	for item_id: StringName in series:
		var values: Array[float] = series[item_id]
		var color: Color = RESOURCE_COLORS.get(item_id, Color.WHITE)
		var use_max: float
		if dual_axis and item_id == &"gold":
			use_max = max_right
		else:
			use_max = max_left
		var points: PackedVector2Array = PackedVector2Array()
		for i in values.size():
			var x := margin_left + (float(i) / float(values.size() - 1)) * plot_w
			var y := margin_top + plot_h * (1.0 - values[i] / use_max)
			points.append(Vector2(x, y))
		if points.size() >= 2:
			canvas.draw_polyline(points, color, 1.5, true)

	# Hover tooltip
	if _hover_pos.x >= margin_left and _hover_pos.x <= margin_left + plot_w and _hover_pos.y >= 0:
		# Determine which turn index we're over
		var hover_frac := clampf((_hover_pos.x - margin_left) / plot_w, 0.0, 1.0)
		var idx := roundi(hover_frac * float(turns.size() - 1))
		idx = clampi(idx, 0, turns.size() - 1)
		var hover_turn: int = turns[idx]

		# Vertical cursor line
		var cursor_x := margin_left + (float(idx) / float(turns.size() - 1)) * plot_w
		canvas.draw_line(Vector2(cursor_x, margin_top), Vector2(cursor_x, margin_top + plot_h), Color(0.4, 0.8, 0.7, 0.3))

		# Build tooltip lines
		var lines: Array[String] = ["T%d" % hover_turn]
		for item_id2: StringName in series:
			var vals: Array[float] = series[item_id2]
			var v: float = vals[idx]
			var item_name: String = str(item_id2)
			if GameData.items.has(item_id2):
				item_name = GameData.items[item_id2].name
			if item_id2 == &"gold":
				lines.append("%s: %.1f$" % [item_name, v])
			else:
				lines.append("%s: %.1ft" % [item_name, v])

		# Measure tooltip size
		var line_h := 13.0
		var pad := 6.0
		var tt_w := 0.0
		for line: String in lines:
			var lw := font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 9).x
			if lw > tt_w:
				tt_w = lw
		tt_w += pad * 2
		var tt_h := lines.size() * line_h + pad * 2

		# Position tooltip near cursor, keep inside canvas
		var tt_x := cursor_x + 8
		if tt_x + tt_w > rect.size.x:
			tt_x = cursor_x - tt_w - 8
		var tt_y := _hover_pos.y - tt_h * 0.5
		tt_y = clampf(tt_y, 0, rect.size.y - tt_h)

		# Draw background
		var tt_rect := Rect2(tt_x, tt_y, tt_w, tt_h)
		canvas.draw_rect(tt_rect, Color(0.02, 0.06, 0.05, 0.92))
		canvas.draw_rect(tt_rect, Color(0.1, 0.5, 0.4, 0.5), false)

		# Draw text
		for li in lines.size():
			var line_color: Color = HEADER_COLOR if li == 0 else INFO_COLOR
			canvas.draw_string(font, Vector2(tt_x + pad, tt_y + pad + (li + 1) * line_h - 2), lines[li], HORIZONTAL_ALIGNMENT_LEFT, -1, 9, line_color)

func _nice_ceil(val: float) -> float:
	if val <= 0:
		return 1.0
	var magnitude := pow(10, floor(log(val) / log(10)))
	var normalized := val / magnitude
	if normalized <= 1.0:
		return magnitude
	elif normalized <= 2.0:
		return 2.0 * magnitude
	elif normalized <= 5.0:
		return 5.0 * magnitude
	else:
		return 10.0 * magnitude

# ---- LOG tab public API (unchanged) ----

func clear_log() -> void:
	for child in _log_vbox.get_children():
		child.queue_free()

func add_notification(text: String, turn: int = -1, color: Color = INFO_COLOR) -> void:
	_log_entries.append({"text": text, "turn": turn, "color_hex": color.to_html(false)})
	_add_log_label(text, turn, color)

func _add_log_label(text: String, turn: int, color: Color) -> void:
	var lbl := RichTextLabel.new()
	lbl.bbcode_enabled = true
	lbl.fit_content = true
	lbl.scroll_active = false
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.custom_minimum_size.y = ROW_HEIGHT
	lbl.add_theme_font_size_override("normal_font_size", 11)

	var turn_tag := ""
	if turn >= 0:
		turn_tag = "[color=#%s]T%d[/color] " % [DIM_COLOR.to_html(false), turn]
	var color_hex := color.to_html(false)
	lbl.text = "%s[color=#%s]%s[/color]" % [turn_tag, color_hex, text]

	_log_vbox.add_child(lbl)

	# Auto-scroll to bottom
	await get_tree().process_frame
	_log_scroll.scroll_vertical = int(_log_scroll.get_v_scroll_bar().max_value)

func add_surge(text: String, turn: int) -> void:
	add_notification(text, turn, SURGE_COLOR)

func add_drop(text: String, turn: int) -> void:
	add_notification(text, turn, DROP_COLOR)

func export_log() -> Array:
	return _log_entries.duplicate(true)

func import_log(entries: Array) -> void:
	clear_log()
	_log_entries.clear()
	for e: Dictionary in entries:
		var text: String = e.get("text", "")
		var turn: int = int(e.get("turn", -1))
		var color := Color.from_string(e.get("color_hex", ""), INFO_COLOR)
		_log_entries.append({"text": text, "turn": turn, "color_hex": e.get("color_hex", INFO_COLOR.to_html(false))})
		_add_log_label(text, turn, color)
