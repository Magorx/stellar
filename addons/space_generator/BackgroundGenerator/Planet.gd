extends Sprite2D

func _ready() -> void:
	_ensure_texture()
	material = material.duplicate()
	var light_x := randf_range(0.0, 1.0)
	var light_y := randf_range(0.0, 1.0)
	material.set_shader_parameter("light_origin", Vector2(light_x, light_y))
	material.set_shader_parameter("seed", randf_range(1.0, 10.0))
	material.set_shader_parameter("pixels", int(scale.x * 100))

func setup_with_seed(p_seed: float, p_pixels: int, p_colorscheme: GradientTexture1D) -> void:
	_ensure_texture()
	material = material.duplicate()
	var rng := RandomNumberGenerator.new()
	rng.seed = int(p_seed * 1000.0)
	var light_x := rng.randf_range(0.1, 0.9)
	var light_y := rng.randf_range(0.1, 0.9)
	material.set_shader_parameter("light_origin", Vector2(light_x, light_y))
	material.set_shader_parameter("seed", rng.randf_range(1.0, 10.0))
	material.set_shader_parameter("pixels", p_pixels)
	if p_colorscheme:
		material.set_shader_parameter("colorscheme", p_colorscheme)

func _ensure_texture() -> void:
	if texture:
		return
	# Create a 100x100 white texture as UV source for the shader
	var img := Image.create(100, 100, false, Image.FORMAT_RGBA8)
	img.fill(Color.WHITE)
	texture = ImageTexture.create_from_image(img)
