class_name PlayerPanel
extends PanelContainer

const HEADER_COLOR := Color(0.4, 0.95, 0.75, 1.0)
const TEXT_COLOR := Color(0.5, 0.85, 0.7, 0.85)
const DIM_COLOR := Color(0.4, 0.6, 0.55, 0.6)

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

	custom_minimum_size.x = 200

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

	# Inventory header
	var inv_header := Label.new()
	inv_header.text = "INVENTORY"
	inv_header.add_theme_color_override("font_color", DIM_COLOR)
	inv_header.add_theme_font_size_override("font_size", 11)
	vbox.add_child(inv_header)

	_items_container = VBoxContainer.new()
	_items_container.add_theme_constant_override("separation", 1)
	vbox.add_child(_items_container)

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

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 4)
		_items_container.add_child(row)

		var name_lbl := Label.new()
		name_lbl.text = display_name
		name_lbl.custom_minimum_size.x = 110
		name_lbl.add_theme_color_override("font_color", TEXT_COLOR)
		name_lbl.add_theme_font_size_override("font_size", 12)
		row.add_child(name_lbl)

		var amt_text := "%.1ft" % amount
		if item_id != &"gold" and player.cost_basis.has(item_id):
			amt_text += "  @%.1f$" % player.cost_basis[item_id]
		var amt_lbl := Label.new()
		amt_lbl.text = amt_text
		amt_lbl.add_theme_color_override("font_color", TEXT_COLOR)
		amt_lbl.add_theme_font_size_override("font_size", 12)
		row.add_child(amt_lbl)

	if items.is_empty():
		var empty := Label.new()
		empty.text = "(empty)"
		empty.add_theme_color_override("font_color", DIM_COLOR)
		empty.add_theme_font_size_override("font_size", 11)
		_items_container.add_child(empty)

	_ship_label.text = "Ship: %s" % player.ship
	_salesman_label.text = "Trade: %s" % player.salesman
