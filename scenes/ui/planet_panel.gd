class_name PlanetPanel
extends PanelContainer

signal item_buy_requested(item_id: StringName)
signal item_sell_requested(item_id: StringName)

const HEADER_COLOR := Color(0.4, 0.95, 0.75, 1.0)
const TEXT_COLOR := Color(0.5, 0.85, 0.7, 0.85)
const DIM_COLOR := Color(0.4, 0.6, 0.55, 0.6)
const PROFIT_COLOR := Color(0.3, 1.0, 0.4)
const LOSS_COLOR := Color(1.0, 0.3, 0.3)
const ROW_HEIGHT := 28
const VISIBLE_ROWS := 6

var _title_label: Label
var _items_container: VBoxContainer
var _items_scroll: ScrollContainer
var _converters_container: VBoxContainer
var _player: Player
var _galaxy: Galaxy
var _snap_tween: Tween
var _scroll_held := false
var _snap_pending := false
var _last_gesture_time := 0.0
const GESTURE_IDLE_THRESHOLD := 0.4

func _ready() -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.02, 0.04, 0.08, 0.92)
	style.border_color = Color(0.1, 0.6, 0.5, 0.4)
	style.border_width_left = 1
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	add_theme_stylebox_override("panel", style)

	custom_minimum_size.x = 280

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	add_child(vbox)

	_title_label = Label.new()
	_title_label.add_theme_color_override("font_color", HEADER_COLOR)
	_title_label.add_theme_font_size_override("font_size", 16)
	vbox.add_child(_title_label)

	var sep := HSeparator.new()
	sep.add_theme_stylebox_override("separator", StyleBoxLine.new())
	vbox.add_child(sep)

	# Header row
	var header := _make_row(vbox)
	_add_cell(header, "ITEM", DIM_COLOR, 100, 11)
	_add_cell(header, "STOCK", DIM_COLOR, 50, 11)
	_add_cell(header, "BUY", DIM_COLOR, 45, 11)
	_add_cell(header, "SELL", DIM_COLOR, 45, 11)

	_items_scroll = ScrollContainer.new()
	_items_scroll.custom_minimum_size.y = ROW_HEIGHT * VISIBLE_ROWS
	_items_scroll.size_flags_vertical = Control.SIZE_FILL
	_items_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_items_scroll.get_v_scroll_bar().value_changed.connect(_on_scroll_changed)
	vbox.add_child(_items_scroll)

	_items_container = VBoxContainer.new()
	_items_container.add_theme_constant_override("separation", 0)
	_items_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_items_scroll.add_child(_items_container)

	var sep2 := HSeparator.new()
	sep2.add_theme_stylebox_override("separator", StyleBoxLine.new())
	vbox.add_child(sep2)

	var conv_header := Label.new()
	conv_header.text = "CONVERTERS"
	conv_header.add_theme_color_override("font_color", DIM_COLOR)
	conv_header.add_theme_font_size_override("font_size", 11)
	vbox.add_child(conv_header)

	_converters_container = VBoxContainer.new()
	_converters_container.add_theme_constant_override("separation", 2)
	vbox.add_child(_converters_container)

func update_panel(planet: Planet, player: Player, galaxy: Galaxy) -> void:
	_player = player
	_galaxy = galaxy
	_title_label.text = planet.planet_name

	# Clear old rows
	for child in _items_container.get_children():
		child.queue_free()

	# Show all items that exist on the planet
	var items := planet.inventory.get_all_items()
	var sorted_ids: Array = items.keys()
	sorted_ids.sort()

	for item_id: StringName in sorted_ids:
		var amount: float = items[item_id]
		var buy_price := PriceCalculator.get_buy_price(planet, item_id, player.salesman)
		var sell_price := PriceCalculator.get_sell_price(planet, item_id, player.salesman)
		var item_def: ItemDef = GameData.items.get(item_id)
		var display_name: String = item_def.name if item_def else str(item_id)

		var row := _make_row(_items_container, true)

		# Item name
		_add_cell(row, display_name, TEXT_COLOR, 100, 12)
		# Stock
		_add_cell(row, "%.1f" % amount, TEXT_COLOR, 50, 12)
		# Buy price (colored by whether it's profitable vs standard)
		var buy_col := TEXT_COLOR
		if item_def:
			buy_col = PROFIT_COLOR if buy_price < item_def.standard_price else LOSS_COLOR if buy_price > item_def.standard_price * 1.5 else TEXT_COLOR
		var buy_btn := _add_button(row, "%.1f$" % buy_price, buy_col, 45)
		buy_btn.pressed.connect(func(): item_buy_requested.emit(item_id))
		# Sell price
		var sell_col := TEXT_COLOR
		if item_def:
			sell_col = PROFIT_COLOR if sell_price > item_def.standard_price else LOSS_COLOR if sell_price < item_def.standard_price * 0.5 else TEXT_COLOR
		var sell_btn := _add_button(row, "%.1f$" % sell_price, sell_col, 45)
		sell_btn.pressed.connect(func(): item_sell_requested.emit(item_id))

	# Converters
	for child in _converters_container.get_children():
		child.queue_free()
	var convs := planet.get_converters()
	if convs.is_empty():
		var none_lbl := Label.new()
		none_lbl.text = "  None"
		none_lbl.add_theme_color_override("font_color", DIM_COLOR)
		none_lbl.add_theme_font_size_override("font_size", 11)
		_converters_container.add_child(none_lbl)
	else:
		for c: ConverterDef in convs:
			var lbl := Label.new()
			lbl.text = "  %s %s" % ["\u2699", c.name]
			lbl.add_theme_color_override("font_color", HEADER_COLOR)
			lbl.add_theme_font_size_override("font_size", 12)
			lbl.tooltip_text = _build_recipe_tooltip(c)
			lbl.mouse_filter = Control.MOUSE_FILTER_STOP
			_converters_container.add_child(lbl)

func _build_recipe_tooltip(c: ConverterDef) -> String:
	var parts: PackedStringArray = []
	if c.inputs.is_empty():
		parts.append("Generates per turn:")
	else:
		var inputs_str: PackedStringArray = []
		for item_id: StringName in c.inputs:
			var item_def: ItemDef = GameData.items.get(item_id)
			var name: String = item_def.name if item_def else str(item_id)
			inputs_str.append("%.1ft %s" % [c.inputs[item_id], name])
		parts.append("Consumes: " + ", ".join(inputs_str))
		parts.append("Produces:")
	var outputs_str: PackedStringArray = []
	for item_id: StringName in c.outputs:
		var item_def: ItemDef = GameData.items.get(item_id)
		var name: String = item_def.name if item_def else str(item_id)
		outputs_str.append("  %.1ft %s" % [c.outputs[item_id], name])
	parts.append("\n".join(outputs_str))
	return "\n".join(parts)

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_scroll_held = true
			if _snap_tween and _snap_tween.is_running():
				_snap_tween.kill()
		else:
			_scroll_held = false
			if _snap_pending:
				_snap_pending = false
				_schedule_snap()
	elif event is InputEventPanGesture:
		_last_gesture_time = Time.get_ticks_msec() / 1000.0

func _is_gesture_active() -> bool:
	return (Time.get_ticks_msec() / 1000.0 - _last_gesture_time) < GESTURE_IDLE_THRESHOLD

func _on_scroll_changed(_value: float) -> void:
	if _snap_tween and _snap_tween.is_running():
		return
	_schedule_snap()

func _schedule_snap() -> void:
	if _snap_tween and _snap_tween.is_running():
		_snap_tween.kill()
	_snap_tween = create_tween()
	_snap_tween.tween_callback(_snap_scroll).set_delay(0.25)

func _snap_scroll() -> void:
	if _scroll_held or _is_gesture_active():
		_snap_pending = true
		_schedule_snap()
		return
	var current := _items_scroll.scroll_vertical
	var snapped_val := roundi(float(current) / ROW_HEIGHT) * ROW_HEIGHT
	if snapped_val == current:
		return
	_snap_tween = create_tween()
	_snap_tween.tween_property(_items_scroll, "scroll_vertical", snapped_val, 0.12).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

func _make_row(parent: Node, fixed_height: bool = false) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	if fixed_height:
		row.custom_minimum_size.y = ROW_HEIGHT
		row.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var wrapper := Control.new()
		wrapper.custom_minimum_size.y = ROW_HEIGHT
		wrapper.clip_contents = true
		wrapper.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		parent.add_child(wrapper)
		wrapper.add_child(row)
		row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		return row
	parent.add_child(row)
	return row

func _add_cell(parent: Node, text: String, color: Color, min_w: float, font_size: int = 12) -> Label:
	var lbl := Label.new()
	lbl.text = text
	lbl.custom_minimum_size.x = min_w
	lbl.add_theme_color_override("font_color", color)
	lbl.add_theme_font_size_override("font_size", font_size)
	parent.add_child(lbl)
	return lbl

func _add_button(parent: Node, text: String, color: Color, min_w: float) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.custom_minimum_size.x = min_w
	btn.flat = true
	btn.add_theme_color_override("font_color", color)
	btn.add_theme_color_override("font_hover_color", Color(1, 1, 1))
	btn.add_theme_font_size_override("font_size", 12)
	parent.add_child(btn)
	return btn
