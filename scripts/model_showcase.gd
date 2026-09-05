extends Node3D

const Art = preload("res://scripts/environment_art.gd")
var capture_path := "res://captures/checkpoints/07_model_showcase.png"

func _ready() -> void:
	var environment := WorldEnvironment.new()
	var settings := Environment.new()
	settings.background_mode = Environment.BG_COLOR
	settings.background_color = Color("a6c3ae")
	settings.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	settings.ambient_light_color = Color("d6e6cd")
	settings.ambient_light_energy = 0.75
	settings.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	settings.ssao_enabled = true
	settings.ssao_radius = 1.2
	settings.ssao_intensity = 1.4
	environment.environment = settings
	add_child(environment)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-54.0, -32.0, 0.0)
	sun.light_color = Color("fff0c7")
	sun.light_energy = 1.18
	sun.shadow_enabled = true
	sun.shadow_blur = 2.3
	add_child(sun)
	var ground := MeshInstance3D.new()
	var ground_mesh := PlaneMesh.new()
	ground_mesh.size = Vector2(22.0, 16.0)
	ground.mesh = ground_mesh
	ground.position = Vector3(0.0, -0.025, 0.0)
	var ground_material := StandardMaterial3D.new()
	ground_material.albedo_color = Color("6f9d67")
	ground_material.roughness = 0.98
	ground.material_override = ground_material
	add_child(ground)
	Art.build_house(self, Vector3(-4.2, 0.0, 1.3), false)
	Art.build_house(self, Vector3(3.1, 0.0, 1.3), true)
	Art.build_lab(self, Vector3(-0.6, 0.0, -4.0))
	Art.build_tree(self, Vector3(-8.0, 0.0, -2.8), 101)
	Art.build_tree(self, Vector3(7.5, 0.0, -2.1), 203)
	Art.build_tree(self, Vector3(8.4, 0.0, 4.9), 319)
	for i in range(7):
		Art.build_flower(self, Vector3(-7.0 + float(i) * 0.65, 0.0, 5.3 + sin(float(i)) * 0.25), 400 + i)
	Art.build_sign(self, Vector3(0.3, 0.0, 4.6))
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 14.4
	camera.near = 0.05
	camera.far = 80.0
	add_child(camera)
	camera.current = true
	var target := Vector3(0.0, 1.2, 0.2)
	var pitch := deg_to_rad(47.0)
	camera.position = target + Vector3(0.0, sin(pitch), cos(pitch)) * 22.0
	camera.look_at(target, Vector3.UP)
	await get_tree().process_frame
	await get_tree().create_timer(0.8).timeout
	var image := get_viewport().get_texture().get_image()
	var absolute := ProjectSettings.globalize_path(capture_path)
	DirAccess.make_dir_recursive_absolute(absolute.get_base_dir())
	var result := image.save_png(absolute)
	print("MODEL_SHOWCASE_CAPTURE=", absolute)
	print("MODEL_SHOWCASE_RESULT=", result)
	get_tree().quit(0 if result == OK else 1)
