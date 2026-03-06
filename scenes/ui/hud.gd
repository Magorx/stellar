class_name HUD
extends PanelContainer

var _turn_label: Label
var _gold_label: Label
var _cargo_label: Label
var _phase_label: Label
var _end_turn_btn: Button

signal end_turn_pressed

func _ready() -> void:
	# Style the panel
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.02, 0.04, 0.08, 0.9)
	style.border_color = Color(0.1, 0.6, 0.5, 0.4)
	style.border_width_bottom = 1
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 6
	style.content_margin_bottom = 6
	add_theme_stylebox_override("panel", style)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 24)
	add_child(hbox)

	_turn_label = _make_label(hbox, "TURN 0")
	_phase_label = _make_label(hbox, "PLAYER PHASE")
	_gold_label = _make_label(hbox, "GOLD: 0.0$")
	_cargo_label = _make_label(hbox, "CARGO: 0.0 / 20.0t")

	# Spacer
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox.add_child(spacer)

	_end_turn_btn = Button.new()
	_end_turn_btn.text = "END TURN"
	_end_turn_btn.pressed.connect(func(): end_turn_pressed.emit())
	var btn_style := StyleBoxFlat.new()
	btn_style.bg_color = Color(0.05, 0.2, 0.15, 0.8)
	btn_style.border_color = Color(0.2, 0.8, 0.6, 0.6)
	btn_style.set_border_width_all(1)
	btn_style.set_corner_radius_all(3)
	btn_style.content_margin_left = 12
	btn_style.content_margin_right = 12
	btn_style.content_margin_top = 4
	btn_style.content_margin_bottom = 4
	_end_turn_btn.add_theme_stylebox_override("normal", btn_style)
	var btn_hover := btn_style.duplicate()
	btn_hover.bg_color = Color(0.08, 0.3, 0.2, 0.9)
	_end_turn_btn.add_theme_stylebox_override("hover", btn_hover)
	_end_turn_btn.add_theme_color_override("font_color", Color(0.6, 1.0, 0.8))
	_end_turn_btn.add_theme_font_size_override("font_size", 12)
	hbox.add_child(_end_turn_btn)

func _make_label(parent: Node, text: String) -> Label:
	var lbl := Label.new()
	lbl.text = text
	lbl.add_theme_color_override("font_color", Color(0.5, 0.9, 0.7, 0.9))
	lbl.add_theme_font_size_override("font_size", 13)
	parent.add_child(lbl)
	return lbl

func update_hud(turn: int, gold: float, cargo_used: float, cargo_max: float) -> void:
	_turn_label.text = "TURN %d" % turn
	_gold_label.text = "GOLD: %.1f$" % gold
	_cargo_label.text = "CARGO: %.1f / %.1ft" % [cargo_used, cargo_max]
