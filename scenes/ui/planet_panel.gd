class_name PlanetPanel
extends PanelContainer

signal item_buy_requested(item_id: StringName)
signal item_sell_requested(item_id: StringName)

const ROW_HEIGHT := 28

var _title_label: Label
var _items_table: UITable
var _converters_container: VBoxContainer
var _player: Player
var _galaxy: Galaxy

func _ready() -> void:
	add_theme_stylebox_override("panel", UITheme.panel_style(1, 0, 0, 0, 10, 10, "panel_planet"))
	UITheme.animate_panel_appear(self)

	custom_minimum_size.x = 280

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	add_child(vbox)

	_title_label = Label.new()
	UITheme.apply_label(_title_label, UITheme.HEADER, 16)
	vbox.add_child(_title_label)

	var sep := HSeparator.new()
	UITheme.apply_separator(sep)
	vbox.add_child(sep)

	_items_table = UITable.new()
	_items_table.add_icon_column(&"icon")
	_items_table.add_text_column(&"name", "ITEM", 0, true)
	_items_table.add_number_column(&"stock", "STOCK", 50)
	_items_table.add_number_column(&"buy", "BUY", 45)
	_items_table.add_number_column(&"sell", "SELL", 45)
	_items_table.set_visible_rows(6)
	vbox.add_child(_items_table)

	var sep2 := HSeparator.new()
	UITheme.apply_separator(sep2)
	vbox.add_child(sep2)

	var conv_header := Label.new()
	conv_header.text = "CONVERTERS"
	UITheme.apply_label(conv_header, UITheme.DIM, 11)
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

	_items_table.clear_rows()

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

		var row := _items_table.add_row()
		_items_table.set_cell_icon(row, &"icon", item_def.sprite)
		_items_table.set_cell_text(row, &"name", display_name, UITheme.TEXT)
		_items_table.set_cell_text(row, &"stock", "%.1f" % amount, UITheme.TEXT)

		if not is_legal:
			_items_table.set_cell_text(row, &"buy", "BAN", UITheme.LOSS)
			_items_table.set_cell_text(row, &"sell", "BAN", UITheme.LOSS)
			continue

		# Buy price — only show if planet has stock
		var has_stock := amount > 0.001
		if has_stock:
			var buy_col := UITheme.TEXT
			if item_def:
				buy_col = UITheme.PROFIT if buy_price < item_def.standard_price else UITheme.LOSS if buy_price > item_def.standard_price * 1.5 else UITheme.TEXT
			var buy_btn := _items_table.set_cell_button(row, &"buy", "%.1f$" % buy_price, buy_col)
			buy_btn.pressed.connect(func(): item_buy_requested.emit(item_id))
		else:
			_items_table.set_cell_text(row, &"buy", "-", UITheme.DIM)

		# Sell price — only show if player has this item
		var player_has := player.inventory.get_amount(item_id) > 0.001
		if player_has:
			var sell_col := UITheme.TEXT
			if item_def:
				sell_col = UITheme.PROFIT if sell_price > item_def.standard_price else UITheme.LOSS if sell_price < item_def.standard_price * 0.5 else UITheme.TEXT
			var sell_btn := _items_table.set_cell_button(row, &"sell", "%.1f$" % sell_price, sell_col)
			sell_btn.pressed.connect(func(): item_sell_requested.emit(item_id))
			sell_btn.add_theme_stylebox_override("normal", UITheme.underline_style(sell_col))
		else:
			_items_table.set_cell_text(row, &"sell", "-", UITheme.DIM)

	# Converters
	for child in _converters_container.get_children():
		child.queue_free()
	var convs := planet.get_converters()
	if convs.is_empty():
		var none_lbl := Label.new()
		none_lbl.text = "  None"
		UITheme.apply_label(none_lbl, UITheme.DIM, 11)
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
			var dur_color := UITheme.HEADER
			if dur <= 0.0:
				dur_color = UITheme.LOSS
			elif dur <= PlanetGovernor.REPAIR_THRESHOLD:
				dur_color = UITheme.WARN
			var lbl := Label.new()
			lbl.text = "  %s %s  %.0f%%" % ["\u2699", c.name, dur]
			UITheme.apply_label(lbl, dur_color, 12)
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
