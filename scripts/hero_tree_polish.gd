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
    mats.leaf_deep = _soft_material(Color("244635"), 0.97)
    mats.leaf_shadow = _soft_material(Color("315b42"), 0.96)
    mats.leaf_mid = _soft_material(Color("42734d"), 0.94)
    mats.leaf_warm = _soft_material(Color("568655"), 0.93)
    mats.leaf_sun = _soft_material(Color("648d5b"), 0.92)
    mats.leaf_glow = _soft_material(Color("739963"), 0.91)
    mats.bark_deep = _soft_material(Color("4b3527"), 0.99)
    mats.bark = _pixel_material(_bark_texture(), 0.96, Vector3(1.2, 2.0, 1.0))
    mats.bark_warm = _soft_material(Color("805b40"), 0.97)
    mats.bark_light = _soft_material(Color("956d49"), 0.96)
    var leaf_card := StandardMaterial3D.new()
    leaf_card.albedo_color = Color.WHITE
    leaf_card.roughness = 0.93
    leaf_card.cull_mode = BaseMaterial3D.CULL_DISABLED
    leaf_card.vertex_color_use_as_albedo = true
    mats.leaf_card = leaf_card

func _soft_material(color: Color, roughness: float) -> StandardMaterial3D:
    var mat := StandardMaterial3D.new()
    mat.albedo_color = color
    mat.roughness = roughness
    mat.metallic = 0.0
    return mat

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
    root.name = "HeroTreePolished"
    root.position = Vector3(-0.85, 0.0, -0.40)
    root.scale.y = VERTICAL_COMPENSATION
    root.set_meta("vertical_compensation", VERTICAL_COMPENSATION)
    root.set_meta("style", "organic_stylized_hoenn")
    add_child(root)
    _build_trunk_system(root)
    _build_canopy(root)

func _wp(x: float, y: float, z: float) -> Vector3:
    return Vector3(x, _uy(y), z)

func _ws(x: float, y: float, z: float) -> Vector3:
    return Vector3(x, _uy(y), z)

func _build_trunk_system(root: Node3D) -> void:
    _branch_segment(root, "TrunkBase", _wp(0.0,0.05,0.0), _wp(0.03,1.05,0.02), 0.39, 0.30, mats.bark)
    _branch_segment(root, "TrunkMid", _wp(0.03,0.95,0.02), _wp(-0.03,1.78,-0.01), 0.31, 0.23, mats.bark)
    _branch_segment(root, "TrunkCrown", _wp(-0.03,1.68,-0.01), _wp(0.02,2.30,-0.08), 0.24, 0.15, mats.bark_warm)
    _branch_segment(root, "RootFront", _wp(0.02,0.14,0.04), _wp(0.08,0.04,0.38), 0.15, 0.075, mats.bark)
    _branch_segment(root, "RootLeft", _wp(-0.05,0.13,0.00), _wp(-0.40,0.035,0.20), 0.14, 0.07, mats.bark)
    _branch_segment(root, "RootRight", _wp(0.06,0.13,0.00), _wp(0.39,0.035,0.18), 0.14, 0.07, mats.bark)
    _branch_segment(root, "RootBackLeft", _wp(-0.04,0.12,-0.02), _wp(-0.32,0.035,-0.22), 0.13, 0.06, mats.bark)
    _branch_segment(root, "RootBackRight", _wp(0.04,0.12,-0.02), _wp(0.30,0.035,-0.20), 0.13, 0.06, mats.bark)
    _branch_segment(root, "BranchLeft", _wp(-0.01,1.55,0.00), _wp(-1.12,2.35,0.04), 0.20, 0.085, mats.bark)
    _branch_segment(root, "BranchRight", _wp(0.01,1.62,-0.02), _wp(1.10,2.42,-0.08), 0.19, 0.08, mats.bark)
    _branch_segment(root, "BranchFront", _wp(0.00,1.48,0.08), _wp(0.12,2.25,0.82), 0.17, 0.07, mats.bark_warm)
    _branch_segment(root, "BranchBack", _wp(0.00,1.70,-0.05), _wp(-0.20,2.55,-0.72), 0.16, 0.06, mats.bark_deep)
    _branch_segment(root, "BranchLeftTip", _wp(-0.78,2.10,0.03), _wp(-1.55,2.72,0.20), 0.10, 0.035, mats.bark_warm)
    _branch_segment(root, "BranchRightTip", _wp(0.78,2.15,-0.03), _wp(1.52,2.78,0.16), 0.095, 0.032, mats.bark_warm)
    _branch_segment(root, "BranchFrontTip", _wp(0.10,2.03,0.60), _wp(-0.45,2.76,1.00), 0.085, 0.03, mats.bark_warm)

func _branch_segment(root: Node3D, node_name: String, a: Vector3, b: Vector3, radius_a: float, radius_b: float, mat: Material) -> void:
    var direction := b - a
    var length := direction.length()
    var mesh := CylinderMesh.new()
    mesh.height = length
    mesh.bottom_radius = radius_a
    mesh.top_radius = radius_b
    mesh.radial_segments = 10
    var node := MeshInstance3D.new()
    node.name = node_name
    node.mesh = mesh
    node.position = (a + b) * 0.5
    node.quaternion = Quaternion(Vector3.UP, direction.normalized())
    node.material_override = mat
    root.add_child(node)

func _build_canopy(root: Node3D) -> void:
    var core := [
        [-0.86,3.14,-0.24,0.78,0.72,0.68,"shadow"],[0.00,3.20,-0.36,0.90,0.80,0.74,"deep"],[0.88,3.18,-0.22,0.76,0.70,0.66,"shadow"],
        [-0.58,3.66,-0.16,0.72,0.68,0.62,"shadow"],[0.18,3.72,-0.22,0.80,0.72,0.66,"mid"],[0.78,3.60,-0.12,0.64,0.64,0.58,"mid"],
        [-0.20,4.08,-0.16,0.62,0.60,0.56,"mid"],[0.46,4.02,-0.16,0.56,0.56,0.52,"mid"]
    ]
    for i in core.size():
        var d = core[i]
        _foliage_cluster(root, "Core%d" % i, _wp(float(d[0]),float(d[1]),float(d[2])), _ws(float(d[3]),float(d[4]),float(d[5])), _leaf_mat(str(d[6])), float(i+1))
    _build_leaf_cloud(root)

func _build_leaf_cloud(root: Node3D) -> void:
    var leaf_mesh := _leaf_mesh_with_material(mats.leaf_card)
    var multimesh := MultiMesh.new()
    multimesh.transform_format = MultiMesh.TRANSFORM_3D
    multimesh.use_colors = true
    multimesh.mesh = leaf_mesh
    multimesh.instance_count = 520
    var rng := RandomNumberGenerator.new()
    rng.seed = 250814
    var anchors := [
        [Vector3(-0.95,3.30,0.05),Vector3(1.15,0.78,0.74)],
        [Vector3(0.00,3.32,0.08),Vector3(1.35,0.86,0.82)],
        [Vector3(1.02,3.35,0.02),Vector3(1.05,0.76,0.72)],
        [Vector3(-0.58,3.92,-0.04),Vector3(0.92,0.72,0.66)],
        [Vector3(0.28,4.02,-0.04),Vector3(1.00,0.76,0.70)],
        [Vector3(0.85,3.84,-0.02),Vector3(0.76,0.64,0.58)]
    ]
    for i in multimesh.instance_count:
        var anchor = anchors[i % anchors.size()]
        var center: Vector3 = anchor[0]
        var ext: Vector3 = anchor[1]
        var lon := rng.randf_range(0.0, TAU)
        var u := rng.randf_range(-1.0, 1.0)
        var radial := sqrt(max(0.0, 1.0-u*u))
        var shell := rng.randf_range(0.70, 1.04)
        var p := Vector3(cos(lon)*radial*ext.x, u*ext.y, sin(lon)*radial*ext.z) * shell + center
        p.x += 0.05*sin(float(i)*1.91)
        p.y += 0.05*cos(float(i)*1.37)
        var pos := _wp(p.x,p.y,p.z)
        var leaf_size := rng.randf_range(0.52,0.86)
        var euler := Vector3(deg_to_rad(rng.randf_range(-24.0,12.0)),deg_to_rad(rng.randf_range(-48.0,48.0)),deg_to_rad(rng.randf_range(-180.0,180.0)))
        var basis := Basis.from_euler(euler).scaled(Vector3(leaf_size,leaf_size / VERTICAL_COMPENSATION,leaf_size))
        multimesh.set_instance_transform(i,Transform3D(basis,pos))
        var world_y := p.y
        var color := Color("47764d")
        if world_y > 4.00:
            color = Color("6d8f5d")
        elif world_y > 3.65:
            color = Color("5a8053")
        elif p.z > 0.38:
            color = Color("50764c")
        elif p.z < -0.25:
            color = Color("31563f")
        color = color.lightened(rng.randf_range(-0.025,0.055))
        multimesh.set_instance_color(i,color)
    var cloud := MultiMeshInstance3D.new()
    cloud.name = "LeafCloud"
    cloud.multimesh = multimesh
    root.add_child(cloud)

func _leaf_mesh_with_material(mat: Material) -> ArrayMesh:
    var mesh := ArrayMesh.new()
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    st.set_material(mat)
    var c := Vector3(0.0,0.0,0.025)
    var pts := [Vector3(0.0,0.18,0.0),Vector3(-0.10,0.08,0.01),Vector3(-0.09,-0.08,0.0),Vector3(0.0,-0.17,-0.005),Vector3(0.09,-0.08,0.0),Vector3(0.10,0.08,0.01)]
    for i in 6:
        st.set_color(Color.WHITE)
        st.add_vertex(c)
        st.set_color(Color.WHITE)
        st.add_vertex(pts[i])
        st.set_color(Color.WHITE)
        st.add_vertex(pts[(i+1)%6])
    st.generate_normals()
    st.commit(mesh)
    return mesh

func _build_leaf_accents(root: Node3D) -> void:
    var tufts := [
        [-1.72,3.26,0.46,-18.0,"mid"],[-1.48,3.72,0.26,-10.0,"warm"],[-1.12,4.00,0.20,-5.0,"sun"],
        [-0.66,4.30,0.28,4.0,"sun"],[-0.08,4.48,0.30,-2.0,"glow"],[0.54,4.28,0.24,7.0,"sun"],
        [1.08,3.96,0.22,10.0,"sun"],[1.52,3.62,0.32,16.0,"warm"],[1.74,3.18,0.42,20.0,"mid"],
        [-1.36,2.92,0.70,-16.0,"warm"],[-0.76,2.78,0.92,-8.0,"warm"],[-0.10,2.82,1.00,2.0,"warm"],
        [0.58,2.86,0.94,9.0,"mid"],[1.18,2.98,0.74,15.0,"mid"],[-0.54,3.46,1.00,-5.0,"warm"],[0.42,3.52,0.96,6.0,"warm"]
    ]
    for i in tufts.size():
        var d = tufts[i]
        _leaf_tuft(root, "LeafTuft%d" % i, _wp(float(d[0]),float(d[1]),float(d[2])), float(d[3]), _leaf_mat(str(d[4])), i)

func _leaf_tuft(root: Node3D, node_name: String, pos: Vector3, roll: float, mat: Material, seed: int) -> void:
    var tuft := Node3D.new()
    tuft.name = node_name
    tuft.position = pos
    root.add_child(tuft)
    var offsets := [Vector3(-0.13,0.0,0.0),Vector3(0.0,0.08,0.035),Vector3(0.13,-0.01,0.0)]
    for i in 3:
        var leaf := MeshInstance3D.new()
        leaf.name = "Leaf%d" % i
        leaf.mesh = _leaf_mesh()
        leaf.position = offsets[i]
        leaf.scale = Vector3(0.90 + 0.08*((seed+i)%3), 0.90, 0.90)
        leaf.rotation_degrees = Vector3(-12.0 + float((seed+i)%5)*3.0, -24.0 + float((seed*7+i*19)%48), roll + float(i-1)*24.0)
        leaf.material_override = mat
        tuft.add_child(leaf)

func _leaf_mesh() -> ArrayMesh:
    var mesh := ArrayMesh.new()
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    var c := Vector3(0.0,0.0,0.035)
    var pts := [Vector3(0.0,0.24,0.0),Vector3(-0.13,0.09,0.01),Vector3(-0.11,-0.11,0.0),Vector3(0.0,-0.23,-0.01),Vector3(0.11,-0.11,0.0),Vector3(0.13,0.09,0.01)]
    for i in 6:
        st.add_vertex(c)
        st.add_vertex(pts[i])
        st.add_vertex(pts[(i+1)%6])
    st.generate_normals()
    st.commit(mesh)
    return mesh

func _leaf_mat(key: String) -> Material:
    match key:
        "deep": return mats.leaf_deep
        "shadow": return mats.leaf_shadow
        "warm": return mats.leaf_warm
        "sun": return mats.leaf_sun
        "glow": return mats.leaf_glow
        _: return mats.leaf_mid

func _foliage_cluster(root: Node3D, node_name: String, pos: Vector3, cluster_scale: Vector3, mat: Material, seed: float) -> void:
    var mesh := SphereMesh.new()
    mesh.radius = 1.0
    mesh.height = 2.0
    mesh.radial_segments = 24
    mesh.rings = 12
    var node := MeshInstance3D.new()
    node.name = "Foliage_" + node_name
    node.mesh = mesh
    node.position = pos
    node.scale = cluster_scale
    node.rotation_degrees = Vector3(fmod(seed*7.0,9.0)-4.5, fmod(seed*29.0,34.0)-17.0, fmod(seed*13.0,8.0)-4.0)
    node.material_override = mat
    root.add_child(node)

func _cluster_point(lat: float, lon: float, seed: float) -> Vector3:
    var c := cos(lat)
    var radial := 1.0 + 0.055*sin(lon*3.0 + seed*0.73)*c + 0.035*cos(lon*5.0-seed*0.41)*c
    radial += 0.028*sin(lat*4.0 + seed)
    var x := c*cos(lon)*radial
    var z := c*sin(lon)*radial
    var y := sin(lat)
    if y < 0.0:
        y *= 0.84
    else:
        y *= 1.04
    return Vector3(x,y,z)

func _cluster_vertex(st: SurfaceTool, p: Vector3, uv: Vector2) -> void:
    st.set_uv(uv)
    st.add_vertex(p)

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
