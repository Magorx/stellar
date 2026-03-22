class_name UpgradePanel
extends PanelContainer

signal upgrade_ship_requested
signal upgrade_salesman_requested

var _ship_section: VBoxContainer
var _salesman_section: VBoxContainer
var _ship_btn: Button
var _salesman_btn: Button
var _ship_info: Label
var _salesman_info: Label
var _ship_cost_label: Label
var _salesman_cost_label: Label

func _ready() -> void:
	add_theme_stylebox_override("panel", UITheme.panel_style(0, 0, 1, 0, 12, 10, "panel_upgrade"))

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	add_child(vbox)

	var title := Label.new()
	title.text = "UPGRADES"
	UITheme.apply_label(title, UITheme.HEADER, 15)
	vbox.add_child(title)

	var sep := HSeparator.new()
	UITheme.apply_separator(sep)
	vbox.add_child(sep)

	# Ship upgrade section
	_ship_section = _build_upgrade_section(vbox, "SHIP")
	_ship_info = _ship_section.get_node(^"Info")
	_ship_cost_label = _ship_section.get_node(^"Cost")
	_ship_btn = _ship_section.get_node(^"Btn")
	_ship_btn.pressed.connect(func() -> void: upgrade_ship_requested.emit())

	var sep2 := HSeparator.new()
	UITheme.apply_separator(sep2)
	vbox.add_child(sep2)

	# Salesman upgrade section
	_salesman_section = _build_upgrade_section(vbox, "TRADE SKILL")
	_salesman_info = _salesman_section.get_node(^"Info")
	_salesman_cost_label = _salesman_section.get_node(^"Cost")
	_salesman_btn = _salesman_section.get_node(^"Btn")
	_salesman_btn.pressed.connect(func() -> void: upgrade_salesman_requested.emit())

func _build_upgrade_section(parent: VBoxContainer, section_name: String) -> VBoxContainer:
	var section := VBoxContainer.new()
	section.add_theme_constant_override("separation", 3)
	parent.add_child(section)

	var header := Label.new()
	header.text = section_name
	UITheme.apply_label(header, UITheme.DIM, 11)
	section.add_child(header)

	var info := Label.new()
	info.name = "Info"
	UITheme.apply_label(info, UITheme.TEXT, 12)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	section.add_child(info)

	var cost := Label.new()
	cost.name = "Cost"
	UITheme.apply_label(cost, UITheme.DIM, 11)
	cost.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	section.add_child(cost)

	var btn := Button.new()
	btn.name = "Btn"
	UITheme.apply_upgrade_button(btn)
	section.add_child(btn)

	return section

func update_panel(player: Player) -> void:
	_update_ship_section(player)
	_update_salesman_section(player)

func _update_ship_section(player: Player) -> void:
	_ship_info.text = "%s\nCargo: %.0ft | Speed: %.1f" % [player.ship.tier_name, player.ship.cargo_capacity, player.ship.speed]
	var next := UpgradeData.get_next_ship_tier(player.ship.tier)
	if next.is_empty():
		_ship_cost_label.text = ""
		_ship_btn.text = "MAX TIER"
		_ship_btn.disabled = true
		return
	_ship_cost_label.text = _format_cost(next, player)
	var can_afford := ActionHandler._can_afford(player, next)
	_ship_btn.text = "Upgrade to %s" % next["name"]
	_ship_btn.disabled = not can_afford
	_ship_btn.add_theme_color_override("font_color", UITheme.GOOD if can_afford else UITheme.BAD)
	_ship_btn.add_theme_color_override("font_disabled_color", UITheme.BAD)

func _update_salesman_section(player: Player) -> void:
	_salesman_info.text = "%s\nBuy -%.0f%% | Sell +%.0f%%" % [player.salesman.tier_name, player.salesman.buy_discount * 100, player.salesman.sell_bonus * 100]
	var next := UpgradeData.get_next_salesman_tier(player.salesman.tier)
	if next.is_empty():
		_salesman_cost_label.text = ""
		_salesman_btn.text = "MAX TIER"
		_salesman_btn.disabled = true
		return
	_salesman_cost_label.text = _format_cost(next, player)
	var can_afford := ActionHandler._can_afford(player, next)
	_salesman_btn.text = "Upgrade to %s" % next["name"]
	_salesman_btn.disabled = not can_afford
	_salesman_btn.add_theme_color_override("font_color", UITheme.GOOD if can_afford else UITheme.BAD)
	_salesman_btn.add_theme_color_override("font_disabled_color", UITheme.BAD)

func _format_cost(tier_data: Dictionary, player: Player) -> String:
	var parts: Array[String] = []
	var cost_gold: float = tier_data["cost_gold"]
	if cost_gold > 0:
		var have := player.inventory.get_amount(&"gold")
		var color := "green" if have >= cost_gold else "red"
		parts.append("%.0f$ gold" % cost_gold)
	var cost_items: Dictionary = tier_data["cost_items"]
	for item_id: StringName in cost_items:
		var need: float = cost_items[item_id]
		var item_def: ItemDef = GameData.items.get(item_id)
		var name_str: String = item_def.name if item_def else str(item_id)
		parts.append("%.0ft %s" % [need, name_str])
	return "Cost: " + ", ".join(parts) if parts.size() > 0 else ""
