class_name NotificationLog
extends PanelContainer

const DIM_COLOR := Color(0.4, 0.6, 0.55, 0.5)
const SURGE_COLOR := Color(1.0, 0.6, 0.2, 0.9)
const DROP_COLOR := Color(0.3, 0.7, 1.0, 0.9)
const INFO_COLOR := Color(0.5, 0.9, 0.7, 0.9)
const ROW_HEIGHT := 22

var _vbox: VBoxContainer
var _scroll: SnappingScroll

func _ready() -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.02, 0.04, 0.08, 0.92)
	style.border_color = Color(0.1, 0.6, 0.5, 0.4)
	style.border_width_left = 1
	style.border_width_top = 1
	style.content_margin_left = 8
	style.content_margin_right = 8
	style.content_margin_top = 6
	style.content_margin_bottom = 6
	add_theme_stylebox_override("panel", style)

	custom_minimum_size = Vector2(270, 0)
	size_flags_vertical = Control.SIZE_EXPAND_FILL

	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 4)
	add_child(outer)

	var header := Label.new()
	header.text = "EVENT LOG"
	header.add_theme_color_override("font_color", DIM_COLOR)
	header.add_theme_font_size_override("font_size", 11)
	outer.add_child(header)

	var sep := HSeparator.new()
	sep.add_theme_stylebox_override("separator", StyleBoxLine.new())
	outer.add_child(sep)

	_scroll = SnappingScroll.new(ROW_HEIGHT, 8)
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer.add_child(_scroll)

	_vbox = VBoxContainer.new()
	_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_vbox.add_theme_constant_override("separation", 0)
	_scroll.add_child(_vbox)

func clear_log() -> void:
	for child in _vbox.get_children():
		child.queue_free()

func add_notification(text: String, turn: int = -1, color: Color = INFO_COLOR) -> void:
	var lbl := RichTextLabel.new()
	lbl.bbcode_enabled = true
	lbl.fit_content = true
	lbl.scroll_active = false
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.custom_minimum_size.y = ROW_HEIGHT
	lbl.add_theme_font_size_override("normal_font_size", 11)

	var turn_tag := ""
	if turn >= 0:
		turn_tag = "[color=#%s]T%d[/color] " % [DIM_COLOR.to_html(false), turn]
	var color_hex := color.to_html(false)
	lbl.text = "%s[color=#%s]%s[/color]" % [turn_tag, color_hex, text]

	_vbox.add_child(lbl)

	# Auto-scroll to bottom
	await get_tree().process_frame
	_scroll.scroll_vertical = int(_scroll.get_v_scroll_bar().max_value)

func add_surge(text: String, turn: int) -> void:
	add_notification(text, turn, SURGE_COLOR)

func add_drop(text: String, turn: int) -> void:
	add_notification(text, turn, DROP_COLOR)
