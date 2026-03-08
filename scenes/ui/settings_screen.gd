class_name SettingsScreen
extends Control

signal back_pressed

var _tab_container: TabContainer

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false

	# Background
	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.02, 0.03, 0.06, 1.0)
	add_child(bg)

	# Center container
	var center := VBoxContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	center.grow_horizontal = Control.GROW_DIRECTION_BOTH
	center.grow_vertical = Control.GROW_DIRECTION_BOTH
	center.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_theme_constant_override("separation", 12)
	center.custom_minimum_size = Vector2(420, 360)
	add_child(center)

	# Title
	var title := Label.new()
	title.text = "S E T T I N G S"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color", Color(0.1, 1.0, 0.8, 1.0))
	title.add_theme_font_size_override("font_size", 28)
	center.add_child(title)

	# Tab container
	_tab_container = TabContainer.new()
	_tab_container.custom_minimum_size = Vector2(400, 240)
	_tab_container.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_style_tab_container(_tab_container)
	center.add_child(_tab_container)

	# Visualization tab
	var vis_tab := _build_visualization_tab()
	vis_tab.name = "Visualization"
	_tab_container.add_child(vis_tab)

	# Gameplay tab
	var gameplay_tab := _build_gameplay_tab()
	gameplay_tab.name = "Gameplay"
	_tab_container.add_child(gameplay_tab)

	# Back button
	var back_btn := _make_button("BACK", Color(0.2, 0.8, 0.6, 0.6))
	back_btn.pressed.connect(func():
		Settings.save()
		back_pressed.emit()
	)
	center.add_child(back_btn)

func _build_visualization_tab() -> VBoxContainer:
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 8)
	vbox.add_child(spacer)

	_add_toggle(vbox, "Show Trade Routes", Settings.show_trade_routes, func(val: bool):
		Settings.show_trade_routes = val)
	_add_toggle(vbox, "Show Population Labels", Settings.show_population_labels, func(val: bool):
		Settings.show_population_labels = val)
	_add_toggle(vbox, "Show Cargo Animations", Settings.show_cargo_animations, func(val: bool):
		Settings.show_cargo_animations = val)

	return vbox

func _build_gameplay_tab() -> VBoxContainer:
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 8)
	vbox.add_child(spacer)

	_add_spinner(vbox, "Pre-simulate Turns", Settings.pre_sim_turns, 0, 100, 5, func(val: int):
		Settings.pre_sim_turns = val)

	return vbox

func _add_toggle(parent: VBoxContainer, label_text: String, initial: bool, on_change: Callable) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	parent.add_child(row)

	var label := Label.new()
	label.text = label_text
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.add_theme_color_override("font_color", Color(0.6, 0.9, 0.7, 0.85))
	label.add_theme_font_size_override("font_size", 13)
	row.add_child(label)

	var toggle := CheckButton.new()
	toggle.button_pressed = initial
	toggle.toggled.connect(on_change)
	row.add_child(toggle)

func _add_spinner(parent: VBoxContainer, label_text: String, initial: int, min_val: int, max_val: int, step: int, on_change: Callable) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	parent.add_child(row)

	var label := Label.new()
	label.text = label_text
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.add_theme_color_override("font_color", Color(0.6, 0.9, 0.7, 0.85))
	label.add_theme_font_size_override("font_size", 13)
	row.add_child(label)

	var spin := SpinBox.new()
	spin.min_value = min_val
	spin.max_value = max_val
	spin.step = step
	spin.value = initial
	spin.custom_minimum_size = Vector2(80, 0)
	spin.value_changed.connect(func(val: float): on_change.call(int(val)))
	spin.add_theme_font_size_override("font_size", 13)
	row.add_child(spin)

func _style_tab_container(tc: TabContainer) -> void:
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.04, 0.08, 0.07, 0.9)
	panel_style.border_color = Color(0.2, 0.8, 0.6, 0.3)
	panel_style.set_border_width_all(1)
	panel_style.set_corner_radius_all(4)
	panel_style.set_content_margin_all(12)
	tc.add_theme_stylebox_override("panel", panel_style)

func _make_button(text: String, border_color: Color) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.custom_minimum_size = Vector2(200, 36)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.15, 0.12, 0.8)
	style.border_color = border_color
	style.set_border_width_all(1)
	style.set_corner_radius_all(3)
	style.content_margin_left = 16
	style.content_margin_right = 16
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	btn.add_theme_stylebox_override("normal", style)
	var hover_style := style.duplicate()
	hover_style.bg_color = Color(0.08, 0.25, 0.18, 0.9)
	btn.add_theme_stylebox_override("hover", hover_style)
	btn.add_theme_color_override("font_color", Color(0.6, 1.0, 0.8))
	btn.add_theme_font_size_override("font_size", 14)
	btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	return btn
