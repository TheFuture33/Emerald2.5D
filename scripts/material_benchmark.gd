extends Node3D

const BRENDAN_SOURCE := "res://local_assets/source/graphics/object_events/pics/people/brendan/walking.png"
const TILE_WORLD := 1.0
const BRENDAN_PIXEL_WORLD := TILE_WORLD / 16.0
const CAMERA_PITCH := 47.0
const CAMERA_YAW := 0.0
const ORTHO_SIZE := 9.2

var camera: Camera3D
var capture_name := ""
var mats: Dictionary = {}

func _ready() -> void:
    _read_args()
    _build_materials()
    _build_environment()
    _build_stage()
    _build_architecture_swatch()
    _build_foliage_swatch()
    _build_water_swatch()
    _build_brendan_reference()
    _build_camera()
    if not capture_name.is_empty():
        await get_tree().process_frame
        await get_tree().process_frame
        await RenderingServer.frame_post_draw
        _capture_and_quit()
func _read_args() -> void:
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with("--capture="):
            capture_name = arg.trim_prefix("--capture=")

func _build_environment() -> void:
    var world := WorldEnvironment.new()
    var env := Environment.new()
    env.background_mode = Environment.BG_COLOR
    env.background_color = Color("bccdca")
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color("d3e1df")
    env.ambient_light_energy = 0.42
    env.tonemap_mode = Environment.TONE_MAPPER_AGX
    world.environment = env
    add_child(world)

    var sun := DirectionalLight3D.new()
    sun.name = "WarmKey"
    sun.rotation_degrees = Vector3(-50.0, -32.0, 0.0)
    sun.light_color = Color("fff0d6")
    sun.light_energy = 0.78
    sun.shadow_enabled = true
    sun.shadow_blur = 3.5
    sun.shadow_opacity = 0.56
    add_child(sun)
    var fill := DirectionalLight3D.new()
    fill.name = "CoolFill"
    fill.rotation_degrees = Vector3(-34.0, 148.0, 0.0)
    fill.light_color = Color("d4e8ff")
    fill.light_energy = 0.12
    fill.shadow_enabled = false
    add_child(fill)

func _build_materials() -> void:
    mats.grass = _pixel_mat(_make_grass_texture(), 0.94, 10.0, 6.0)
    mats.dirt = _pixel_mat(_make_dirt_texture(), 0.96, 4.0, 6.0)
    mats.plaster = _pixel_mat(_make_plaster_texture(), 0.92, 4.0, 2.0)
    mats.wood = _pixel_mat(_make_wood_texture(), 0.86, 4.0, 2.0)
    mats.roof = _pixel_mat(_make_roof_texture(), 0.90, 10.0, 2.0)
    mats.foliage = _pixel_mat(_make_foliage_texture(), 0.95, 2.0, 2.0)
    mats.stone = _pixel_mat(_make_stone_texture(), 0.91, 4.0, 2.0)
    mats.water = _water_material(_make_water_texture())

func _pixel_mat(texture: Texture2D, roughness: float, repeat_x: float, repeat_y: float = -1.0) -> StandardMaterial3D:
    var mat := StandardMaterial3D.new()
    mat.albedo_texture = texture
    mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
    mat.roughness = roughness
    var ry := repeat_x if repeat_y < 0.0 else repeat_y
    mat.uv1_scale = Vector3(repeat_x, ry, 1.0)
    return mat
func _texture_from_image(image: Image) -> Texture2D:
    return ImageTexture.create_from_image(image)

func _new_image(base: Color) -> Image:
    var image := Image.create(16, 16, false, Image.FORMAT_RGBA8)
    image.fill(base)
    return image

func _make_grass_texture() -> Texture2D:
    var image := _new_image(Color("559a74"))
    var dark := Color("4a8063")
    var light := Color("5f9672")
    for point in [Vector2i(2,3),Vector2i(10,2),Vector2i(6,8),Vector2i(13,11)]:
        image.set_pixel(point.x, point.y, light)
        if point.x + 1 < 16:
            image.set_pixel(point.x + 1, point.y, light)
    for point in [Vector2i(4,12),Vector2i(12,6),Vector2i(1,9)]:
        image.set_pixel(point.x, point.y, dark)
    return _texture_from_image(image)

func _make_dirt_texture() -> Texture2D:
    var image := _new_image(Color("ad8d5a"))
    var dark := Color("866944")
    var light := Color("bea36a")
    for point in [Vector2i(2,3),Vector2i(11,2),Vector2i(6,7),Vector2i(13,10),Vector2i(3,13)]:
        image.set_pixel(point.x, point.y, dark)
    for point in [Vector2i(5,4),Vector2i(9,9),Vector2i(14,14)]:
        image.set_pixel(point.x, point.y, light)
        if point.x + 1 < 16:
            image.set_pixel(point.x + 1, point.y, light)
    return _texture_from_image(image)

func _make_plaster_texture() -> Texture2D:
    var image := _new_image(Color("d8d1bd"))
    var dark := Color("c0b9a7")
    var light := Color("e9e2cf")
    for y in 16:
        for x in 16:
            var n := x * 11 + y * 23
            if n % 67 == 0:
                image.set_pixel(x, y, dark)
            elif n % 83 == 0:
                image.set_pixel(x, y, light)
    return _texture_from_image(image)
func _make_wood_texture() -> Texture2D:
    var image := _new_image(Color("7d5737"))
    var dark := Color("5b3d29")
    var light := Color("9e6a42")
    for x in range(1, 16, 4):
        for y in 16:
            image.set_pixel(x, y, dark if y % 5 != 0 else light)
    image.set_pixel(11, 4, light)
    image.set_pixel(12, 4, light)
    image.set_pixel(11, 5, dark)
    return _texture_from_image(image)
func _make_roof_texture() -> Texture2D:
    var image := _new_image(Color("b75f4a"))
    var dark := Color("8f4639")
    var light := Color("cf7256")
    for y in [3,7,11,15]:
        for x in 16:
            image.set_pixel(x, y, dark)
    for point in [Vector2i(1,1),Vector2i(6,1),Vector2i(11,1),Vector2i(3,5),Vector2i(8,5),Vector2i(13,5),Vector2i(1,9),Vector2i(6,9),Vector2i(11,9),Vector2i(3,13),Vector2i(8,13),Vector2i(13,13)]:
        image.set_pixel(point.x, point.y, light)
        if point.x + 1 < 16:
            image.set_pixel(point.x + 1, point.y, light)
    return _texture_from_image(image)

func _make_foliage_texture() -> Texture2D:
    var image := _new_image(Color("428356"))
    var dark := Color("295e40")
    var light := Color("65a568")
    for y in 16:
        for x in 16:
            var n := x * 19 + y * 31
            if n % 47 == 0:
                image.set_pixel(x, y, light)
            elif n % 61 == 0:
                image.set_pixel(x, y, dark)
    return _texture_from_image(image)
func _make_stone_texture() -> Texture2D:
    var image := _new_image(Color("858f89"))
    var dark := Color("707a75")
    var light := Color("9fa8a1")
    for point in [Vector2i(2,3),Vector2i(10,2),Vector2i(6,10),Vector2i(13,12)]:
        image.set_pixel(point.x, point.y, dark)
    for point in [Vector2i(4,6),Vector2i(12,8),Vector2i(1,13)]:
        image.set_pixel(point.x, point.y, light)
    return _texture_from_image(image)

func _make_water_texture() -> Texture2D:
    var image := _new_image(Color("4aa6b0"))
    var dark := Color("297f93")
    var light := Color("7bc5c2")
    for y in range(2, 16, 4):
        for x in 16:
            if (x + y) % 5 < 2:
                image.set_pixel(x, y, light)
            elif (x + y) % 7 == 0:
                image.set_pixel(x, y + 1 if y + 1 < 16 else y, dark)
    return _texture_from_image(image)

func _water_material(texture: Texture2D) -> StandardMaterial3D:
    var mat := StandardMaterial3D.new()
    mat.albedo_texture = texture
    mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
    mat.uv1_scale = Vector3(3.0, 2.0, 1.0)
    mat.roughness = 0.24
    mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    mat.albedo_color = Color(1.0, 1.0, 1.0, 0.88)
    mat.emission_enabled = true
    mat.emission = Color("175d6b")
    mat.emission_energy_multiplier = 0.08
    return mat
func _box(root: Node3D, node_name: String, pos: Vector3, size: Vector3, mat: Material, rot := Vector3.ZERO) -> MeshInstance3D:
    var node := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = size
    node.name = node_name
    node.mesh = mesh
    node.position = pos
    node.rotation_degrees = rot
    node.material_override = mat
    root.add_child(node)
    return node

func _plane(root: Node3D, node_name: String, pos: Vector3, size: Vector2, mat: Material) -> MeshInstance3D:
    var node := MeshInstance3D.new()
    var mesh := PlaneMesh.new()
    mesh.size = size
    node.name = node_name
    node.mesh = mesh
    node.position = pos
    node.material_override = mat
    root.add_child(node)
    return node

func _sphere(root: Node3D, node_name: String, pos: Vector3, scale_value: Vector3, mat: Material) -> MeshInstance3D:
    var node := MeshInstance3D.new()
    var mesh := SphereMesh.new()
    mesh.radius = 1.0
    mesh.height = 2.0
    mesh.radial_segments = 12
    mesh.rings = 7
    node.name = node_name
    node.mesh = mesh
    node.position = pos
    node.scale = scale_value
    node.material_override = mat
    root.add_child(node)
    return node
func _build_stage() -> void:
    var root := Node3D.new()
    root.name = "MaterialCourtyard"
    add_child(root)
    _box(root, "GrassGround", Vector3(0.0, -0.11, 0.35), Vector3(11.8, 0.20, 7.2), mats.grass)
    _box(root, "DirtPath", Vector3(-0.35, 0.015, 1.05), Vector3(2.05, 0.07, 4.55), mats.dirt)


    var grass_dark := StandardMaterial3D.new()
    grass_dark.albedo_color = Color("376f52")
    grass_dark.roughness = 1.0
    for p in [Vector3(-4.4,0.10,2.4), Vector3(-3.9,0.10,1.9), Vector3(1.7,0.10,2.7), Vector3(2.0,0.10,2.25)]:
        _grass_tuft(root, p, grass_dark)

func _grass_tuft(root: Node3D, pos: Vector3, mat: Material) -> void:
    _box(root, "GrassBladeA", pos + Vector3(-0.06,0.08,0), Vector3(0.05,0.18,0.035), mat, Vector3(0,0,-12))
    _box(root, "GrassBladeB", pos + Vector3(0.04,0.07,0.02), Vector3(0.05,0.16,0.035), mat, Vector3(0,0,14))
    _box(root, "GrassBladeC", pos + Vector3(0.0,0.06,-0.05), Vector3(0.04,0.14,0.035), mat, Vector3(0,0,3))
func _build_architecture_swatch() -> void:
    var root := Node3D.new()
    root.name = "ArchitectureSwatch"
    add_child(root)
    var center := Vector3(-2.75, 0.0, -2.15)
    _box(root, "PlasterWall", center + Vector3(0,0.98,0), Vector3(4.25,1.96,0.42), mats.plaster)
    _box(root, "WoodBeamTop", center + Vector3(0,1.82,0.24), Vector3(4.45,0.18,0.18), mats.wood)
    _box(root, "WoodPostL", center + Vector3(-1.86,0.97,0.24), Vector3(0.20,1.82,0.18), mats.wood)
    _box(root, "WoodPostR", center + Vector3(1.86,0.97,0.24), Vector3(0.20,1.82,0.18), mats.wood)
    _box(root, "WoodSill", center + Vector3(0,0.20,0.24), Vector3(4.45,0.18,0.18), mats.wood)

    var glass := StandardMaterial3D.new()
    glass.albedo_color = Color("4c7d82")
    glass.roughness = 0.30
    _box(root, "WindowFrame", center + Vector3(-0.95,1.03,0.27), Vector3(1.25,0.80,0.15), mats.wood)
    _box(root, "WindowGlass", center + Vector3(-0.95,1.03,0.36), Vector3(0.94,0.53,0.05), glass)
    _box(root, "Door", center + Vector3(0.92,0.83,0.28), Vector3(0.82,1.52,0.18), mats.wood)
    _box(root, "StoneStep", center + Vector3(0.92,0.09,0.60), Vector3(1.15,0.18,0.70), mats.stone)

    _roof_strip(root, center + Vector3(0,2.22,0.33), -29.0)
    var roof_back_mat := StandardMaterial3D.new()
    roof_back_mat.albedo_color = Color("a95343")
    roof_back_mat.roughness = 0.90
    var roof_back := _plane(root, "RoofBackFill", center + Vector3(0,2.12,-0.10), Vector2(4.75,0.28), roof_back_mat)
    roof_back.rotation_degrees.x = 29.0
func _roof_strip(root: Node3D, pos: Vector3, pitch: float) -> void:
    var roof := _plane(root, "RoofSlope", pos, Vector2(4.75,0.92), mats.roof)
    roof.rotation_degrees.x = pitch

func _build_foliage_swatch() -> void:
    var root := Node3D.new()
    root.name = "FoliageSwatch"
    root.position = Vector3(2.85,0.0,-1.75)
    add_child(root)
    _box(root, "Planter", Vector3(0,0.24,0), Vector3(2.35,0.48,1.45), mats.stone)

    var stem := StandardMaterial3D.new()
    stem.albedo_color = Color("6d543b")
    stem.roughness = 0.92
    _box(root, "Stem", Vector3(0,0.82,0), Vector3(0.30,1.18,0.30), stem)

    var dark := StandardMaterial3D.new()
    dark.albedo_color = Color("35784d")
    dark.roughness = 0.96
    _sphere(root, "LeafBase", Vector3(0,1.25,0.05), Vector3(1.08,0.55,0.72), dark)
    _sphere(root, "LeafLeft", Vector3(-0.64,1.42,0.05), Vector3(0.72,0.64,0.62), mats.foliage)
    _sphere(root, "LeafRight", Vector3(0.64,1.42,0.05), Vector3(0.72,0.64,0.62), mats.foliage)
    _sphere(root, "LeafTop", Vector3(0,1.78,-0.04), Vector3(0.88,0.62,0.70), mats.foliage)
func _build_water_swatch() -> void:
    var root := Node3D.new()
    root.name = "WaterSwatch"
    root.position = Vector3(3.15,0.0,1.78)
    add_child(root)
    var deep := StandardMaterial3D.new()
    deep.albedo_color = Color("296f7d")
    deep.roughness = 0.50
    _box(root, "PoolBed", Vector3(0,-0.03,0), Vector3(2.85,0.12,2.05), deep)
    _plane(root, "WaterSurface", Vector3(0,0.055,0), Vector2(2.60,1.80), mats.water)
    _box(root, "BorderNorth", Vector3(0,0.08,-1.02), Vector3(3.05,0.18,0.20), mats.stone)
    _box(root, "BorderSouth", Vector3(0,0.08,1.02), Vector3(3.05,0.18,0.20), mats.stone)
    _box(root, "BorderWest", Vector3(-1.43,0.08,0), Vector3(0.20,0.18,1.86), mats.stone)
    _box(root, "BorderEast", Vector3(1.43,0.08,0), Vector3(0.20,0.18,1.86), mats.stone)

    var glint := StandardMaterial3D.new()
    glint.albedo_color = Color("b2e0d5")
    glint.emission_enabled = true
    glint.emission = Color("79c8c2")
    glint.emission_energy_multiplier = 0.22
    glint.roughness = 0.18
    _box(root, "PixelGlintA", Vector3(-0.55,0.075,-0.25), Vector3(0.62,0.018,0.06), glint)
    _box(root, "PixelGlintB", Vector3(0.62,0.075,0.36), Vector3(0.44,0.018,0.06), glint)
func _build_brendan_reference() -> void:
    var root := Node3D.new()
    root.name = "BrendanScaleReference"
    root.position = Vector3(-0.30,0.0,1.70)
    add_child(root)

    var shadow := MeshInstance3D.new()
    var shadow_mesh := CylinderMesh.new()
    shadow_mesh.top_radius = 0.31
    shadow_mesh.bottom_radius = 0.31
    shadow_mesh.height = 0.016
    shadow_mesh.radial_segments = 24
    shadow.mesh = shadow_mesh
    shadow.position.y = 0.012
    var shadow_mat := StandardMaterial3D.new()
    shadow_mat.albedo_color = Color(0.06,0.09,0.08,0.22)
    shadow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    shadow_mat.roughness = 1.0
    shadow.material_override = shadow_mat
    root.add_child(shadow)

    var sprite := Sprite3D.new()
    sprite.name = "OriginalBrendan"
    sprite.texture = _brendan_texture()
    sprite.hframes = 9
    sprite.frame = 0
    sprite.pixel_size = BRENDAN_PIXEL_WORLD
    sprite.position.y = 1.0
    sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
    sprite.shaded = false
    sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    root.add_child(sprite)
func _brendan_texture() -> Texture2D:
    var texture := load(BRENDAN_SOURCE) as Texture2D
    var image := texture.get_image()
    image.convert(Image.FORMAT_RGBA8)
    var key := image.get_pixel(0, 0)
    for y in image.get_height():
        for x in image.get_width():
            var color := image.get_pixel(x, y)
            if abs(color.r-key.r) + abs(color.g-key.g) + abs(color.b-key.b) < 0.015:
                color.a = 0.0
                image.set_pixel(x, y, color)
    return ImageTexture.create_from_image(image)

func _build_camera() -> void:
    camera = Camera3D.new()
    camera.name = "BenchmarkCamera"
    camera.projection = Camera3D.PROJECTION_ORTHOGONAL
    camera.size = ORTHO_SIZE
    camera.near = 0.05
    camera.far = 80.0
    camera.current = true
    add_child(camera)
    var target := Vector3(0.0,1.05,-0.15)
    var radius := 14.0
    var angle := deg_to_rad(CAMERA_PITCH)
    var horizontal := cos(angle) * radius
    camera.position = target + Vector3(0.0, sin(angle) * radius, horizontal)
    camera.look_at(target, Vector3.UP)
func _capture_and_quit() -> void:
    var image := get_viewport().get_texture().get_image()
    var file_name := capture_name + ".png"
    var path := ProjectSettings.globalize_path("res://captures/work/" + file_name)
    var result: Error = image.save_png(path)
    if result == OK:
        print("MATERIAL_CAPTURE=" + path)
        print("CAMERA_PITCH=%.1f" % CAMERA_PITCH)
        print("CAMERA_YAW=%.1f" % CAMERA_YAW)
        print("ORTHO_SIZE=%.1f" % ORTHO_SIZE)
    else:
        push_error("Material benchmark screenshot failed")
    get_tree().quit()
