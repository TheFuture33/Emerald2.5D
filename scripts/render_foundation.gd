extends Node3D

const BRENDAN_SOURCE := "res://local_assets/source/graphics/object_events/pics/people/brendan/walking.png"
const TILE_WORLD := 1.0
const BRENDAN_PIXEL_WORLD := TILE_WORLD / 16.0

var camera: Camera3D
var camera_pitch := 47.0
var camera_yaw := 0.0
var ortho_size := 9.2
var capture_name := ""

func _ready() -> void:
    _read_args()
    _build_environment()
    _build_floor()
    _build_house_proxy()
    _build_tree_proxy()
    _build_sign_proxy()
    _build_brendan_reference()
    _build_camera()
    if not capture_name.is_empty():
        await get_tree().process_frame
        await get_tree().process_frame
        await RenderingServer.frame_post_draw
        _capture_and_quit()

func _read_args() -> void:
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with("--pitch="):
            camera_pitch = float(arg.trim_prefix("--pitch="))
        elif arg.begins_with("--yaw="):
            camera_yaw = float(arg.trim_prefix("--yaw="))
        elif arg.begins_with("--ortho="):
            ortho_size = float(arg.trim_prefix("--ortho="))
        elif arg.begins_with("--capture="):
            capture_name = arg.trim_prefix("--capture=")

func _build_environment() -> void:
    var world := WorldEnvironment.new()
    var env := Environment.new()
    env.background_mode = Environment.BG_COLOR
    env.background_color = Color("c9d4d2")
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color("d9e4e2")
    env.ambient_light_energy = 0.72
    env.tonemap_mode = Environment.TONE_MAPPER_AGX
    world.environment = env
    add_child(world)

    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-52.0, -28.0, 0.0)
    sun.light_color = Color("fff1d8")
    sun.light_energy = 0.82
    sun.shadow_enabled = true
    sun.shadow_blur = 3.2
    sun.shadow_opacity = 0.62
    add_child(sun)

func _mat(color: Color, roughness := 0.92) -> StandardMaterial3D:
    var mat := StandardMaterial3D.new()
    mat.albedo_color = color
    mat.roughness = roughness
    return mat

func _box(root: Node3D, node_name: String, pos: Vector3, size: Vector3, mat: StandardMaterial3D, rot := Vector3.ZERO) -> MeshInstance3D:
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

func _plane(root: Node3D, node_name: String, pos: Vector3, size: Vector2, mat: StandardMaterial3D) -> MeshInstance3D:
    var node := MeshInstance3D.new()
    var mesh := PlaneMesh.new()
    mesh.size = size
    node.name = node_name
    node.mesh = mesh
    node.position = pos
    node.material_override = mat
    root.add_child(node)
    return node

func _build_floor() -> void:
    var floor_root := Node3D.new()
    floor_root.name = "CalibrationGrid"
    add_child(floor_root)
    var base_mat := _mat(Color("71817a"))
    var tile_a := _mat(Color("8d9b95"))
    var tile_b := _mat(Color("87958f"))
    _plane(floor_root, "GridBase", Vector3(0.0, -0.025, -0.4), Vector2(14.4, 10.4), base_mat)
    for z in range(-5, 5):
        for x in range(-7, 7):
            var material := tile_a if ((x + z) & 1) == 0 else tile_b
            _plane(
                floor_root,
                "Tile_%d_%d" % [x, z],
                Vector3(float(x) + 0.5, 0.0, float(z) + 0.5),
                Vector2(0.965, 0.965),
                material
            )

func _build_house_proxy() -> void:
    var root := Node3D.new()
    root.name = "HouseScaleProxy"
    add_child(root)
    var wall := _mat(Color("d8cab8"))
    var roof := _mat(Color("ad8f77"))
    var trim := _mat(Color("706762"))
    var glass := _mat(Color("718b8d"), 0.38)
    var center := Vector3(-2.65, 0.0, -1.35)

    _box(root, "Body", center + Vector3(0, 1.30, 0), Vector3(5.0, 2.60, 3.0), wall)
    _box(root, "FrontBeam", center + Vector3(0, 2.36, 1.53), Vector3(5.12, 0.16, 0.16), trim)
    _box(root, "Door", center + Vector3(0.80, 1.00, 1.535), Vector3(0.78, 1.72, 0.12), trim)
    _box(root, "WindowFrame", center + Vector3(-1.05, 1.25, 1.54), Vector3(1.35, 0.92, 0.14), trim)
    _box(root, "WindowGlass", center + Vector3(-1.05, 1.25, 1.62), Vector3(1.05, 0.62, 0.05), glass)

    _gable_roof(root, center + Vector3(0, 2.60, 0), 5.45, 3.35, 0.90, roof)
    _box(root, "Ridge", center + Vector3(0, 3.50, 0), Vector3(5.55, 0.12, 0.12), trim)

func _sphere(root: Node3D, node_name: String, pos: Vector3, scale_value: Vector3, mat: StandardMaterial3D) -> MeshInstance3D:
    var node := MeshInstance3D.new()
    var mesh := SphereMesh.new()
    mesh.radius = 1.0
    mesh.height = 2.0
    mesh.radial_segments = 24
    mesh.rings = 12
    node.name = node_name
    node.mesh = mesh
    node.position = pos
    node.scale = scale_value
    node.material_override = mat
    root.add_child(node)
    return node

func _build_tree_proxy() -> void:
    var root := Node3D.new()
    root.name = "TreeScaleProxy"
    root.position = Vector3(3.05, 0.0, -0.65)
    add_child(root)
    var trunk_mat := _mat(Color("766b60"))
    var foliage := _mat(Color("78937d"))

    var trunk := MeshInstance3D.new()
    var trunk_mesh := CylinderMesh.new()
    trunk_mesh.top_radius = 0.24
    trunk_mesh.bottom_radius = 0.32
    trunk_mesh.height = 1.45
    trunk_mesh.radial_segments = 16
    trunk.mesh = trunk_mesh
    trunk.position.y = 0.725
    trunk.material_override = trunk_mat
    root.add_child(trunk)

    _sphere(root, "CanopyCenter", Vector3(0, 2.35, 0), Vector3(1.35, 0.95, 1.16), foliage)
    _sphere(root, "CanopyLeft", Vector3(-0.72, 2.18, 0.08), Vector3(0.86, 0.74, 0.84), foliage)
    _sphere(root, "CanopyRight", Vector3(0.72, 2.18, 0.08), Vector3(0.86, 0.74, 0.84), foliage)
    _sphere(root, "CanopyTop", Vector3(0, 2.92, -0.04), Vector3(0.86, 0.63, 0.80), foliage)

func _build_sign_proxy() -> void:
    var root := Node3D.new()
    root.name = "SignScaleProxy"
    add_child(root)
    var post := _mat(Color("746b62"))
    var board := _mat(Color("89989a"))
    var p := Vector3(1.15, 0.0, 1.35)
    _box(root, "LeftPost", p + Vector3(-0.26, 0.48, 0), Vector3(0.10, 0.96, 0.10), post)
    _box(root, "RightPost", p + Vector3(0.26, 0.48, 0), Vector3(0.10, 0.96, 0.10), post)
    _box(root, "Board", p + Vector3(0, 0.92, 0.02), Vector3(0.90, 0.62, 0.12), board)

func _build_brendan_reference() -> void:
    var root := Node3D.new()
    root.name = "BrendanScaleReference"
    root.position = Vector3(-0.10, 0.0, 1.45)
    add_child(root)

    var shadow := MeshInstance3D.new()
    var shadow_mesh := CylinderMesh.new()
    shadow_mesh.top_radius = 0.31
    shadow_mesh.bottom_radius = 0.31
    shadow_mesh.height = 0.016
    shadow_mesh.radial_segments = 24
    shadow.mesh = shadow_mesh
    shadow.position.y = 0.012
    var shadow_mat := _mat(Color(0.08, 0.10, 0.10, 0.24))
    shadow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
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
    camera.name = "FoundationCamera"
    camera.projection = Camera3D.PROJECTION_ORTHOGONAL
    camera.size = ortho_size
    camera.near = 0.05
    camera.far = 80.0
    camera.current = true
    add_child(camera)

    var target := Vector3(0.0, 1.25, -0.35)
    var radius := 14.0
    var angle := deg_to_rad(camera_pitch)
    var yaw := deg_to_rad(camera_yaw)
    var horizontal := cos(angle) * radius
    camera.position = target + Vector3(sin(yaw) * horizontal, sin(angle) * radius, cos(yaw) * horizontal)
    camera.look_at(target, Vector3.UP)

func _capture_and_quit() -> void:
    var image := get_viewport().get_texture().get_image()
    var file_name := "foundation_p%02d_y%02d.png" % [int(camera_pitch), int(camera_yaw)]
    var path := ProjectSettings.globalize_path("res://captures/work/" + file_name)
    var result: Error = image.save_png(path)
    if result == OK:
        print("FOUNDATION_CAPTURE=" + path)
        print("CAMERA_PITCH=%.1f" % camera_pitch)
        print("CAMERA_YAW=%.1f" % camera_yaw)
        print("ORTHO_SIZE=%.2f" % ortho_size)
    else:
        push_error("Foundation screenshot failed")
    get_tree().quit()

func _roof_tri(surface: SurfaceTool, normal: Vector3, a: Vector3, b: Vector3, c: Vector3) -> void:
    surface.set_normal(normal)
    surface.add_vertex(a)
    surface.set_normal(normal)
    surface.add_vertex(b)
    surface.set_normal(normal)
    surface.add_vertex(c)

func _gable_roof(root: Node3D, pos: Vector3, width: float, depth: float, height: float, mat: StandardMaterial3D) -> void:
    var half_w := width * 0.5
    var half_d := depth * 0.5
    var front_l := Vector3(-half_w, 0, half_d)
    var front_r := Vector3(half_w, 0, half_d)
    var back_l := Vector3(-half_w, 0, -half_d)
    var back_r := Vector3(half_w, 0, -half_d)
    var ridge_l := Vector3(-half_w, height, 0)
    var ridge_r := Vector3(half_w, height, 0)
    var front_n := Vector3(0, half_d, height).normalized()
    var back_n := Vector3(0, half_d, -height).normalized()
    var surface := SurfaceTool.new()
    surface.begin(Mesh.PRIMITIVE_TRIANGLES)
    _roof_tri(surface, front_n, front_l, front_r, ridge_r)
    _roof_tri(surface, front_n, front_l, ridge_r, ridge_l)
    _roof_tri(surface, back_n, back_r, back_l, ridge_l)
    _roof_tri(surface, back_n, back_r, ridge_l, ridge_r)
    _roof_tri(surface, Vector3.LEFT, front_l, ridge_l, back_l)
    _roof_tri(surface, Vector3.RIGHT, front_r, back_r, ridge_r)
    var mesh := surface.commit()
    var node := MeshInstance3D.new()
    node.name = "GableRoof"
    node.mesh = mesh
    node.position = pos
    mat.cull_mode = BaseMaterial3D.CULL_DISABLED
    node.material_override = mat
    root.add_child(node)
