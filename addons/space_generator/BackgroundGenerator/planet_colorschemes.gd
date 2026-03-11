class_name PlanetColorschemes

## Pre-built GradientTexture1D palettes for each planet archetype.
## Call get_colorscheme(archetype_color) to get the closest match.

static var _cache: Dictionary = {}

static func get_colorscheme(archetype_color: Color) -> GradientTexture1D:
	var key := _color_key(archetype_color)
	if _cache.has(key):
		return _cache[key]
	var tex := _build_gradient(archetype_color)
	_cache[key] = tex
	return tex

static func _color_key(c: Color) -> int:
	return int(c.r * 255) << 16 | int(c.g * 255) << 8 | int(c.b * 255)

static func _build_gradient(base: Color) -> GradientTexture1D:
	var g := Gradient.new()
	# 8-stop gradient: shadow color → archetype base → bright highlight
	# The shader samples col_val = floor(mixed * 15.0) / 7.0, so values 0..~2.0
	# Low values = shadow side, high = lit side. Keep shadow tinted, not black.
	var shadow := base * 0.25  # darkened archetype, not pure black
	shadow.a = 1.0
	g.offsets = PackedFloat32Array([0, 0.143, 0.286, 0.429, 0.571, 0.714, 0.857, 1])
	var colors: PackedColorArray = PackedColorArray()
	for i in 8:
		var t := i / 7.0
		var c := shadow.lerp(base, t)  # linear ramp from dark-tinted to full color
		c = c.lerp(Color.WHITE, t * t * 0.25)  # highlight at bright end
		colors.append(c)
	g.colors = colors
	var tex := GradientTexture1D.new()
	tex.gradient = g
	return tex
