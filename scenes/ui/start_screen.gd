class_name StartScreen
extends Control

signal new_game_pressed(pre_sim_turns: int)
signal continue_pressed

var _continue_btn: Button
var _pre_sim_option: OptionButton

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP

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
	center.add_theme_constant_override("separation", 16)
	center.custom_minimum_size = Vector2(400, 300)
	add_child(center)

	# Title
	var title := Label.new()
	title.text = "S T E L L A R"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color", Color(0.1, 1.0, 0.8, 1.0))
	title.add_theme_font_size_override("font_size", 42)
	center.add_child(title)

	# Subtitle
	var subtitle := Label.new()
	subtitle.text = "A Space Trading Game"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_color_override("font_color", Color(0.4, 0.7, 0.6, 0.7))
	subtitle.add_theme_font_size_override("font_size", 14)
	center.add_child(subtitle)

	# Lore
	var lore := Label.new()
	lore.text = "The galaxy awaits. Buy low, sell high,\nand carve your path among the stars."
	lore.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lore.add_theme_color_override("font_color", Color(0.3, 0.5, 0.45, 0.6))
	lore.add_theme_font_size_override("font_size", 12)
	center.add_child(lore)

	# Spacer
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 20)
	center.add_child(spacer)

	# Continue button (hidden by default)
	_continue_btn = _make_button("CONTINUE", Color(0.2, 0.8, 0.6, 0.6))
	_continue_btn.pressed.connect(func(): continue_pressed.emit())
	_continue_btn.visible = false
	center.add_child(_continue_btn)

	# Pre-sim turns selector
	var sim_row := HBoxContainer.new()
	sim_row.alignment = BoxContainer.ALIGNMENT_CENTER
	sim_row.add_theme_constant_override("separation", 8)
	center.add_child(sim_row)

	var sim_label := Label.new()
	sim_label.text = "Pre-simulate:"
	sim_label.add_theme_color_override("font_color", Color(0.4, 0.7, 0.6, 0.7))
	sim_label.add_theme_font_size_override("font_size", 12)
	sim_row.add_child(sim_label)

	_pre_sim_option = OptionButton.new()
	for val in [0, 10, 25, 50]:
		_pre_sim_option.add_item("%d turns" % val, val)
	_pre_sim_option.selected = 0
	_pre_sim_option.add_theme_font_size_override("font_size", 12)
	var opt_style := StyleBoxFlat.new()
	opt_style.bg_color = Color(0.05, 0.15, 0.12, 0.8)
	opt_style.border_color = Color(0.2, 0.8, 0.6, 0.4)
	opt_style.set_border_width_all(1)
	opt_style.set_corner_radius_all(3)
	opt_style.set_content_margin_all(4)
	_pre_sim_option.add_theme_stylebox_override("normal", opt_style)
	_pre_sim_option.add_theme_color_override("font_color", Color(0.6, 1.0, 0.8))
	sim_row.add_child(_pre_sim_option)

	# New Game button
	var new_btn := _make_button("NEW GAME", Color(0.2, 0.8, 0.6, 0.6))
	new_btn.pressed.connect(func(): new_game_pressed.emit(_get_pre_sim_turns()))
	center.add_child(new_btn)

func _get_pre_sim_turns() -> int:
	return _pre_sim_option.get_item_id(_pre_sim_option.selected)

func set_continue_visible(has_save: bool) -> void:
	_continue_btn.visible = has_save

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
