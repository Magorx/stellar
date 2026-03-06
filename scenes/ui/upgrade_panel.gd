class_name UpgradePanel
extends PanelContainer

signal upgrade_ship_requested
signal upgrade_salesman_requested

const HEADER_COLOR := Color(0.4, 0.95, 0.75, 1.0)
const TEXT_COLOR := Color(0.5, 0.85, 0.7, 0.85)
const DIM_COLOR := Color(0.4, 0.6, 0.55, 0.6)
const AFFORDABLE_COLOR := Color(0.3, 1.0, 0.5, 1.0)
const UNAFFORDABLE_COLOR := Color(1.0, 0.3, 0.3, 0.7)

var _ship_section: VBoxContainer
var _salesman_section: VBoxContainer
var _ship_btn: Button
var _salesman_btn: Button
var _ship_info: Label
var _salesman_info: Label
var _ship_cost_label: Label
var _salesman_cost_label: Label

func _ready() -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.02, 0.04, 0.08, 0.92)
	style.border_color = Color(0.1, 0.6, 0.5, 0.4)
	style.border_width_top = 1
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	add_theme_stylebox_override("panel", style)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	add_child(vbox)

	var title := Label.new()
	title.text = "UPGRADES"
	title.add_theme_color_override("font_color", HEADER_COLOR)
	title.add_theme_font_size_override("font_size", 15)
	vbox.add_child(title)

	var sep := HSeparator.new()
	sep.add_theme_stylebox_override("separator", StyleBoxLine.new())
	vbox.add_child(sep)

	# Ship upgrade section
	_ship_section = _build_upgrade_section(vbox, "SHIP")
	_ship_info = _ship_section.get_node(^"Info")
	_ship_cost_label = _ship_section.get_node(^"Cost")
	_ship_btn = _ship_section.get_node(^"Btn")
	_ship_btn.pressed.connect(func() -> void: upgrade_ship_requested.emit())

	var sep2 := HSeparator.new()
	sep2.add_theme_stylebox_override("separator", StyleBoxLine.new())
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
	header.add_theme_color_override("font_color", DIM_COLOR)
	header.add_theme_font_size_override("font_size", 11)
	section.add_child(header)

	var info := Label.new()
	info.name = "Info"
	info.add_theme_color_override("font_color", TEXT_COLOR)
	info.add_theme_font_size_override("font_size", 12)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	section.add_child(info)

	var cost := Label.new()
	cost.name = "Cost"
	cost.add_theme_color_override("font_color", DIM_COLOR)
	cost.add_theme_font_size_override("font_size", 11)
	cost.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	section.add_child(cost)

	var btn := Button.new()
	btn.name = "Btn"
	btn.add_theme_font_size_override("font_size", 12)
	var btn_style := StyleBoxFlat.new()
	btn_style.bg_color = Color(0.05, 0.2, 0.15, 0.9)
	btn_style.border_color = Color(0.1, 0.6, 0.5, 0.6)
	btn_style.set_border_width_all(1)
	btn_style.set_content_margin_all(4)
	btn.add_theme_stylebox_override("normal", btn_style)
	var btn_hover := btn_style.duplicate()
	btn_hover.bg_color = Color(0.08, 0.3, 0.2, 0.9)
	btn.add_theme_stylebox_override("hover", btn_hover)
	var btn_disabled := btn_style.duplicate()
	btn_disabled.bg_color = Color(0.03, 0.06, 0.05, 0.5)
	btn_disabled.border_color = Color(0.1, 0.3, 0.25, 0.3)
	btn.add_theme_stylebox_override("disabled", btn_disabled)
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
	_ship_btn.add_theme_color_override("font_color", AFFORDABLE_COLOR if can_afford else UNAFFORDABLE_COLOR)
	_ship_btn.add_theme_color_override("font_disabled_color", UNAFFORDABLE_COLOR)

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
	_salesman_btn.add_theme_color_override("font_color", AFFORDABLE_COLOR if can_afford else UNAFFORDABLE_COLOR)
	_salesman_btn.add_theme_color_override("font_disabled_color", UNAFFORDABLE_COLOR)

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
