class_name StartScreen
extends Control

signal new_game_pressed(pre_sim_turns: int)
signal continue_pressed
signal settings_pressed

var _continue_btn: Button

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP

	# Background
	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = UITheme.SCREEN_BG
	add_child(bg)

	# Center container
	var center := VBoxContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	center.grow_horizontal = Control.GROW_DIRECTION_BOTH
	center.grow_vertical = Control.GROW_DIRECTION_BOTH
	center.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_theme_constant_override("separation", 16)
	center.custom_minimum_size = Vector2(400, 300)
	add_child(center)

	# Title
	var title := Label.new()
	title.text = "S T E L L A R"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UITheme.apply_label(title, UITheme.TITLE, 42)
	center.add_child(title)

	# Subtitle
	var subtitle := Label.new()
	subtitle.text = "A Space Trading Game"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UITheme.apply_label(subtitle, UITheme.SUBTITLE, 14)
	center.add_child(subtitle)

	# Lore
	var lore := Label.new()
	lore.text = "The galaxy awaits. Buy low, sell high,\nand carve your path among the stars."
	lore.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UITheme.apply_label(lore, Color(0.3, 0.5, 0.45, 0.6), 12)
	center.add_child(lore)

	# Spacer
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 20)
	center.add_child(spacer)

	# Continue button (hidden by default)
	_continue_btn = _make_button("CONTINUE", UITheme.BTN_BORDER)
	_continue_btn.pressed.connect(func(): continue_pressed.emit())
	_continue_btn.visible = false
	center.add_child(_continue_btn)

	# New Game button
	var new_btn := _make_button("NEW GAME", UITheme.BTN_BORDER)
	new_btn.pressed.connect(func(): new_game_pressed.emit(Settings.pre_sim_turns))
	center.add_child(new_btn)

	# Settings button
	var settings_btn := _make_button("SETTINGS", Color(0.4, 0.7, 0.6, 0.5))
	settings_btn.pressed.connect(func(): settings_pressed.emit())
	center.add_child(settings_btn)

func set_continue_visible(has_save: bool) -> void:
	_continue_btn.visible = has_save

func _make_button(text: String, border_color: Color) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.custom_minimum_size = Vector2(200, 36)
	UITheme.apply_screen_button(btn, border_color)
	return btn
