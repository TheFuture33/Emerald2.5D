extends Node3D

const BRENDAN_SOURCE := "res://local_assets/source/graphics/object_events/pics/people/brendan/walking.png"
const CAMERA_PITCH := 47.0
const CAMERA_YAW := 0.0
const ORTHO_SIZE := 9.2
const SPRITE_PIXEL_WORLD := 1.0 / 16.0
const VERTICAL_COMPENSATION := 1.466

var capture_name := ""
var camera: Camera3D
var mats: Dictionary = {}

func _ready() -> void:
    _read_args()
    _build_materials()
    _build_environment()
    _build_ground()
    _build_hero_tree()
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
    world.name = "HeroTreeEnvironment"
    var env := Environment.new()
    env.background_mode = Environment.BG_COLOR
    env.background_color = Color("bccdca")
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color("d5e3df")
    env.ambient_light_energy = 0.43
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
    sun.shadow_opacity = 0.54
    add_child(sun)

    var fill := DirectionalLight3D.new()
    fill.name = "CoolFill"
    fill.rotation_degrees = Vector3(-34.0, 148.0, 0.0)
    fill.light_color = Color("d4e8ff")
    fill.light_energy = 0.11
    add_child(fill)
func _build_materials() -> void:
    mats.grass = _pixel_material(_grass_texture(), 0.95, Vector3(8.0, 5.0, 1.0))
    mats.leaf_mid = _pixel_material(_leaf_texture(Color("365f48"), Color("4d7955"), Color("294b39")), 0.96)
    mats.leaf_front = _pixel_material(_leaf_texture(Color("416f50"), Color("57845e"), Color("315a42")), 0.96)
    mats.leaf_light = _pixel_material(_leaf_texture(Color("507e55"), Color("679660"), Color("3a6247")), 0.95)
    mats.leaf_dark = _pixel_material(_leaf_texture(Color("294d39"), Color("38654a"), Color("1f3f31")), 0.98)
    mats.leaf_deep = _solid_material(Color("1b352b"), 1.0)
    mats.trunk = _pixel_material(_bark_texture(), 0.93, Vector3(2.0, 3.0, 1.0))
    mats.trunk_dark = _solid_material(Color("5c4430"), 0.96)
    mats.soil = _pixel_material(_soil_texture(), 0.98, Vector3(2.0, 2.0, 1.0))

func _solid_material(color: Color, roughness: float) -> StandardMaterial3D:
    var mat := StandardMaterial3D.new()
    mat.albedo_color = color
    mat.roughness = roughness
    return mat

func _pixel_material(texture: Texture2D, roughness: float, scale := Vector3.ONE) -> StandardMaterial3D:
    var mat := StandardMaterial3D.new()
    mat.albedo_texture = texture
    mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
    mat.roughness = roughness
    mat.uv1_scale = scale
    return mat

func _texture_from_image(image: Image) -> Texture2D:
    return ImageTexture.create_from_image(image)
func _grass_texture() -> Texture2D:
    var image := Image.create(16, 16, false, Image.FORMAT_RGBA8)
    image.fill(Color("579a75"))
    var light := Color("67a47d")
    var dark := Color("478565")
    for point in [Vector2i(2,3), Vector2i(10,2), Vector2i(6,8), Vector2i(13,11)]:
        image.set_pixel(point.x, point.y, light)
        if point.x + 1 < 16:
            image.set_pixel(point.x + 1, point.y, light)
    for point in [Vector2i(4,12), Vector2i(12,6), Vector2i(1,9)]:
        image.set_pixel(point.x, point.y, dark)
    return _texture_from_image(image)

func _leaf_texture(base: Color, light: Color, dark: Color) -> Texture2D:
    var image := Image.create(16, 16, false, Image.FORMAT_RGBA8)
    image.fill(base)
    for point in [Vector2i(3,3), Vector2i(11,4), Vector2i(6,11)]:
        image.set_pixel(point.x, point.y, light)
        if point.x + 1 < 16:
            image.set_pixel(point.x + 1, point.y, light)
    for point in [Vector2i(13,10), Vector2i(8,7)]:
        image.set_pixel(point.x, point.y, dark)
    return _texture_from_image(image)

func _bark_texture() -> Texture2D:
    var image := Image.create(8, 8, false, Image.FORMAT_RGBA8)
    image.fill(Color("6d523a"))
    var dark := Color("58432f")
    var light := Color("806147")
    for x in [1,4,6]:
        for y in 8:
            image.set_pixel(x, y, dark if y % 3 != 0 else light)
    image.set_pixel(2, 2, light)
    image.set_pixel(2, 3, dark)
    return _texture_from_image(image)

func _soil_texture() -> Texture2D:
    var image := Image.create(8, 8, false, Image.FORMAT_RGBA8)
    image.fill(Color("8b7656"))
    var dark := Color("705d43")
    var light := Color("a08b67")
    for point in [Vector2i(1,2), Vector2i(5,1), Vector2i(6,5)]:
        image.set_pixel(point.x, point.y, dark)
    for point in [Vector2i(3,6), Vector2i(6,3)]:
        image.set_pixel(point.x, point.y, light)
    return _texture_from_image(image)

func _build_ground() -> void:
    var ground := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = Vector3(10.8, 0.18, 7.0)
    ground.name = "GrassGround"
    ground.mesh = mesh
    ground.position = Vector3(0.0, -0.10, 0.35)
    ground.material_override = mats.grass
    add_child(ground)
func _uy(world_equivalent_y: float) -> float:
    return world_equivalent_y / VERTICAL_COMPENSATION

func _build_hero_tree() -> void:
    var root := Node3D.new()
    root.name = "HeroTree"
    root.position = Vector3(-0.85, 0.0, -0.45)
    root.scale.y = VERTICAL_COMPENSATION
    root.set_meta("vertical_compensation", VERTICAL_COMPENSATION)
    add_child(root)

    var soil := MeshInstance3D.new()
    var soil_mesh := CylinderMesh.new()
    soil_mesh.top_radius = 0.66
    soil_mesh.bottom_radius = 0.74
    soil_mesh.height = _uy(0.06)
    soil_mesh.radial_segments = 10
    soil.name = "SoilBase"
    soil.mesh = soil_mesh
    soil.position = Vector3(0.0, _uy(0.02), 0.08)
    soil.scale = Vector3(1.10, 1.0, 0.70)
    soil.material_override = mats.soil
    root.add_child(soil)

    _build_trunk(root)
    _leaf_lobe(root, "CanopyUnderside", Vector3(0.0, _uy(2.14), -0.18), Vector3(1.18, _uy(0.42), 0.88), -1.0, mats.leaf_dark, mats.leaf_deep)
    _leaf_lobe(root, "CanopyLowerLeft", Vector3(-0.78, _uy(2.42), 0.10), Vector3(0.92, _uy(0.72), 0.82), -7.0, mats.leaf_mid, mats.leaf_dark)
    _leaf_lobe(root, "CanopyLowerRight", Vector3(0.78, _uy(2.44), 0.08), Vector3(0.94, _uy(0.72), 0.82), 6.0, mats.leaf_mid, mats.leaf_dark)
    _leaf_lobe(root, "CanopyCenter", Vector3(0.0, _uy(2.72), -0.04), Vector3(1.42, _uy(1.05), 1.03), 1.0, mats.leaf_mid, mats.leaf_dark)
    _leaf_lobe(root, "CanopyFrontLeft", Vector3(-0.52, _uy(2.52), 0.54), Vector3(0.82, _uy(0.62), 0.66), -3.0, mats.leaf_front, mats.leaf_dark)
    _leaf_lobe(root, "CanopyFrontRight", Vector3(0.52, _uy(2.54), 0.52), Vector3(0.82, _uy(0.62), 0.66), 3.0, mats.leaf_front, mats.leaf_dark)
    _leaf_lobe(root, "CanopyUpperLeft", Vector3(-0.55, _uy(3.10), -0.05), Vector3(0.88, _uy(0.82), 0.78), -4.0, mats.leaf_light, mats.leaf_mid)
    _leaf_lobe(root, "CanopyUpperRight", Vector3(0.55, _uy(3.12), -0.07), Vector3(0.88, _uy(0.82), 0.78), 5.0, mats.leaf_light, mats.leaf_mid)
    _leaf_lobe(root, "CanopyCrown", Vector3(0.0, _uy(3.48), -0.11), Vector3(0.78, _uy(0.84), 0.74), 0.0, mats.leaf_light, mats.leaf_mid)
    _leaf_lobe(root, "CanopyFrontAccent", Vector3(-0.06, _uy(2.82), 0.62), Vector3(0.68, _uy(0.50), 0.54), 2.0, mats.leaf_front, mats.leaf_dark)

func _build_trunk(root: Node3D) -> void:
    var trunk := MeshInstance3D.new()
    var trunk_mesh := CylinderMesh.new()
    trunk_mesh.top_radius = 0.20
    trunk_mesh.bottom_radius = 0.32
    trunk_mesh.height = _uy(1.68)
    trunk_mesh.radial_segments = 8
    trunk.name = "Trunk"
    trunk.mesh = trunk_mesh
    trunk.position = Vector3(0.0, _uy(0.90), 0.05)
    trunk.material_override = mats.trunk
    root.add_child(trunk)

    for i in 1:
        var band := MeshInstance3D.new()
        var band_mesh := CylinderMesh.new()
        band_mesh.top_radius = 0.26 - float(i) * 0.025
        band_mesh.bottom_radius = 0.27 - float(i) * 0.025
        band_mesh.height = _uy(0.08)
        band_mesh.radial_segments = 8
        band.name = "BarkBand%d" % i
        band.mesh = band_mesh
        band.position = Vector3(0.0, _uy(0.54 + float(i) * 0.52), 0.05)
        band.material_override = mats.trunk_dark
        root.add_child(band)
func _leaf_lobe(root: Node3D, node_name: String, pos: Vector3, lobe_scale: Vector3, tilt_z: float, top_mat: Material, underside_mat: Material) -> void:
    var segments := 12
    var mesh := ArrayMesh.new()
    var top := SurfaceTool.new()
    top.begin(Mesh.PRIMITIVE_TRIANGLES)
    top.set_material(top_mat)
    for i in segments:
        var a0 := TAU * float(i) / float(segments)
        var a1 := TAU * float(i + 1) / float(segments)
        var inner0 := _lobe_inner_point(a0)
        var inner1 := _lobe_inner_point(a1)
        var outer0 := _lobe_ring_point(a0)
        var outer1 := _lobe_ring_point(a1)
        _leaf_vertex(top, Vector3(0.0, 0.68, -0.04), Vector2(0.5, 0.5))
        _leaf_vertex(top, inner0, _lobe_uv_scaled(a0, 0.30))
        _leaf_vertex(top, inner1, _lobe_uv_scaled(a1, 0.30))
        _leaf_vertex(top, inner0, _lobe_uv_scaled(a0, 0.30))
        _leaf_vertex(top, outer0, _lobe_uv(a0))
        _leaf_vertex(top, outer1, _lobe_uv(a1))
        _leaf_vertex(top, inner0, _lobe_uv_scaled(a0, 0.30))
        _leaf_vertex(top, outer1, _lobe_uv(a1))
        _leaf_vertex(top, inner1, _lobe_uv_scaled(a1, 0.30))
    top.generate_normals()
    top.commit(mesh)

    var bottom := SurfaceTool.new()
    bottom.begin(Mesh.PRIMITIVE_TRIANGLES)
    bottom.set_material(underside_mat)
    for i in segments:
        var a0 := TAU * float(i) / float(segments)
        var a1 := TAU * float(i + 1) / float(segments)
        var p0 := _lobe_ring_point(a0)
        var p1 := _lobe_ring_point(a1)
        _leaf_vertex(bottom, Vector3(0.0, -0.20, 0.10), Vector2(0.5, 0.5))
        _leaf_vertex(bottom, p1, _lobe_uv(a1))
        _leaf_vertex(bottom, p0, _lobe_uv(a0))
    bottom.generate_normals()
    bottom.commit(mesh)
    var node := MeshInstance3D.new()
    node.name = node_name
    node.mesh = mesh
    node.position = pos
    node.scale = lobe_scale
    node.rotation_degrees.x = 16.0
    node.rotation_degrees.z = tilt_z
    root.add_child(node)

func _lobe_inner_point(angle: float) -> Vector3:
    var radius := 0.56 + 0.035 * sin(angle * 3.0 + 0.4)
    return Vector3(cos(angle) * radius, 0.44 + 0.040 * cos(angle * 2.0), sin(angle) * radius)

func _lobe_ring_point(angle: float) -> Vector3:
    var radius := 1.0 + 0.075 * sin(angle * 3.0 + 0.65) + 0.045 * cos(angle * 5.0 - 0.35)
    var x := cos(angle) * radius
    var z := sin(angle) * radius
    var y := 0.00 + 0.045 * cos(angle * 2.0 + 0.4)
    return Vector3(x, y, z)

func _lobe_uv(angle: float) -> Vector2:
    return Vector2(0.5 + cos(angle) * 0.5, 0.5 + sin(angle) * 0.5)

func _lobe_uv_scaled(angle: float, radius: float) -> Vector2:
    return Vector2(0.5 + cos(angle) * radius, 0.5 + sin(angle) * radius)

func _leaf_vertex(surface: SurfaceTool, position: Vector3, uv: Vector2) -> void:
    surface.set_uv(uv)
    surface.add_vertex(position)

func _build_brendan_reference() -> void:
    var root := Node3D.new()
    root.name = "BrendanScaleReference"
    root.position = Vector3(2.55, 0.0, 1.45)
    add_child(root)
    var shadow := MeshInstance3D.new()
    var shadow_mesh := CylinderMesh.new()
    shadow_mesh.top_radius = 0.31
    shadow_mesh.bottom_radius = 0.31
    shadow_mesh.height = 0.016
    shadow_mesh.radial_segments = 24
    shadow.name = "PlayerShadow"
    shadow.mesh = shadow_mesh
    shadow.position.y = 0.012
    var shadow_mat := StandardMaterial3D.new()
    shadow_mat.albedo_color = Color(0.06, 0.09, 0.08, 0.22)
    shadow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    shadow_mat.roughness = 1.0
    shadow.material_override = shadow_mat
    root.add_child(shadow)

    var sprite := Sprite3D.new()
    sprite.name = "OriginalBrendan"
    sprite.texture = _brendan_texture()
    sprite.hframes = 9
    sprite.frame = 0
    sprite.pixel_size = SPRITE_PIXEL_WORLD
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
            if abs(color.r - key.r) + abs(color.g - key.g) + abs(color.b - key.b) < 0.015:
                color.a = 0.0
                image.set_pixel(x, y, color)
    return ImageTexture.create_from_image(image)

func _build_camera() -> void:
    camera = Camera3D.new()
    camera.name = "HeroTreeCamera"
    camera.projection = Camera3D.PROJECTION_ORTHOGONAL
    camera.size = ORTHO_SIZE
    camera.near = 0.05
    camera.far = 80.0
    camera.current = true
    add_child(camera)
    var target := Vector3(0.2, 1.75, -0.05)
    var radius := 14.0
    var angle := deg_to_rad(CAMERA_PITCH)
    var horizontal := cos(angle) * radius
    camera.position = target + Vector3(0.0, sin(angle) * radius, horizontal)
    camera.look_at(target, Vector3.UP)
func _capture_and_quit() -> void:
    var image := get_viewport().get_texture().get_image()
    var path := ProjectSettings.globalize_path("res://captures/work/" + capture_name + ".png")
    var result: Error = image.save_png(path)
    if result == OK:
        print("HERO_TREE_CAPTURE=" + path)
        print("CAMERA_PITCH=%.1f" % CAMERA_PITCH)
        print("CAMERA_YAW=%.1f" % CAMERA_YAW)
        print("ORTHO_SIZE=%.1f" % ORTHO_SIZE)
        print("VERTICAL_COMPENSATION=%.3f" % VERTICAL_COMPENSATION)
    else:
        push_error("Hero tree screenshot failed")
    get_tree().quit()
