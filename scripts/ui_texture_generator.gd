class_name UITextureGenerator
extends Node

## Procedurally generates sci-fi terminal screen textures.
## Features: scanlines, faint code bars, phosphor glow, CRT vignette, noise grain.

signal textures_ready

var panel_hud: ImageTexture
var panel_player: ImageTexture
var panel_planet: ImageTexture
var panel_debug: ImageTexture
var panel_notification: ImageTexture
var panel_upgrade: ImageTexture
var panel_dialog: ImageTexture
var panel_tooltip: ImageTexture
var btn_normal: ImageTexture
var btn_hover: ImageTexture
var btn_pressed: ImageTexture
var btn_disabled: ImageTexture

var _seed: int
var _base_seed: int
var is_ready := false


func _init() -> void:
	_base_seed = randi()
	_generate_all()
	is_ready = true
	print("[UITextures] Generated textures (base_seed=%d)" % _base_seed)


func _ready() -> void:
	textures_ready.emit()


func _next_seed() -> void:
	_seed = _seed * 1103515245 + 12345
	if _seed < 0:
		_seed = -_seed


func _generate_all() -> void:
	var bg := UITheme.PANEL_BG

	_seed = _base_seed
	panel_hud = _gen_screen_panel(Vector2i(640, 48), bg)
	_next_seed()
	panel_player = _gen_screen_panel(Vector2i(88, 272), bg)
	_next_seed()
	panel_planet = _gen_screen_panel(Vector2i(112, 272), bg)
	_next_seed()
	panel_debug = _gen_screen_panel(Vector2i(88, 272), bg)
	_next_seed()
	panel_notification = _gen_screen_panel(Vector2i(108, 272), bg)
	_next_seed()
	panel_upgrade = _gen_screen_panel(Vector2i(88, 160), bg)
	_next_seed()
	panel_dialog = _gen_screen_panel(Vector2i(128, 96), bg)
	_next_seed()
	panel_tooltip = _gen_screen_panel(Vector2i(80, 64), Color(bg.r + 0.02, bg.g + 0.04, bg.b + 0.02, 0.95))
	_next_seed()
	btn_normal = _gen_screen_button(Vector2i(64, 24), UITheme.BTN_BG, UITheme.BTN_BORDER, false)
	_next_seed()
	btn_hover = _gen_screen_button(Vector2i(64, 24), UITheme.BTN_BG_HOVER, Color(UITheme.BTN_BORDER, 0.9), false)
	_next_seed()
	btn_pressed = _gen_screen_button(Vector2i(64, 24), Color(UITheme.BTN_BG.darkened(0.15), UITheme.BTN_BG.a), UITheme.BTN_BORDER, true)
	_next_seed()
	btn_disabled = _gen_screen_button(Vector2i(64, 24), UITheme.BTN_BG_DISABLED, UITheme.BORDER_DIM, false)


# ---- Hash functions ----

func _hash(x: float, y: float) -> float:
	var val := sin(x * 127.1 + y * 311.7 + float(_seed) * 0.1) * 43758.5453
	return val - floorf(val)

func _noise(x: float, y: float) -> float:
	var ix := floorf(x)
	var iy := floorf(y)
	var fx := x - ix
	var fy := y - iy
	fx = fx * fx * (3.0 - 2.0 * fx)
	fy = fy * fy * (3.0 - 2.0 * fy)
	var a := _hash(ix, iy)
	var b := _hash(ix + 1.0, iy)
	var c := _hash(ix, iy + 1.0)
	var d := _hash(ix + 1.0, iy + 1.0)
	return lerpf(lerpf(a, b, fx), lerpf(c, d, fx), fy)


# ---- Screen panel generator ----

func _gen_screen_panel(sz: Vector2i, bg: Color) -> ImageTexture:
	var img := Image.create(sz.x, sz.y, false, Image.FORMAT_RGBA8)
	var w := sz.x
	var h := sz.y

	# Generate "code line" positions — faint horizontal bars that look like text lines
	var code_lines: Array[float] = []
	var line_y := 3.0
	while line_y < float(h):
		var gap := 3.0 + _hash(line_y * 0.7, 1.0) * 4.0
		line_y += gap
		if line_y < float(h) and _hash(line_y, 2.0) > 0.25:
			code_lines.append(line_y)

	# Generate "code line" widths (how far each bar extends from the left)
	var code_widths: Array[float] = []
	for i in code_lines.size():
		var indent := _hash(float(i) * 1.3, 5.0) * 0.3  # 0-30% indent
		var length := 0.15 + _hash(float(i) * 2.7, 6.0) * 0.6  # 15-75% width
		code_widths.append(indent)
		code_widths.append(length)

	for py in h:
		for px in w:
			var uv_x := float(px) / float(w)
			var uv_y := float(py) / float(h)

			# Fine noise grain
			var grain := (_noise(uv_x * 40.0 + float(_seed) * 0.01, uv_y * 40.0 + float(_seed) * 0.02) - 0.5) * 0.03

			# Scanlines — faint horizontal darkening every 2-3 pixels
			var scanline := 0.0
			if py % 3 == 0:
				scanline = -0.015

			# Code lines — very faint green bars
			var code_glow := 0.0
			for i in code_lines.size():
				var ly := code_lines[i]
				var dist := absf(float(py) - ly)
				if dist < 1.5:
					var indent: float = code_widths[i * 2]
					var length: float = code_widths[i * 2 + 1]
					if uv_x >= indent and uv_x <= indent + length:
						code_glow = maxf(code_glow, (1.0 - dist / 1.5) * 0.025)

			# Vignette — darken edges like a CRT screen
			var vx := uv_x * 2.0 - 1.0  # -1 to 1
			var vy := uv_y * 2.0 - 1.0
			var vignette := 1.0 - (vx * vx + vy * vy) * 0.15

			# Phosphor glow — slight green shift
			var r := bg.r + grain + scanline + code_glow * 0.3
			var g := bg.g + grain + scanline + code_glow
			var b := bg.b + grain + scanline + code_glow * 0.4

			r *= vignette
			g *= vignette
			b *= vignette

			img.set_pixel(px, py, Color(r, g, b, bg.a))

	return ImageTexture.create_from_image(img)


# ---- Screen button generator ----

func _gen_screen_button(sz: Vector2i, bg: Color, border: Color, pressed: bool) -> ImageTexture:
	var img := Image.create(sz.x, sz.y, false, Image.FORMAT_RGBA8)

	for y in sz.y:
		for x in sz.x:
			var uv_x := float(x) / float(sz.x)
			var uv_y := float(y) / float(sz.y)

			var is_border := x == 0 or x == sz.x - 1 or y == 0 or y == sz.y - 1
			if is_border:
				var edge_bright := 0.0
				if y == 0 and not pressed:
					edge_bright = 0.06
				elif y == sz.y - 1 and pressed:
					edge_bright = 0.04
				var c := Color(border.r + edge_bright, border.g + edge_bright, border.b + edge_bright, border.a)
				img.set_pixel(x, y, c)
				continue

			var grain := (_hash(uv_x * 150.0, uv_y * 150.0) - 0.5) * 0.012

			# Subtle scanline
			var scan := 0.0
			if y % 2 == 0:
				scan = -0.008

			# Top glow for normal, bottom glow for pressed
			var bevel := 0.0
			if pressed:
				bevel = maxf(0.0, uv_y - 0.75) / 0.25 * 0.03
			else:
				bevel = maxf(0.0, 1.0 - uv_y / 0.3) * 0.04

			var extra := grain + scan + bevel
			# Green-tinted extra
			var c := Color(bg.r + extra * 0.6, bg.g + extra, bg.b + extra * 0.5, bg.a)
			img.set_pixel(x, y, c)

	return ImageTexture.create_from_image(img)
