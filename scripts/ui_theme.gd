class_name UITheme

# ---- Colors ----

const HEADER := Color(0.4, 0.95, 0.75, 1.0)
const TEXT := Color(0.5, 0.85, 0.7, 0.85)
const DIM := Color(0.4, 0.6, 0.55, 0.6)
const PROFIT := Color(0.3, 1.0, 0.4)
const LOSS := Color(1.0, 0.3, 0.3)
const GOOD := Color(0.3, 1.0, 0.5, 1.0)
const WARN := Color(1.0, 0.85, 0.3, 0.9)
const BAD := Color(1.0, 0.3, 0.3, 0.7)
const TITLE := Color(0.1, 1.0, 0.8, 1.0)
const SUBTITLE := Color(0.4, 0.7, 0.6, 0.7)
const BTN_FONT := Color(0.6, 1.0, 0.8)
const SETTINGS_TEXT := Color(0.6, 0.9, 0.7, 0.85)
const HUD_TEXT := Color(0.5, 0.9, 0.7, 0.9)

const PANEL_BG := Color(0.02, 0.04, 0.08, 0.92)
const PANEL_BORDER := Color(0.1, 0.6, 0.5, 0.4)
const SCREEN_BG := Color(0.02, 0.03, 0.06, 1.0)

const BTN_BG := Color(0.05, 0.2, 0.15, 0.8)
const BTN_BG_HOVER := Color(0.08, 0.3, 0.2, 0.9)
const BTN_BG_DISABLED := Color(0.03, 0.06, 0.05, 0.5)
const BTN_BORDER := Color(0.2, 0.8, 0.6, 0.6)
const BORDER_DIM := Color(0.1, 0.3, 0.25, 0.3)

const TAB_ACTIVE_BG := Color(0.08, 0.25, 0.18, 0.9)
const TAB_ACTIVE_BORDER := Color(0.1, 0.6, 0.5, 0.6)
const TAB_INACTIVE_BG := Color(0.03, 0.08, 0.06, 0.6)
const TAB_HOVER_BG := Color(0.1, 0.3, 0.22, 0.9)

const NAV_BTN_BG := Color(0.05, 0.12, 0.1, 0.8)
const NAV_BTN_BORDER := Color(0.1, 0.4, 0.35, 0.4)
const NAV_BTN_HOVER_BG := Color(0.1, 0.25, 0.2, 0.9)

const SCREEN_BTN_BG := Color(0.05, 0.15, 0.12, 0.8)
const SCREEN_BTN_HOVER_BG := Color(0.08, 0.25, 0.18, 0.9)

# ---- Panel Styles ----

static func _texture_style(tex: Texture2D, margin_h: int, margin_v: int, patch_margin := 12) -> StyleBoxTexture:
	var s := StyleBoxTexture.new()
	s.texture = tex
	s.texture_margin_left = patch_margin
	s.texture_margin_right = patch_margin
	s.texture_margin_top = patch_margin
	s.texture_margin_bottom = patch_margin
	s.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	s.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	s.content_margin_left = margin_h
	s.content_margin_right = margin_h
	s.content_margin_top = margin_v
	s.content_margin_bottom = margin_v
	return s

static func panel_style(border_left := 0, border_right := 0, border_top := 0, border_bottom := 0,
		margin_h := 10, margin_v := 10, tex_name := "panel_player") -> StyleBox:
	var gen := _get_tex_gen()
	if gen:
		var tex: ImageTexture = gen.get(tex_name) as ImageTexture
		if tex:
			# Patch margin ~25% of shorter dimension, never more than half
			var short_side := mini(tex.get_width(), tex.get_height())
			var pm := clampi(short_side / 4, 2, short_side / 2 - 1)
			return _texture_style(tex, margin_h, margin_v, pm)
	# Fallback to flat style
	var s := StyleBoxFlat.new()
	s.bg_color = PANEL_BG
	s.border_color = PANEL_BORDER
	s.border_width_left = border_left
	s.border_width_right = border_right
	s.border_width_top = border_top
	s.border_width_bottom = border_bottom
	s.content_margin_left = margin_h
	s.content_margin_right = margin_h
	s.content_margin_top = margin_v
	s.content_margin_bottom = margin_v
	return s

static func panel_dialog_style(margin_h := 10, margin_v := 10) -> StyleBox:
	var gen := _get_tex_gen()
	if gen:
		return _texture_style(gen.panel_dialog, margin_h, margin_v)
	return panel_style(1, 1, 1, 1, margin_h, margin_v)

static func panel_tooltip_style(margin_h := 6, margin_v := 4) -> StyleBox:
	var gen := _get_tex_gen()
	if gen:
		return _texture_style(gen.panel_tooltip, margin_h, margin_v, 3)
	return panel_style(1, 1, 1, 1, margin_h, margin_v)

static func _get_tex_gen() -> UITextureGenerator:
	if is_instance_valid(Engine.get_main_loop()):
		var tree := Engine.get_main_loop() as SceneTree
		if tree:
			var gen := tree.root.get_node_or_null("UITextures") as UITextureGenerator
			if gen and gen.is_ready:
				return gen
	return null

# ---- Button Styles ----

static func button_style() -> StyleBox:
	var gen := _get_tex_gen()
	if gen:
		return _texture_style(gen.btn_normal, 12, 4, 2)
	var s := StyleBoxFlat.new()
	s.bg_color = BTN_BG
	s.border_color = BTN_BORDER
	s.set_border_width_all(1)
	s.set_corner_radius_all(3)
	s.content_margin_left = 12
	s.content_margin_right = 12
	s.content_margin_top = 4
	s.content_margin_bottom = 4
	return s

static func button_hover_style() -> StyleBox:
	var gen := _get_tex_gen()
	if gen:
		return _texture_style(gen.btn_hover, 12, 4, 2)
	var s := StyleBoxFlat.new()
	s.bg_color = BTN_BG_HOVER
	s.border_color = BTN_BORDER
	s.set_border_width_all(1)
	s.set_corner_radius_all(3)
	s.content_margin_left = 12
	s.content_margin_right = 12
	s.content_margin_top = 4
	s.content_margin_bottom = 4
	return s

static func button_pressed_style() -> StyleBox:
	var gen := _get_tex_gen()
	if gen:
		return _texture_style(gen.btn_pressed, 12, 4, 2)
	var s := StyleBoxFlat.new()
	s.bg_color = BTN_BG.darkened(0.15)
	s.border_color = BTN_BORDER
	s.set_border_width_all(1)
	s.set_corner_radius_all(3)
	s.content_margin_left = 12
	s.content_margin_right = 12
	s.content_margin_top = 4
	s.content_margin_bottom = 4
	return s

static func button_disabled_style() -> StyleBox:
	var gen := _get_tex_gen()
	if gen:
		return _texture_style(gen.btn_disabled, 12, 4, 2)
	var s := StyleBoxFlat.new()
	s.bg_color = BTN_BG_DISABLED
	s.border_color = BORDER_DIM
	s.set_border_width_all(1)
	s.set_corner_radius_all(3)
	s.content_margin_left = 12
	s.content_margin_right = 12
	s.content_margin_top = 4
	s.content_margin_bottom = 4
	return s

static func apply_button(btn: Button, font_size: int = 12) -> void:
	btn.add_theme_stylebox_override("normal", button_style())
	btn.add_theme_stylebox_override("hover", button_hover_style())
	btn.add_theme_stylebox_override("pressed", button_pressed_style())
	btn.add_theme_stylebox_override("disabled", button_disabled_style())
	btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	btn.add_theme_color_override("font_color", BTN_FONT)
	btn.add_theme_font_size_override("font_size", font_size)
	apply_hover_glow(btn)

static func apply_upgrade_button(btn: Button) -> void:
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.05, 0.2, 0.15, 0.9)
	normal.border_color = TAB_ACTIVE_BORDER
	normal.set_border_width_all(1)
	normal.set_content_margin_all(4)
	btn.add_theme_stylebox_override("normal", normal)
	var hover := normal.duplicate()
	hover.bg_color = BTN_BG_HOVER
	btn.add_theme_stylebox_override("hover", hover)
	var disabled := normal.duplicate()
	disabled.bg_color = BTN_BG_DISABLED
	disabled.border_color = BORDER_DIM
	btn.add_theme_stylebox_override("disabled", disabled)
	btn.add_theme_font_size_override("font_size", 12)

# ---- Screen Button (Start/Settings) ----

static func apply_screen_button(btn: Button, border_color: Color) -> void:
	var s := StyleBoxFlat.new()
	s.bg_color = SCREEN_BTN_BG
	s.border_color = border_color
	s.set_border_width_all(1)
	s.set_corner_radius_all(3)
	s.content_margin_left = 16
	s.content_margin_right = 16
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	btn.add_theme_stylebox_override("normal", s)
	var hover := s.duplicate()
	hover.bg_color = SCREEN_BTN_HOVER_BG
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_color_override("font_color", BTN_FONT)
	btn.add_theme_font_size_override("font_size", 14)
	btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER

# ---- Color Button (Trade Dialog confirm/cancel) ----

static func apply_color_button(btn: Button, color: Color) -> void:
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

# ---- Tab Buttons ----

static func apply_tab_button(btn: Button, active: bool) -> void:
	var style := StyleBoxFlat.new()
	style.set_content_margin_all(4)
	style.set_border_width_all(1)
	if active:
		style.bg_color = TAB_ACTIVE_BG
		style.border_color = TAB_ACTIVE_BORDER
		btn.add_theme_color_override("font_color", HEADER)
		btn.add_theme_color_override("font_pressed_color", HEADER)
		btn.add_theme_color_override("font_hover_pressed_color", HEADER)
	else:
		style.bg_color = TAB_INACTIVE_BG
		style.border_color = BORDER_DIM
		btn.add_theme_color_override("font_color", DIM)
		btn.add_theme_color_override("font_pressed_color", DIM)
		btn.add_theme_color_override("font_hover_pressed_color", DIM)
	btn.add_theme_stylebox_override("normal", style)
	btn.add_theme_stylebox_override("pressed", style)
	var hover := style.duplicate()
	hover.bg_color = TAB_HOVER_BG
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("hover_pressed", hover)

# ---- Nav Buttons (Debug panel turn navigation) ----

static func apply_nav_button(btn: Button) -> void:
	var style := StyleBoxFlat.new()
	style.set_content_margin_all(2)
	style.bg_color = NAV_BTN_BG
	style.set_border_width_all(1)
	style.border_color = NAV_BTN_BORDER
	btn.add_theme_stylebox_override("normal", style)
	btn.add_theme_color_override("font_color", HEADER)
	btn.custom_minimum_size = Vector2(24, 0)
	var hover := style.duplicate()
	hover.bg_color = NAV_BTN_HOVER_BG
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	btn.add_theme_font_size_override("font_size", 12)

# Small button variant (notification log)
static func apply_small_button(btn: Button) -> void:
	var style := StyleBoxFlat.new()
	style.set_content_margin_all(3)
	style.bg_color = NAV_BTN_BG
	style.set_border_width_all(1)
	style.border_color = NAV_BTN_BORDER
	btn.add_theme_stylebox_override("normal", style)
	btn.add_theme_color_override("font_color", HEADER)
	var hover := style.duplicate()
	hover.bg_color = NAV_BTN_HOVER_BG
	btn.add_theme_stylebox_override("hover", hover)

# ---- Underline Button (sell buttons in planet panel) ----

static func underline_style(color: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color.TRANSPARENT
	s.border_color = color
	s.border_width_bottom = 1
	return s

# ---- Separators ----

static func apply_separator(sep: HSeparator) -> void:
	sep.add_theme_stylebox_override("separator", StyleBoxLine.new())

# ---- Labels ----

static func apply_label(lbl: Label, color: Color, size: int) -> void:
	lbl.add_theme_color_override("font_color", color)
	lbl.add_theme_font_size_override("font_size", size)

# ---- Suppress focus ----

static func suppress_focus(ctrl: Control) -> void:
	ctrl.add_theme_stylebox_override("focus", StyleBoxEmpty.new())

# ---- TabContainer (Settings screen) ----

static func apply_tab_container(tc: TabContainer) -> void:
	var panel := StyleBoxFlat.new()
	panel.bg_color = Color(0.04, 0.08, 0.07, 0.9)
	panel.border_color = Color(0.2, 0.8, 0.6, 0.3)
	panel.set_border_width_all(1)
	panel.set_corner_radius_all(4)
	panel.set_content_margin_all(12)
	tc.add_theme_stylebox_override("panel", panel)

	var tab_selected := StyleBoxFlat.new()
	tab_selected.bg_color = Color(0.04, 0.08, 0.07, 0.9)
	tab_selected.border_color = Color(0.2, 0.8, 0.6, 0.3)
	tab_selected.set_border_width_all(1)
	tab_selected.border_width_bottom = 0
	tab_selected.set_corner_radius_all(3)
	tab_selected.corner_radius_bottom_left = 0
	tab_selected.corner_radius_bottom_right = 0
	tab_selected.set_content_margin_all(8)
	tc.add_theme_stylebox_override("tab_selected", tab_selected)

	tc.add_theme_stylebox_override("tab_focus", StyleBoxEmpty.new())

	var tab_unselected := StyleBoxFlat.new()
	tab_unselected.bg_color = Color(0.02, 0.04, 0.03, 0.6)
	tab_unselected.set_corner_radius_all(3)
	tab_unselected.corner_radius_bottom_left = 0
	tab_unselected.corner_radius_bottom_right = 0
	tab_unselected.set_content_margin_all(8)
	tc.add_theme_stylebox_override("tab_unselected", tab_unselected)

	var tab_hovered := tab_unselected.duplicate()
	tab_hovered.bg_color = Color(0.05, 0.1, 0.08, 0.8)
	tc.add_theme_stylebox_override("tab_hovered", tab_hovered)

	tc.add_theme_color_override("font_selected_color", TITLE)
	tc.add_theme_color_override("font_unselected_color", Color(0.4, 0.7, 0.5, 0.6))
	tc.add_theme_color_override("font_hovered_color", SETTINGS_TEXT)

# ---- Animations (Phase 3) ----

## Fade-in a panel when it becomes visible. Call once in _ready().
static func animate_panel_appear(ctrl: Control) -> void:
	ctrl.modulate.a = 0.0
	var tween := ctrl.create_tween()
	tween.tween_property(ctrl, "modulate:a", 1.0, 0.15)

## Add hover glow effect to a button. Call once in _ready().
static func apply_hover_glow(btn: Button) -> void:
	btn.mouse_entered.connect(func() -> void:
		var tw := btn.create_tween()
		tw.tween_property(btn, "self_modulate", Color(1.3, 1.3, 1.3), 0.1)
	)
	btn.mouse_exited.connect(func() -> void:
		var tw := btn.create_tween()
		tw.tween_property(btn, "self_modulate", Color.WHITE, 0.1)
	)
