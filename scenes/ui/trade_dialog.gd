class_name TradeDialog
extends PanelContainer

signal trade_confirmed(item_id: StringName, amount: float, is_buy: bool)

const HEADER_COLOR := Color(0.4, 0.95, 0.75, 1.0)
const TEXT_COLOR := Color(0.5, 0.85, 0.7, 0.85)
const DIM_COLOR := Color(0.4, 0.6, 0.55, 0.6)

var _item_icon: TextureRect
var _title_label: Label
var _price_label: Label
var _amount_slider: HSlider
var _amount_label: Label
var _total_label: Label
var _confirm_btn: Button
var _cancel_btn: Button

var _item_id: StringName
var _is_buy: bool
var _unit_price: float
var _max_amount: float

func _ready() -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.03, 0.06, 0.1, 0.95)
	style.border_color = Color(0.2, 0.8, 0.6, 0.6)
	style.set_border_width_all(1)
	style.set_corner_radius_all(4)
	style.content_margin_left = 16
	style.content_margin_right = 16
	style.content_margin_top = 12
	style.content_margin_bottom = 12
	add_theme_stylebox_override("panel", style)

	custom_minimum_size = Vector2(260, 180)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	add_child(vbox)

	var title_row := HBoxContainer.new()
	title_row.add_theme_constant_override("separation", 6)
	vbox.add_child(title_row)

	_item_icon = TextureRect.new()
	_item_icon.custom_minimum_size = Vector2(20, 20)
	_item_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_item_icon.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
	title_row.add_child(_item_icon)

	_title_label = Label.new()
	_title_label.add_theme_color_override("font_color", HEADER_COLOR)
	_title_label.add_theme_font_size_override("font_size", 15)
	title_row.add_child(_title_label)

	_price_label = Label.new()
	_price_label.add_theme_color_override("font_color", DIM_COLOR)
	_price_label.add_theme_font_size_override("font_size", 12)
	vbox.add_child(_price_label)

	# Amount slider
	var slider_row := HBoxContainer.new()
	slider_row.add_theme_constant_override("separation", 8)
	vbox.add_child(slider_row)

	var amt_lbl := Label.new()
	amt_lbl.text = "Amount:"
	amt_lbl.add_theme_color_override("font_color", TEXT_COLOR)
	amt_lbl.add_theme_font_size_override("font_size", 12)
	slider_row.add_child(amt_lbl)

	_amount_slider = HSlider.new()
	_amount_slider.min_value = 0.0
	_amount_slider.step = 0.1
	_amount_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_amount_slider.value_changed.connect(_on_amount_changed)
	_amount_slider.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	slider_row.add_child(_amount_slider)

	_amount_label = Label.new()
	_amount_label.text = "0.0t"
	_amount_label.custom_minimum_size.x = 40
	_amount_label.add_theme_color_override("font_color", TEXT_COLOR)
	_amount_label.add_theme_font_size_override("font_size", 12)
	slider_row.add_child(_amount_label)

	_total_label = Label.new()
	_total_label.add_theme_color_override("font_color", HEADER_COLOR)
	_total_label.add_theme_font_size_override("font_size", 14)
	vbox.add_child(_total_label)

	# Buttons
	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 8)
	btn_row.alignment = BoxContainer.ALIGNMENT_END
	vbox.add_child(btn_row)

	_cancel_btn = _make_button(btn_row, "CANCEL", Color(0.6, 0.3, 0.3))
	_cancel_btn.pressed.connect(func(): hide())

	_confirm_btn = _make_button(btn_row, "CONFIRM", Color(0.3, 0.8, 0.5))
	_confirm_btn.pressed.connect(_on_confirm)

	hide()

func open_buy(item_id: StringName, unit_price: float, max_amount: float) -> void:
	_setup(item_id, true, unit_price, max_amount)

func open_sell(item_id: StringName, unit_price: float, max_amount: float) -> void:
	_setup(item_id, false, unit_price, max_amount)

func _setup(item_id: StringName, is_buy: bool, unit_price: float, max_amount: float) -> void:
	_item_id = item_id
	_is_buy = is_buy
	_unit_price = unit_price
	_max_amount = snapped(max_amount, 0.1)

	var item_def: ItemDef = GameData.items.get(item_id)
	var display_name: String = item_def.name if item_def else str(item_id)
	var action := "BUY" if is_buy else "SELL"

	_item_icon.texture = item_def.sprite if item_def else null
	_item_icon.visible = _item_icon.texture != null
	_title_label.text = "%s %s" % [action, display_name]
	_price_label.text = "Unit price: %.1f$" % unit_price

	_amount_slider.max_value = _max_amount
	_amount_slider.value = minf(1.0, _max_amount)
	_on_amount_changed(_amount_slider.value)

	show()

func _on_amount_changed(value: float) -> void:
	var amt: float = snapped(value, 0.1)
	_amount_label.text = "%.1ft" % amt
	var total: float = snapped(amt * _unit_price, 0.1)
	_total_label.text = "TOTAL: %.1f$" % total
	_confirm_btn.disabled = amt <= 0

func _on_confirm() -> void:
	var amt: float = snapped(_amount_slider.value, 0.1)
	if amt > 0:
		trade_confirmed.emit(_item_id, amt, _is_buy)
	hide()

func _make_button(parent: Node, text: String, color: Color) -> Button:
	var btn := Button.new()
	btn.text = text
	var s := StyleBoxFlat.new()
	s.bg_color = Color(color, 0.2)
	s.border_color = Color(color, 0.6)
	s.set_border_width_all(1)
	s.set_corner_radius_all(3)
	s.content_margin_left = 12
	s.content_margin_right = 12
	s.content_margin_top = 4
	s.content_margin_bottom = 4
	btn.add_theme_stylebox_override("normal", s)
	var h := s.duplicate()
	h.bg_color = Color(color, 0.35)
	btn.add_theme_stylebox_override("hover", h)
	btn.add_theme_color_override("font_color", Color(color, 1.0).lightened(0.3))
	btn.add_theme_font_size_override("font_size", 12)
	btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	parent.add_child(btn)
	return btn
