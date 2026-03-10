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

var _title_label: Label
var _items_container: VBoxContainer
var _converters_container: VBoxContainer
var _player: Player
var _galaxy: Galaxy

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
	var header := _make_row(vbox, true)
	_add_item_icon(header, null)
	_add_cell(header, "ITEM", DIM_COLOR, 0, 11, HORIZONTAL_ALIGNMENT_LEFT, true)
	_add_cell(header, "STOCK", DIM_COLOR, 50, 11, HORIZONTAL_ALIGNMENT_CENTER)
	_add_cell(header, "BUY", DIM_COLOR, 45, 11, HORIZONTAL_ALIGNMENT_CENTER)
	_add_cell(header, "SELL", DIM_COLOR, 45, 11, HORIZONTAL_ALIGNMENT_CENTER)

	var items_scroll := SnappingScroll.new(ROW_HEIGHT, 6)
	vbox.add_child(items_scroll)

	_items_container = VBoxContainer.new()
	_items_container.add_theme_constant_override("separation", 0)
	_items_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	items_scroll.add_child(_items_container)

	var sep2 := HSeparator.new()
	sep2.add_theme_stylebox_override("separator", StyleBoxLine.new())
	vbox.add_child(sep2)

	var conv_header := Label.new()
	conv_header.text = "CONVERTERS"
	conv_header.add_theme_color_override("font_color", DIM_COLOR)
	conv_header.add_theme_font_size_override("font_size", 11)
	vbox.add_child(conv_header)

	var conv_scroll := SnappingScroll.new(ROW_HEIGHT, 3)
	vbox.add_child(conv_scroll)

	_converters_container = VBoxContainer.new()
	_converters_container.add_theme_constant_override("separation", 0)
	_converters_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	conv_scroll.add_child(_converters_container)

func update_panel(planet: Planet, player: Player, galaxy: Galaxy) -> void:
	_player = player
	_galaxy = galaxy
	_title_label.text = "%s  %s" % [planet.planet_name, planet.archetype.replace("_", " ")]

	# Clear old rows
	for child in _items_container.get_children():
		child.queue_free()

	# Show items that the planet has in stock OR the player is carrying
	var visible_ids: Dictionary = {}
	for id: StringName in planet.inventory.get_all_items():
		if id != &"gold":
			visible_ids[id] = true
	for id: StringName in player.inventory.get_all_items():
		if id != &"gold":
			visible_ids[id] = true
	var sorted_ids: Array = visible_ids.keys()
	sorted_ids.sort()

	for item_id: StringName in sorted_ids:
		var item_def: ItemDef = GameData.items.get(item_id)
		if not item_def:
			continue
		var is_legal := planet.is_item_legal(item_id)
		var amount: float = planet.inventory.get_amount(item_id)
		var buy_price := PriceCalculator.get_buy_price(planet, item_id, player.salesman)
		var sell_price := PriceCalculator.get_sell_price(planet, item_id, player.salesman, _galaxy.mean_gold)
		var display_name: String = item_def.name

		var row := _make_row(_items_container, true)

		if not is_legal:
			# Show embargoed/illegal items — only BAN labels are red
			_add_item_icon(row, item_def)
			_add_cell(row, display_name, TEXT_COLOR, 0, 12, HORIZONTAL_ALIGNMENT_LEFT, true)
			_add_cell(row, "%.1f" % amount, TEXT_COLOR, 50, 12, HORIZONTAL_ALIGNMENT_CENTER)
			_add_cell(row, "BAN", LOSS_COLOR, 45, 12, HORIZONTAL_ALIGNMENT_CENTER)
			_add_cell(row, "BAN", LOSS_COLOR, 45, 12, HORIZONTAL_ALIGNMENT_CENTER)
			continue

		# Item name
		_add_item_icon(row, item_def)
		_add_cell(row, display_name, TEXT_COLOR, 0, 12, HORIZONTAL_ALIGNMENT_LEFT, true)
		# Stock
		_add_cell(row, "%.1f" % amount, TEXT_COLOR, 50, 12, HORIZONTAL_ALIGNMENT_CENTER)
		# Buy price — only show if planet has stock
		var has_stock := amount > 0.001
		if has_stock:
			var buy_col := TEXT_COLOR
			if item_def:
				buy_col = PROFIT_COLOR if buy_price < item_def.standard_price else LOSS_COLOR if buy_price > item_def.standard_price * 1.5 else TEXT_COLOR
			var buy_btn := _add_button(row, "%.1f$" % buy_price, buy_col, 45)
			buy_btn.pressed.connect(func(): item_buy_requested.emit(item_id))
		else:
			_add_cell(row, "-", DIM_COLOR, 45, 12, HORIZONTAL_ALIGNMENT_CENTER)
		# Sell price — only show if player has this item
		var player_has := player.inventory.get_amount(item_id) > 0.001
		if player_has:
			var sell_col := TEXT_COLOR
			if item_def:
				sell_col = PROFIT_COLOR if sell_price > item_def.standard_price else LOSS_COLOR if sell_price < item_def.standard_price * 0.5 else TEXT_COLOR
			var sell_btn := _add_button(row, "%.1f$" % sell_price, sell_col, 45)
			sell_btn.pressed.connect(func(): item_sell_requested.emit(item_id))
			var underline := StyleBoxFlat.new()
			underline.bg_color = Color.TRANSPARENT
			underline.border_color = sell_col
			underline.border_width_bottom = 1
			sell_btn.add_theme_stylebox_override("normal", underline)
		else:
			_add_cell(row, "-", DIM_COLOR, 45, 12, HORIZONTAL_ALIGNMENT_CENTER)

	# Converters
	for child in _converters_container.get_children():
		child.queue_free()
	var convs := planet.get_converters()
	if convs.is_empty():
		var none_lbl := Label.new()
		none_lbl.text = "  None"
		none_lbl.add_theme_color_override("font_color", DIM_COLOR)
		none_lbl.add_theme_font_size_override("font_size", 11)
		none_lbl.custom_minimum_size.y = ROW_HEIGHT
		_converters_container.add_child(none_lbl)
	else:
		for c: ConverterDef in convs:
			var wrapper := Control.new()
			wrapper.custom_minimum_size.y = ROW_HEIGHT
			wrapper.clip_contents = true
			wrapper.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_converters_container.add_child(wrapper)
			var dur: float = planet.converter_durability.get(c.id, ConverterRunner.DURABILITY_MAX)
			var dur_color := HEADER_COLOR
			if dur <= 0.0:
				dur_color = LOSS_COLOR
			elif dur <= PlanetGovernor.REPAIR_THRESHOLD:
				dur_color = Color(1.0, 0.85, 0.3, 0.9)
			var lbl := Label.new()
			lbl.text = "  %s %s  %.0f%%" % ["\u2699", c.name, dur]
			lbl.add_theme_color_override("font_color", dur_color)
			lbl.add_theme_font_size_override("font_size", 12)
			lbl.tooltip_text = _build_recipe_tooltip(c, planet)
			lbl.mouse_filter = Control.MOUSE_FILTER_STOP
			wrapper.add_child(lbl)
			lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _build_recipe_tooltip(c: ConverterDef, planet: Planet = null) -> String:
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
	# Durability & repair info
	if planet:
		var dur: float = planet.converter_durability.get(c.id, ConverterRunner.DURABILITY_MAX)
		parts.append("")
		parts.append("Durability: %.0f%%  (-%.0f/run)" % [dur, c.durability_loss])
		var gold_cost: float = ConverterRunner.get_repair_gold_cost(c.id)
		if gold_cost > 0.0:
			parts.append("Repair: %.1f$" % gold_cost)
	return "\n".join(parts)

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

func _add_cell(parent: Node, text: String, color: Color, min_w: float, font_size: int = 12, alignment: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT, expand: bool = false) -> Label:
	var lbl := Label.new()
	lbl.text = text
	lbl.custom_minimum_size.x = min_w
	lbl.add_theme_color_override("font_color", color)
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.horizontal_alignment = alignment
	if expand:
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	else:
		lbl.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	parent.add_child(lbl)
	return lbl

func _add_item_icon(parent: Node, item_def: ItemDef) -> void:
	var icon := TextureRect.new()
	icon.custom_minimum_size = Vector2(16, 16)
	icon.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
	if item_def and item_def.sprite:
		icon.texture = item_def.sprite
	parent.add_child(icon)

func _add_button(parent: Node, text: String, color: Color, min_w: float) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.custom_minimum_size.x = min_w
	btn.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	btn.flat = true
	btn.alignment = HORIZONTAL_ALIGNMENT_CENTER
	btn.add_theme_color_override("font_color", color)
	btn.add_theme_color_override("font_hover_color", Color(1, 1, 1))
	btn.add_theme_font_size_override("font_size", 12)
	parent.add_child(btn)
	return btn
