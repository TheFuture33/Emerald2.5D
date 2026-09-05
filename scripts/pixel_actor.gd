extends Node3D

const Grid = preload("res://scripts/map_data.gd")
const WALK_SECONDS := 16.0 / 60.0
const RUN_SECONDS := 8.0 / 60.0
const FRAMES := [[3, 0, 4, 0], [5, 1, 6, 1], [7, 2, 8, 2]]
static var texture_cache: Dictionary = {}
var cell := Vector2i.ZERO
var previous_cell := Vector2i.ZERO
var facing := Vector2i.DOWN
var moving := false
var elapsed := 0.0
var duration := WALK_SECONDS
var step_number := 0
var sprite: Sprite3D
var walking: Texture2D
var running: Texture2D
var source_event: Dictionary = {}
var home := Vector2i.ZERO
var wander_timer := 1.5

func configure(sprite_name: String, start: Vector2i, event: Dictionary = {}) -> void:
	cell = start
	previous_cell = start
	home = start
	source_event = event
	position = Grid.position_for(cell)
	walking = original_texture(sprite_name)
	running = original_texture("brendan_running") if sprite_name == "brendan_walking" else walking
	sprite = Sprite3D.new()
	sprite.name = "OriginalPixelArt"
	sprite.texture = walking
	sprite.hframes = 9
	sprite.pixel_size = 1.0 / 16.0
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sprite.shaded = false
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sprite.alpha_scissor_threshold = 0.5
	sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Anchor the bottom of a 16 x 32 plane to the ground, with fixed camera alignment.
	sprite.rotation_degrees.x = -47.0
	sprite.position = Vector3(0, cos(deg_to_rad(47.0)), -sin(deg_to_rad(47.0))) * 0.94
	add_child(sprite)
	var shadow := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.27
	mesh.bottom_radius = 0.27
	mesh.height = 0.003
	mesh.radial_segments = 24
	shadow.mesh = mesh
	shadow.position.y = 0.016
	shadow.scale.z = 0.7
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.09, 0.15, 0.10, 0.22)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shadow.material_override = material
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shadow)
	refresh_frame()

static func original_texture(sprite_name: String) -> Texture2D:
	if texture_cache.has(sprite_name):
		return texture_cache[sprite_name]
	var imported := load("res://assets/sprites/" + sprite_name + ".png") as Texture2D
	assert(imported != null, "Missing original character sprite: " + sprite_name)
	var image := imported.get_image()
	image.convert(Image.FORMAT_RGBA8)
	var key := image.get_pixel(0, 0)
	for y in image.get_height():
		for x in image.get_width():
			if image.get_pixel(x, y).is_equal_approx(key):
				image.set_pixel(x, y, Color.TRANSPARENT)
	var texture := ImageTexture.create_from_image(image)
	texture_cache[sprite_name] = texture
	return texture

func begin_step(destination: Vector2i, run: bool = false) -> void:
	assert(not moving)
	facing = destination - cell
	previous_cell = cell
	cell = destination
	moving = true
	elapsed = 0.0
	duration = RUN_SECONDS if run else WALK_SECONDS
	sprite.texture = running if run else walking
	refresh_frame()

func advance(delta: float) -> bool:
	if not moving:
		refresh_frame()
		return false
	elapsed = minf(elapsed + delta, duration)
	position = Grid.position_for(previous_cell).lerp(Grid.position_for(cell), elapsed / duration)
	if elapsed >= duration - 0.00001:
		moving = false
		previous_cell = cell
		step_number += 1
		refresh_frame()
		return true
	refresh_frame()
	return false

func refresh_frame() -> void:
	if sprite == null:
		return
	var direction := 0 if facing.y > 0 else (1 if facing.y < 0 else 2)
	sprite.flip_h = facing.x > 0
	if moving:
		var phase := (step_number % 2) * 2 + mini(1, int(elapsed / duration * 2.0))
		sprite.frame = FRAMES[direction][phase]
	else:
		sprite.texture = walking
		sprite.frame = direction

func place(destination: Vector2i) -> void:
	cell = destination
	previous_cell = destination
	position = Grid.position_for(cell)
	moving = false
	elapsed = 0.0
	refresh_frame()
