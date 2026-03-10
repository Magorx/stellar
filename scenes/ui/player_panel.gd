class_name PlayerPanel
extends PanelContainer

const HEADER_COLOR := Color(0.4, 0.95, 0.75, 1.0)
const TEXT_COLOR := Color(0.5, 0.85, 0.7, 0.85)
const DIM_COLOR := Color(0.4, 0.6, 0.55, 0.6)
const ROW_HEIGHT := 28

var _title_label: Label
var _items_container: VBoxContainer
var _ship_label: Label
var _salesman_label: Label

func _ready() -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.02, 0.04, 0.08, 0.92)
	style.border_color = Color(0.1, 0.6, 0.5, 0.4)
	style.border_width_right = 1
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	add_theme_stylebox_override("panel", style)

	custom_minimum_size.x = 220

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	add_child(vbox)

	_title_label = Label.new()
	_title_label.text = "PLAYER"
	_title_label.add_theme_color_override("font_color", HEADER_COLOR)
	_title_label.add_theme_font_size_override("font_size", 15)
	vbox.add_child(_title_label)

	var sep := HSeparator.new()
	sep.add_theme_stylebox_override("separator", StyleBoxLine.new())
	vbox.add_child(sep)

	# Inventory header row
	var inv_header := HBoxContainer.new()
	inv_header.add_theme_constant_override("separation", 4)
	vbox.add_child(inv_header)
	var spacer := Control.new()
	spacer.custom_minimum_size.x = 16
	inv_header.add_child(spacer)
	_add_cell(inv_header, "ITEM", DIM_COLOR, 74, 11)
	_add_cell(inv_header, "AMT", DIM_COLOR, 45, 11)
	_add_cell(inv_header, "AVG$", DIM_COLOR, 45, 11)

	var items_scroll := SnappingScroll.new(ROW_HEIGHT, 6)
	vbox.add_child(items_scroll)

	_items_container = VBoxContainer.new()
	_items_container.add_theme_constant_override("separation", 0)
	_items_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	items_scroll.add_child(_items_container)

	var sep2 := HSeparator.new()
	sep2.add_theme_stylebox_override("separator", StyleBoxLine.new())
	vbox.add_child(sep2)

	_ship_label = Label.new()
	_ship_label.add_theme_color_override("font_color", TEXT_COLOR)
	_ship_label.add_theme_font_size_override("font_size", 11)
	vbox.add_child(_ship_label)

	_salesman_label = Label.new()
	_salesman_label.add_theme_color_override("font_color", TEXT_COLOR)
	_salesman_label.add_theme_font_size_override("font_size", 11)
	vbox.add_child(_salesman_label)

func update_panel(player: Player) -> void:
	for child in _items_container.get_children():
		child.queue_free()

	var items := player.inventory.get_all_items()
	var sorted_ids: Array = items.keys()
	sorted_ids.sort()

	for item_id: StringName in sorted_ids:
		var amount: float = items[item_id]
		var item_def: ItemDef = GameData.items.get(item_id)
		var display_name: String = item_def.name if item_def else str(item_id)

		var row := _make_row(_items_container)

		_add_item_icon(row, item_def)
		_add_cell(row, display_name, TEXT_COLOR, 74, 12)
		_add_cell(row, "%.1ft" % amount, TEXT_COLOR, 45, 12)
		if item_id != &"gold" and player.cost_basis.has(item_id):
			_add_cell(row, "%.1f$" % player.cost_basis[item_id], DIM_COLOR, 45, 12)
		else:
			_add_cell(row, "-", DIM_COLOR, 45, 12)

	if items.is_empty():
		var empty := Label.new()
		empty.text = "(empty)"
		empty.add_theme_color_override("font_color", DIM_COLOR)
		empty.add_theme_font_size_override("font_size", 11)
		empty.custom_minimum_size.y = ROW_HEIGHT
		_items_container.add_child(empty)

	_ship_label.text = "Ship: %s" % player.ship
	_salesman_label.text = "Trade: %s" % player.salesman

func _make_row(parent: Node) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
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

func _add_item_icon(parent: Node, item_def: ItemDef) -> void:
	var icon := TextureRect.new()
	icon.custom_minimum_size = Vector2(16, 16)
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
	if item_def and item_def.sprite:
		icon.texture = item_def.sprite
	parent.add_child(icon)

func _add_cell(parent: Node, text: String, color: Color, min_w: float, font_size: int = 12) -> Label:
	var lbl := Label.new()
	lbl.text = text
	lbl.custom_minimum_size.x = min_w
	lbl.add_theme_color_override("font_color", color)
	lbl.add_theme_font_size_override("font_size", font_size)
	parent.add_child(lbl)
	return lbl
