extends Node3D

const Grid = preload("res://scripts/map_data.gd")
const Actor = preload("res://scripts/pixel_actor.gd")
const Art = preload("res://scripts/environment_art.gd")
const Terrain = preload("res://scripts/terrain.gd")
const Interiors = preload("res://scripts/interior_art.gd")
const Hud = preload("res://scripts/hud.gd")
const DIRECTIONS := [Vector2i.DOWN, Vector2i.UP, Vector2i.LEFT, Vector2i.RIGHT]

var grid = Grid.new()
var map_name := Grid.TOWN
var map_root: Node3D
var player
var actors: Array = []
var camera: Camera3D
var hud
var overview := false
var transitioning := false
var focused := true
var camera_target := Vector3.ZERO
var rng := RandomNumberGenerator.new()
var capture_path := ""
var route_cooldown := 0.0

func _ready() -> void:
	rng.seed = 71813
	setup_input()
	setup_light()
	hud = Hud.new()
	add_child(hud)
	camera = Camera3D.new()
	camera.name = "FixedEmeraldCamera"
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.near = 0.05
	camera.far = 150.0
	camera.current = true
	add_child(camera)
	load_map(Grid.TOWN, Vector2i(10, 10))
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--capture="):
			capture_path = argument.trim_prefix("--capture=")
		elif argument == "--overview":
			overview = true
	if not capture_path.is_empty():
		capture_later()
	print("LITTLEROOT_READY: 6 source maps, 3 exterior entrances, original actors")

func setup_input() -> void:
	var bindings := {"north": [KEY_W, KEY_UP], "south": [KEY_S, KEY_DOWN],
		"west": [KEY_A, KEY_LEFT], "east": [KEY_D, KEY_RIGHT], "run": [KEY_SHIFT],
		"interact": [KEY_E, KEY_SPACE, KEY_ENTER], "overview": [KEY_TAB],
		"fullscreen": [KEY_F11], "reset": [KEY_R]}
	for action in bindings:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for code in bindings[action]:
			var key := InputEventKey.new()
			key.physical_keycode = code
			InputMap.action_add_event(action, key)

func setup_light() -> void:
	var world := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("a8c1a4")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("c9e0dc")
	environment.ambient_light_energy = 0.64
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.ssao_enabled = true
	environment.ssao_radius = 1.1
	environment.ssao_intensity = 1.6
	environment.ssao_light_affect = 0.3
	environment.fog_enabled = true
	environment.fog_light_color = Color("d0dfb3")
	environment.fog_density = 0.0015
	world.environment = environment
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.name = "AfternoonSun"
	sun.rotation_degrees = Vector3(-56, -32, 0)
	sun.light_color = Color("fff1cc")
	sun.light_energy = 1.2
	sun.shadow_enabled = true
	sun.shadow_blur = 2.2
	sun.shadow_opacity = 0.67
	sun.directional_shadow_max_distance = 85.0
	add_child(sun)

func load_map(destination: String, cell: Vector2i) -> void:
	if map_root != null:
		remove_child(map_root)
		map_root.queue_free()
	map_name = destination
	map_root = Node3D.new()
	map_root.name = destination
	add_child(map_root)
	actors.clear()
	var record: Dictionary = grid.maps[destination]
	if destination == Grid.TOWN:
		Terrain.build(map_root, record)
		for warp in record.warps:
			var door := Grid.position_for(Vector2i(int(warp.x), int(warp.y)))
			if str(warp.dest_map).ends_with("LAB"):
				Art.build_lab(map_root, door)
			else:
				Art.build_house(map_root, door, str(warp.dest_map).contains("MAYS"))
	else:
		var interior_builder = Interiors.new()
		interior_builder.build(map_root, destination, record)
	spawn_source_actors(record)
	player = Actor.new()
	player.name = "Brendan"
	map_root.add_child(player)
	player.configure("brendan_walking", cell)
	assert(grid.passable(destination, cell), "Player must spawn on a passable source cell")
	player.facing = Vector2i.DOWN
	hud.set_location(destination)
	camera_target = Grid.position_for(cell)
	update_camera(1.0)

func spawn_source_actors(record: Dictionary) -> void:
	var sprite_ids := {"OBJ_EVENT_GFX_TWIN": "twin", "OBJ_EVENT_GFX_FAT_MAN": "fat_man", "OBJ_EVENT_GFX_BOY_2": "boy_2"}
	if map_name != Grid.TOWN:
		sprite_ids = {"OBJ_EVENT_GFX_SCIENTIST_1": "scientist_1", "OBJ_EVENT_GFX_PROF_BIRCH": "prof_birch"}
		if map_name.ends_with("1F"):
			sprite_ids["OBJ_EVENT_GFX_MOM"] = "mom"
	for event in record.objects:
		if not sprite_ids.has(event.graphics_id):
			continue
		var actor = Actor.new()
		map_root.add_child(actor)
		actor.configure(sprite_ids[event.graphics_id], Vector2i(int(event.x), int(event.y)), event)
		actor.wander_timer = rng.randf_range(1.5, 4.0)
		actor.facing = Vector2i.UP if str(event.movement_type).ends_with("UP") else Vector2i.DOWN
		actor.refresh_frame()
		actors.append(actor)

func occupied_cells(except_actor = null) -> Array:
	var occupied: Array = []
	for actor in actors:
		if actor == except_actor:
			continue
		occupied.append(actor.cell)
		if actor.moving:
			occupied.append(actor.previous_cell)
	if except_actor != null and player != null:
		occupied.append(player.cell)
		if player.moving:
			occupied.append(player.previous_cell)
	return occupied

func request_step(direction: Vector2i) -> bool:
	if transitioning or hud.open or player.moving:
		return false
	player.facing = direction
	player.refresh_frame()
	var destination: Vector2i = player.cell + direction
	if map_name == Grid.TOWN and destination.y < 0 and destination.x in [10, 11]:
		if route_cooldown <= 0:
			hud.say("Route 101 ligt voorbij Littleroot.\nDeze speeltest bevat het dorp en de gebouwen.", "ROUTE 101")
			route_cooldown = 2.0
		return false
	if not grid.can_step(map_name, player.cell, destination, occupied_cells()):
		return false
	player.begin_step(destination, Input.is_action_pressed("run") and bool(grid.maps[map_name].allow_running))
	return true

func _physics_process(delta: float) -> void:
	if player == null:
		return
	update_camera(delta)
	if transitioning or not focused:
		return
	route_cooldown = maxf(0.0, route_cooldown - delta)
	if hud.open:
		return
	var completed: bool = player.advance(delta)
	if completed:
		var warp: Dictionary = grid.warp_at(map_name, player.cell)
		if not warp.is_empty():
			take_warp(warp)
			return
	if not player.moving:
		var direction := input_direction()
		if direction != Vector2i.ZERO:
			request_step(direction)
	for actor in actors:
		if actor.moving:
			actor.advance(delta)
			continue
		actor.wander_timer -= delta
		if actor.wander_timer > 0 or not str(actor.source_event.movement_type).contains("WANDER"):
			continue
		actor.wander_timer = rng.randf_range(1.0, 3.5)
		var direction: Vector2i = DIRECTIONS[rng.randi_range(0, 3)]
		var target: Vector2i = actor.cell + direction
		var offset: Vector2i = (target - actor.home).abs()
		if offset.x > int(actor.source_event.movement_range_x) or offset.y > int(actor.source_event.movement_range_y):
			continue
		if grid.can_step(map_name, actor.cell, target, occupied_cells(actor)) and grid.warp_at(map_name, target).is_empty():
			actor.begin_step(target)
	update_prompt()

func input_direction() -> Vector2i:
	# A fixed cardinal priority avoids diagonal movement and facing interpolation.
	for pair in [["south", Vector2i.DOWN], ["north", Vector2i.UP], ["west", Vector2i.LEFT], ["east", Vector2i.RIGHT]]:
		if Input.is_action_pressed(pair[0]):
			return pair[1]
	return Vector2i.ZERO

func interact() -> void:
	if transitioning:
		return
	if hud.open:
		hud.advance()
		return
	if player.moving:
		return
	var target: Vector2i = player.cell + player.facing
	for actor in actors:
		if actor.cell == target and not actor.moving:
			actor.facing = -player.facing
			actor.refresh_frame()
			var text: String = grid.text_for_script(str(actor.source_event.script))
			if text.is_empty():
				text = "Je kunt dit gebouw verkennen.\nVerhaalgebeurtenissen komen na deze omgevingstest."
			hud.say(text, "LITTLEROOT")
			return
	var sign: Dictionary = grid.sign_at(map_name, target)
	if not sign.is_empty():
		hud.say(grid.text_for_script(str(sign.script)), "WEGWIJZER")
		return
	var warp: Dictionary = grid.warp_at(map_name, target)
	if not warp.is_empty():
		request_step(player.facing)

func update_prompt() -> void:
	var target: Vector2i = player.cell + player.facing
	hud.prompt.text = ""
	if player.moving:
		return
	if not grid.sign_at(map_name, target).is_empty():
		hud.prompt.text = "E   Bord lezen"
	elif not grid.warp_at(map_name, target).is_empty():
		hud.prompt.text = "E   Naar binnen" if map_name == Grid.TOWN else "E   Doorgang"
	else:
		for actor in actors:
			if actor.cell == target:
				hud.prompt.text = "E   Praten"

func take_warp(warp: Dictionary) -> void:
	transitioning = true
	hud.prompt.text = ""
	var fade := create_tween()
	fade.tween_property(hud.dimmer, "color:a", 1.0, 0.16)
	await fade.finished
	var target: Dictionary = grid.warp_destination(warp)
	var cell: Vector2i = arrival_cell(target.map, target.cell)
	load_map(target.map, cell)
	var reveal := create_tween()
	reveal.tween_property(hud.dimmer, "color:a", 0.0, 0.20)
	await reveal.finished
	transitioning = false

func arrival_cell(destination: String, warp_cell: Vector2i) -> Vector2i:
	var outward := Vector2i.DOWN
	if destination != Grid.TOWN and warp_cell.y >= int(grid.maps[destination].height) - 2:
		outward = Vector2i.UP
	for offset in [outward, Vector2i.LEFT, Vector2i.RIGHT, -outward]:
		if grid.passable(destination, warp_cell + offset) and grid.warp_at(destination, warp_cell + offset).is_empty():
			return warp_cell + offset
	return warp_cell

func update_camera(delta: float) -> void:
	if camera == null or player == null:
		return
	var record: Dictionary = grid.maps[map_name]
	var target: Vector3 = player.position + Vector3(0, 0.50, -0.6)
	var height: float = get_viewport().get_visible_rect().size.y
	var zoom_factor := 2.0 if overview and map_name == Grid.TOWN else 4.0
	camera.size = height / (16.0 * zoom_factor)
	if overview or map_name != Grid.TOWN:
		target = Vector3((float(record.width) - 1) * 0.5, 0.3, (float(record.height) - 1) * Grid.Z_SCALE * 0.5)
		if map_name != Grid.TOWN:
			camera.size = maxf(11.0, float(record.height) + 1.8)
	else:
		target.x = clampf(target.x, 8.5, 11.0)
		target.z = clampf(target.z, 6.2, 22.6)
	camera_target = camera_target.lerp(target, minf(1.0, delta * 10.0))
	# Quantize the projected camera axes so nearest-filtered original pixels stay stable.
	var camera_up := Vector3(0, cos(deg_to_rad(47.0)), -sin(deg_to_rad(47.0)))
	var unit: float = camera.size / height
	var snapped := camera_target
	snapped.x = snappedf(snapped.x, unit)
	snapped += camera_up * (snappedf(snapped.dot(camera_up), unit) - snapped.dot(camera_up))
	camera.position = snapped + Vector3(0, sin(deg_to_rad(47.0)), cos(deg_to_rad(47.0))) * 42.0
	camera.rotation_degrees = Vector3(-47, 0, 0)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact") and not event.is_echo():
		interact()
	elif event.is_action_pressed("overview") and not event.is_echo():
		overview = not overview
	elif event.is_action_pressed("fullscreen") and not event.is_echo():
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN else DisplayServer.WINDOW_MODE_FULLSCREEN)
	elif event.is_action_pressed("reset") and not event.is_echo() and not transitioning:
		hud.open = false
		hud.dialogue.hide()
		load_map(Grid.TOWN, Vector2i(10, 10))
	elif event.is_action_pressed("ui_cancel") and hud.open:
		hud.open = false
		hud.dialogue.hide()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		focused = false
		Input.flush_buffered_events()
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		focused = true

func capture_later() -> void:
	await get_tree().create_timer(2.5).timeout
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(capture_path.get_base_dir())
	var result := get_viewport().get_texture().get_image().save_png(capture_path)
	print("CAPTURE_RESULT: ", result, " ", capture_path)
	get_tree().quit(0 if result == OK else 1)
