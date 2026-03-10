class_name PlayerPanel
extends PanelContainer

const HEADER_COLOR := Color(0.4, 0.95, 0.75, 1.0)
const TEXT_COLOR := Color(0.5, 0.85, 0.7, 0.85)
const DIM_COLOR := Color(0.4, 0.6, 0.55, 0.6)
const ROW_HEIGHT := 28

var _title_label: Label
var _items_table: UITable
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

	_items_table = UITable.new()
	_items_table.add_icon_column(&"icon")
	_items_table.add_text_column(&"name", "ITEM", 0, true)
	_items_table.add_number_column(&"amt", "AMT", 45)
	_items_table.add_number_column(&"avg", "AVG$", 45)
	_items_table.set_visible_rows(6)
	vbox.add_child(_items_table)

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
	_items_table.clear_rows()

	var items := player.inventory.get_all_items()
	var sorted_ids: Array = items.keys()
	sorted_ids.sort()

	for item_id: StringName in sorted_ids:
		var amount: float = items[item_id]
		var item_def: ItemDef = GameData.items.get(item_id)
		var display_name: String = item_def.name if item_def else str(item_id)

		var row := _items_table.add_row()
		_items_table.set_cell_icon(row, &"icon", item_def.sprite if item_def else null)
		_items_table.set_cell_text(row, &"name", display_name, TEXT_COLOR)
		_items_table.set_cell_text(row, &"amt", "%.1ft" % amount, TEXT_COLOR)
		if item_id != &"gold" and player.cost_basis.has(item_id):
			_items_table.set_cell_text(row, &"avg", "%.1f$" % player.cost_basis[item_id], DIM_COLOR)
		else:
			_items_table.set_cell_text(row, &"avg", "-", DIM_COLOR)

	_ship_label.text = "Ship: %s" % player.ship
	_salesman_label.text = "Trade: %s" % player.salesman
