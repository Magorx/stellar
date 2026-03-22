class_name PlayerPanel
extends PanelContainer

const ROW_HEIGHT := 28

var _title_label: Label
var _items_table: UITable
var _ship_label: Label
var _salesman_label: Label

func _ready() -> void:
	add_theme_stylebox_override("panel", UITheme.panel_style(0, 1, 0, 0, 10, 10, "panel_player"))
	UITheme.animate_panel_appear(self)

	custom_minimum_size.x = 220

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	add_child(vbox)

	_title_label = Label.new()
	_title_label.text = "PLAYER"
	UITheme.apply_label(_title_label, UITheme.HEADER, 15)
	vbox.add_child(_title_label)

	var sep := HSeparator.new()
	UITheme.apply_separator(sep)
	vbox.add_child(sep)

	_items_table = UITable.new()
	_items_table.add_icon_column(&"icon")
	_items_table.add_text_column(&"name", "ITEM", 0, true)
	_items_table.add_number_column(&"amt", "AMT", 45)
	_items_table.add_number_column(&"avg", "AVG$", 45)
	_items_table.set_visible_rows(6)
	vbox.add_child(_items_table)

	var sep2 := HSeparator.new()
	UITheme.apply_separator(sep2)
	vbox.add_child(sep2)

	_ship_label = Label.new()
	UITheme.apply_label(_ship_label, UITheme.TEXT, 11)
	vbox.add_child(_ship_label)

	_salesman_label = Label.new()
	UITheme.apply_label(_salesman_label, UITheme.TEXT, 11)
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
		_items_table.set_cell_text(row, &"name", display_name, UITheme.TEXT)
		_items_table.set_cell_text(row, &"amt", "%.1ft" % amount, UITheme.TEXT)
		if item_id != &"gold" and player.cost_basis.has(item_id):
			_items_table.set_cell_text(row, &"avg", "%.1f$" % player.cost_basis[item_id], UITheme.DIM)
		else:
			_items_table.set_cell_text(row, &"avg", "-", UITheme.DIM)

	_ship_label.text = "Ship: %s" % player.ship
	_salesman_label.text = "Trade: %s" % player.salesman
