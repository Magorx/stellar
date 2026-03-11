extends Sprite2D

func _ready() -> void:
	_ensure_texture()
	var atlas_tex := texture as AtlasTexture
	if atlas_tex:
		atlas_tex = atlas_tex.duplicate()
		atlas_tex.region.position.x = (randi() % 5) * 25.0
		texture = atlas_tex

static var _star_atlas: ImageTexture

func _ensure_texture() -> void:
	if texture:
		# Check if the atlas loaded properly
		var atlas_tex := texture as AtlasTexture
		if atlas_tex and atlas_tex.atlas:
			return
	# Generate a simple 5-frame star atlas (125x25) programmatically
	if not _star_atlas:
		var img := Image.create(125, 25, false, Image.FORMAT_RGBA8)
		img.fill(Color(0, 0, 0, 0))
		for frame in 5:
			var cx := frame * 25 + 12
			var cy := 12
			var r: float = 3.0 + frame * 1.5
			for y in 25:
				for x in 25:
					var px := frame * 25 + x
					var dist := Vector2(px - cx, y - cy).length()
					if dist < r:
						var brightness := 1.0 - (dist / r)
						img.set_pixel(px, y, Color(brightness, brightness, brightness, brightness))
		_star_atlas = ImageTexture.create_from_image(img)
	var atlas_tex := AtlasTexture.new()
	atlas_tex.atlas = _star_atlas
	atlas_tex.region = Rect2(25, 0, 25, 25)
	texture = atlas_tex
