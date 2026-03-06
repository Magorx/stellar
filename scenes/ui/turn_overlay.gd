class_name TurnOverlay
extends Control

var _label: Label
var _bg: ColorRect

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false

	_bg = ColorRect.new()
	_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bg.color = Color(0.0, 0.0, 0.0, 0.0)
	_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bg)

	_label = Label.new()
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_label.add_theme_color_override("font_color", Color(0.3, 1.0, 0.8, 1.0))
	_label.add_theme_font_size_override("font_size", 28)
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_label)

func show_turn(turn_number: int) -> void:
	_label.text = ">> TURN %d <<" % turn_number
	_label.modulate.a = 0.0
	_bg.color.a = 0.0
	visible = true

	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(_label, "modulate:a", 1.0, 0.15)
	tween.tween_property(_bg, "color:a", 0.4, 0.15)
	tween.chain().set_parallel(true)
	tween.tween_property(_label, "modulate:a", 0.0, 0.3).set_delay(0.25)
	tween.tween_property(_bg, "color:a", 0.0, 0.3).set_delay(0.25)
	tween.chain().tween_callback(func(): visible = false)
	await tween.finished
