extends Node3D

const BRENDAN_SOURCE := "res://local_assets/source/graphics/object_events/pics/people/brendan/walking.png"
const TILE_WORLD := 1.0
const BRENDAN_PIXEL_WORLD := TILE_WORLD / 16.0
const CAMERA_PITCH := 47.0
const CAMERA_YAW := 0.0
const ORTHO_SIZE := 9.2
const VERTICAL_SCREEN_COMP := 1.466

var camera: Camera3D
var capture_name := ""
var mats: Dictionary = {}

func _ready() -> void:
    _read_args()
    _build_materials()
    _build_environment()
    _build_ground()
    _build_house()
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
    mats.dirt = _pixel_mat(_make_dirt_texture(), 0.96, 4.0, 5.0)
    mats.plaster = _pixel_mat(_make_plaster_texture(), 0.92, 5.0, 3.0)
    mats.wood = _pixel_mat(_make_wood_texture(), 0.86, 6.0, 3.0)
    mats.roof = _pixel_mat(_make_roof_texture(), 0.90, 5.0, 3.0)
    mats.roof.cull_mode = BaseMaterial3D.CULL_DISABLED
    mats.stone = _pixel_mat(_make_stone_texture(), 0.91, 5.0, 2.0)

    mats.wood_dark = _solid_mat(Color("4b3a2c"), 0.91)
    mats.wood_light = _solid_mat(Color("a87a4b"), 0.88)
    mats.roof_dark = _solid_mat(Color("753b33"), 0.92)
    mats.roof_gold = _solid_mat(Color("bc874b"), 0.90)
    mats.glass = _solid_mat(Color("4f9298"), 0.30)
    mats.glass_dark = _solid_mat(Color("315d65"), 0.38)
    mats.glass_light = _solid_mat(Color("79b8b4"), 0.30)
    mats.interior = _solid_mat(Color("29343a"), 1.0)
func _pixel_mat(texture: Texture2D, roughness: float, repeat_x: float, repeat_y: float) -> StandardMaterial3D:
    var mat := StandardMaterial3D.new()
    mat.albedo_texture = texture
    mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
    mat.roughness = roughness
    mat.uv1_scale = Vector3(repeat_x, repeat_y, 1.0)
    return mat

func _solid_mat(color: Color, roughness: float) -> StandardMaterial3D:
    var mat := StandardMaterial3D.new()
    mat.albedo_color = color
    mat.roughness = roughness
    return mat

func _new_image(base: Color) -> Image:
    var image := Image.create(16, 16, false, Image.FORMAT_RGBA8)
    image.fill(base)
    return image

func _texture(image: Image) -> Texture2D:
    return ImageTexture.create_from_image(image)

func _make_grass_texture() -> Texture2D:
    var image := _new_image(Color("559a74"))
    var dark := Color("4a8063")
    var light := Color("65a57a")
    for point in [Vector2i(2,3),Vector2i(10,2),Vector2i(6,8),Vector2i(13,11)]:
        image.set_pixel(point.x, point.y, light)
        if point.x + 1 < 16:
            image.set_pixel(point.x + 1, point.y, light)
    for point in [Vector2i(4,12),Vector2i(12,6),Vector2i(1,9)]:
        image.set_pixel(point.x, point.y, dark)
    return _texture(image)

func _make_dirt_texture() -> Texture2D:
    var image := _new_image(Color("ad8d5a"))
    var dark := Color("866944")
    var light := Color("c3a96e")
    for point in [Vector2i(2,3),Vector2i(11,2),Vector2i(6,7),Vector2i(13,10),Vector2i(3,13)]:
        image.set_pixel(point.x, point.y, dark)
    for point in [Vector2i(5,4),Vector2i(9,9),Vector2i(14,14)]:
        image.set_pixel(point.x, point.y, light)
    return _texture(image)

func _make_plaster_texture() -> Texture2D:
    var image := _new_image(Color("d0cab7"))
    var dark := Color("b9b29f")
    var light := Color("e0dac7")
    for y in 16:
        for x in 16:
            var n := x * 13 + y * 29
            if n % 71 == 0:
                image.set_pixel(x, y, dark)
            elif n % 89 == 0:
                image.set_pixel(x, y, light)
    return _texture(image)

func _make_wood_texture() -> Texture2D:
    var image := _new_image(Color("7b5535"))
    var dark := Color("563a28")
    var light := Color("a06c43")
    for x in range(1, 16, 4):
        for y in 16:
            image.set_pixel(x, y, dark if y % 5 != 0 else light)
    for point in [Vector2i(3,3),Vector2i(10,6),Vector2i(6,12)]:
        image.set_pixel(point.x, point.y, light)
    return _texture(image)

func _make_roof_texture() -> Texture2D:
    var image := _new_image(Color("aa5745"))
    var dark := Color("793b32")
    var light := Color("c76b50")
    for row in [0,4,8,12]:
        for x in 16:
            image.set_pixel(x,row+3,dark)
        var offset: int = 0 if ((row / 4) % 2) == 0 else 2
        for joint in range(offset+4,16,4):
            image.set_pixel(joint,row+2,dark)
            image.set_pixel(joint,row+3,dark)
        for start in range(offset+1,16,4):
            image.set_pixel(start,row,light)
            if start + 1 < 16:
                image.set_pixel(start+1,row,light)
    return _texture(image)

func _make_stone_texture() -> Texture2D:
    var image := _new_image(Color("858f89"))
    var dark := Color("707a75")
    var light := Color("a1aaa3")
    for point in [Vector2i(2,3),Vector2i(10,2),Vector2i(6,10),Vector2i(13,12)]:
        image.set_pixel(point.x, point.y, dark)
    for point in [Vector2i(4,6),Vector2i(12,8),Vector2i(1,13)]:
        image.set_pixel(point.x, point.y, light)
    return _texture(image)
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

func _sphere(root: Node3D, node_name: String, pos: Vector3, radius: float, mat: Material) -> MeshInstance3D:
    var node := MeshInstance3D.new()
    var mesh := SphereMesh.new()
    mesh.radius = radius
    mesh.height = radius * 2.0
    mesh.radial_segments = 16
    mesh.rings = 8
    node.name = node_name
    node.mesh = mesh
    node.position = pos
    node.material_override = mat
    root.add_child(node)
    return node

func _build_ground() -> void:
    var root := Node3D.new()
    root.name = "HeroHouseGround"
    add_child(root)
    _box(root, "GrassGround", Vector3(0,-0.11,0.25), Vector3(11.6,0.20,7.4), mats.grass)
    _box(root, "DoorPath", Vector3(0.40,0.015,1.62), Vector3(1.55,0.07,2.10), mats.dirt)

    var tuft_mat := _solid_mat(Color("376f52"), 1.0)
    for pos in [Vector3(-4.2,0.02,2.0),Vector3(-3.75,0.02,2.45),Vector3(3.8,0.02,1.8),Vector3(4.15,0.02,2.35)]:
        _grass_tuft(root, pos, tuft_mat)

func _grass_tuft(root: Node3D, pos: Vector3, mat: Material) -> void:
    _box(root,"BladeA",pos+Vector3(-0.06,0.08,0),Vector3(0.05,0.18,0.035),mat,Vector3(0,0,-12))
    _box(root,"BladeB",pos+Vector3(0.04,0.07,0.02),Vector3(0.05,0.16,0.035),mat,Vector3(0,0,14))
    _box(root,"BladeC",pos+Vector3(0.0,0.06,-0.05),Vector3(0.04,0.14,0.035),mat,Vector3(0,0,3))
func _build_house() -> void:
    var root := Node3D.new()
    root.name = "HeroLittlerootHouse"
    root.position = Vector3(-0.72,0.0,-1.35)
    add_child(root)

    _box(root,"Foundation",Vector3(0,0.14,0),Vector3(5.12,0.28,2.86),mats.stone)
    _box(root,"WallMass",Vector3(0,1.93,0),Vector3(4.92,3.30,2.64),mats.plaster)

    var front_z := 1.38
    _box(root,"BottomBeam",Vector3(0,0.43,front_z),Vector3(5.10,0.20,0.20),mats.wood_dark)
    _box(root,"TopBeam",Vector3(0,3.46,front_z),Vector3(5.12,0.22,0.22),mats.wood_dark)
    _box(root,"CornerPostL",Vector3(-2.32,1.93,front_z),Vector3(0.22,3.05,0.22),mats.wood_dark)
    _box(root,"CornerPostR",Vector3(2.32,1.93,front_z),Vector3(0.22,3.05,0.22),mats.wood_dark)
    _box(root,"CenterPost",Vector3(0.26,1.91,front_z),Vector3(0.18,2.96,0.20),mats.wood_light)
    _box(root,"CornerInlayL",Vector3(-2.32,1.93,front_z+0.13),Vector3(0.075,2.78,0.045),mats.wood_light)
    _box(root,"CornerInlayR",Vector3(2.32,1.93,front_z+0.13),Vector3(0.075,2.78,0.045),mats.wood_light)
    _box(root,"TopBeamInlay",Vector3(0,3.46,front_z+0.13),Vector3(4.74,0.065,0.045),mats.wood_light)

    _build_window(root, Vector3(-1.08,2.10,front_z+0.03))
    _build_door(root, Vector3(1.12,1.82,front_z+0.03))
    _build_roof(root)

    _box(root,"FrontStoneStep",Vector3(1.12,0.16,1.76),Vector3(1.28,0.22,0.72),mats.stone)
    _box(root,"Threshold",Vector3(1.12,0.34,1.54),Vector3(0.98,0.12,0.34),mats.wood_dark)

func _build_window(root: Node3D, center: Vector3) -> void:
    _box(root,"WindowRecess",center,Vector3(1.60,1.30,0.14),mats.interior)
    _box(root,"WindowGlass",center+Vector3(0,0,0.10),Vector3(1.22,0.92,0.05),mats.glass)
    _box(root,"WindowTop",center+Vector3(0,0.58,0.15),Vector3(1.62,0.15,0.16),mats.wood_dark)
    _box(root,"WindowBottom",center+Vector3(0,-0.58,0.15),Vector3(1.70,0.15,0.18),mats.wood_dark)
    _box(root,"WindowLeft",center+Vector3(-0.72,0,0.15),Vector3(0.15,1.14,0.16),mats.wood_dark)
    _box(root,"WindowRight",center+Vector3(0.72,0,0.15),Vector3(0.15,1.14,0.16),mats.wood_dark)
    _box(root,"WindowMullion",center+Vector3(0,0,0.17),Vector3(0.10,0.96,0.10),mats.wood_dark)
    _box(root,"WindowHighlightL",center+Vector3(-0.30,0.22,0.19),Vector3(0.28,0.07,0.035),mats.glass_light)
    _box(root,"WindowHighlightR",center+Vector3(0.30,0.12,0.19),Vector3(0.22,0.06,0.035),mats.glass_light)

func _build_door(root: Node3D, center: Vector3) -> void:
    _box(root,"DoorRecess",center,Vector3(1.08,2.90,0.15),mats.interior)
    _box(root,"DoorSlab",center+Vector3(0,0,0.11),Vector3(0.84,2.66,0.10),mats.wood)
    _box(root,"DoorFrameL",center+Vector3(-0.53,0,0.16),Vector3(0.16,2.98,0.18),mats.wood_dark)
    _box(root,"DoorFrameR",center+Vector3(0.53,0,0.16),Vector3(0.16,2.98,0.18),mats.wood_dark)
    _box(root,"DoorHeader",center+Vector3(0,1.39,0.16),Vector3(1.18,0.18,0.18),mats.wood_dark)
    for x in [-0.25,0.0,0.25]:
        _box(root,"DoorPanel",center+Vector3(x,-0.16,0.19),Vector3(0.07,2.04,0.035),mats.wood_dark)
    _sphere(root,"DoorKnob",center+Vector3(0.26,-0.12,0.24),0.055,mats.roof_gold)

func _build_roof(root: Node3D) -> void:
    var front_z := 1.68
    var back_z := -1.48
    var ridge_z := -0.65
    var eave_y := 3.55
    var roof_height := 0.98
    _asym_roof(root, Vector3(0,eave_y,0), 5.82, front_z, back_z, ridge_z, roof_height)

    var slope_angle := rad_to_deg(atan2(roof_height, front_z-ridge_z))
    _box(root,"FrontFascia",Vector3(0,eave_y,front_z+0.03),Vector3(5.96,0.19,0.22),mats.wood_dark)
    _box(root,"FrontFasciaGold",Vector3(0,eave_y+0.07,front_z+0.12),Vector3(5.80,0.055,0.10),mats.roof_gold)
    _box(root,"RidgeCap",Vector3(0,eave_y+roof_height,ridge_z),Vector3(5.92,0.18,0.28),mats.roof_dark)
    _box(root,"RidgeHighlight",Vector3(0,eave_y+roof_height+0.08,ridge_z+0.03),Vector3(5.74,0.065,0.24),mats.roof_gold)

    for t in [0.28,0.53,0.78]:
        var z: float = lerpf(ridge_z,front_z,float(t))
        var y: float = eave_y + lerpf(roof_height,0.0,float(t))
        _box(root,"RoofCourse",Vector3(0,y+0.015,z),Vector3(5.62,0.040,0.065),mats.roof_dark,Vector3(-slope_angle,0,0))

    _box(root,"EaveShadow",Vector3(0,eave_y-0.10,front_z-0.08),Vector3(5.50,0.12,0.28),mats.wood_dark)

func _asym_roof(root: Node3D, pos: Vector3, width: float, front_z: float, back_z: float, ridge_z: float, height: float) -> MeshInstance3D:
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    var a := Vector3(-width*0.5,0,front_z)
    var b := Vector3(width*0.5,0,front_z)
    var c := Vector3(width*0.5,height,ridge_z)
    var d := Vector3(-width*0.5,height,ridge_z)
    var e := Vector3(-width*0.5,0,back_z)
    var f := Vector3(width*0.5,0,back_z)
    _roof_tri(st,a,b,c,Vector2(0,1),Vector2(1,1),Vector2(1,0))
    _roof_tri(st,a,c,d,Vector2(0,1),Vector2(1,0),Vector2(0,0))
    _roof_tri(st,e,c,f,Vector2(0,1),Vector2(1,0),Vector2(1,1))
    _roof_tri(st,e,d,c,Vector2(0,1),Vector2(0,0),Vector2(1,0))
    st.generate_normals()
    var node := MeshInstance3D.new()
    node.name = "AuthoredRoofShell"
    node.mesh = st.commit()
    node.position = pos
    node.material_override = mats.roof
    root.add_child(node)
    return node

func _roof_tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, ua: Vector2, ub: Vector2, uc: Vector2) -> void:
    st.set_uv(ua)
    st.add_vertex(a)
    st.set_uv(ub)
    st.add_vertex(b)
    st.set_uv(uc)
    st.add_vertex(c)

func _build_brendan_reference() -> void:
    var root := Node3D.new()
    root.name = "BrendanScaleReference"
    root.position = Vector3(2.25,0.0,1.78)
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
    var key := image.get_pixel(0,0)
    for y in image.get_height():
        for x in image.get_width():
            var color := image.get_pixel(x,y)
            if abs(color.r-key.r)+abs(color.g-key.g)+abs(color.b-key.b) < 0.015:
                color.a = 0.0
                image.set_pixel(x,y,color)
    return ImageTexture.create_from_image(image)

func _build_camera() -> void:
    camera = Camera3D.new()
    camera.name = "HeroHouseCamera"
    camera.projection = Camera3D.PROJECTION_ORTHOGONAL
    camera.size = ORTHO_SIZE
    camera.near = 0.05
    camera.far = 80.0
    camera.current = true
    add_child(camera)
    var target := Vector3(-0.18,2.05,-0.30)
    var radius := 14.0
    var angle := deg_to_rad(CAMERA_PITCH)
    var horizontal := cos(angle) * radius
    camera.position = target + Vector3(0.0,sin(angle)*radius,horizontal)
    camera.look_at(target,Vector3.UP)

func _capture_and_quit() -> void:
    var image := get_viewport().get_texture().get_image()
    var file_name := capture_name + ".png"
    var path := ProjectSettings.globalize_path("res://captures/work/" + file_name)
    var result: Error = image.save_png(path)
    if result == OK:
        print("HERO_HOUSE_CAPTURE=" + path)
        print("CAMERA_PITCH=%.1f" % CAMERA_PITCH)
        print("CAMERA_YAW=%.1f" % CAMERA_YAW)
        print("ORTHO_SIZE=%.1f" % ORTHO_SIZE)
    else:
        push_error("Hero house screenshot failed")
    get_tree().quit()
