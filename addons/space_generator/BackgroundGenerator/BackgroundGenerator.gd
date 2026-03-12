extends Control

@onready var background: ColorRect = $CanvasLayer/Background
@onready var starstuff: ColorRect = $StarStuff
@onready var nebulae: ColorRect = $Nebulae
@onready var starcontainer: Node2D = $StarContainer
var big_star_scene := preload("res://addons/space_generator/BackgroundGenerator/BigStar.tscn")

@export var colorscheme: GradientTexture1D

var should_tile := false
var reduce_background := false
var mirror_size := Vector2(200, 200)
var star_objects: Array = []

func set_mirror_size(new: Vector2) -> void:
	mirror_size = new

func toggle_tile() -> void:
	should_tile = !should_tile
	starstuff.material.set_shader_parameter("should_tile", should_tile)
	nebulae.material.set_shader_parameter("should_tile", should_tile)
	_make_new_stars()

func toggle_reduce_background() -> void:
	reduce_background = !reduce_background
	starstuff.material.set_shader_parameter("reduce_background", reduce_background)
	nebulae.material.set_shader_parameter("reduce_background", reduce_background)

func generate_new() -> void:
	starstuff.material.set_shader_parameter("seed", randf_range(1.0, 10.0))
	starstuff.material.set_shader_parameter("pixels", max(size.x, size.y))

	var aspect := Vector2(1, 1)
	if size.x > size.y:
		aspect = Vector2(size.x / size.y, 1.0)
	else:
		aspect = Vector2(1.0, size.y / size.x)

	starstuff.material.set_shader_parameter("uv_correct", aspect)
	nebulae.material.set_shader_parameter("seed", randf_range(1.0, 10.0))
	nebulae.material.set_shader_parameter("pixels", max(size.x, size.y))
	nebulae.material.set_shader_parameter("uv_correct", aspect)

	_make_new_stars()

func generate_with_seed(bg_seed: float) -> void:
	# Deterministic generation from a single seed
	var rng := RandomNumberGenerator.new()
	rng.seed = int(bg_seed * 1000.0)

	starstuff.material.set_shader_parameter("seed", rng.randf_range(1.0, 10.0))
	starstuff.material.set_shader_parameter("pixels", max(size.x, size.y))

	var aspect := Vector2(1, 1)
	if size.x > size.y:
		aspect = Vector2(size.x / size.y, 1.0)
	else:
		aspect = Vector2(1.0, size.y / size.x)

	starstuff.material.set_shader_parameter("uv_correct", aspect)
	nebulae.material.set_shader_parameter("seed", rng.randf_range(1.0, 10.0))
	nebulae.material.set_shader_parameter("pixels", max(size.x, size.y))
	nebulae.material.set_shader_parameter("uv_correct", aspect)

	_make_new_stars_seeded(rng)

func _make_new_stars() -> void:
	for s in star_objects:
		s.queue_free()
	star_objects = []

	var star_amount := int(max(size.x, size.y) / 20)
	star_amount = max(star_amount, 1)
	for i in randi() % star_amount:
		_place_big_star(null)

func _make_new_stars_seeded(rng: RandomNumberGenerator) -> void:
	for s in star_objects:
		s.queue_free()
	star_objects = []

	var star_amount := int(max(size.x, size.y) / 20)
	star_amount = max(star_amount, 1)
	for i in rng.randi() % star_amount:
		_place_big_star(rng)

func _place_big_star(rng: RandomNumberGenerator) -> void:
	var pos := Vector2()
	if rng:
		pos = Vector2(int(rng.randf_range(0, size.x)), int(rng.randf_range(0, size.y)))
	else:
		pos = Vector2(int(randf_range(0, size.x)), int(randf_range(0, size.y)))

	var star: Sprite2D = big_star_scene.instantiate()
	star.position = pos
	starcontainer.add_child(star)
	star_objects.append(star)

var animate_noise := true
const NOISE_DRIFT_SPEED := 0.548

func _process(delta: float) -> void:
	if not animate_noise:
		return
	var raw = starstuff.material.get_shader_parameter("time_offset")
	var t: float = (raw if raw != null else 0.0) + delta * NOISE_DRIFT_SPEED
	starstuff.material.set_shader_parameter("time_offset", t)
	nebulae.material.set_shader_parameter("time_offset", t)

func set_colors(new_scheme: GradientTexture1D, new_background: Color) -> void:
	colorscheme = new_scheme
	starstuff.material.set_shader_parameter("colorscheme", colorscheme)
	nebulae.material.set_shader_parameter("colorscheme", colorscheme)
	nebulae.material.set_shader_parameter("background_color", new_background)
	for s in star_objects:
		s.material.set_shader_parameter("colorscheme", colorscheme)

func set_background_color(c: Color) -> void:
	background.color = c
	nebulae.material.set_shader_parameter("background_color", c)

func toggle_dust() -> void:
	starstuff.visible = !starstuff.visible

func toggle_stars() -> void:
	starcontainer.visible = !starcontainer.visible

func toggle_nebulae() -> void:
	nebulae.visible = !nebulae.visible
