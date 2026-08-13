extends "res://scripts/littleroot_scene.gd"

const PMB = preload("res://scripts/pixel_mesh_builder.gd")
const HOENN_TREE_SCENE: PackedScene = preload("res://assets/3d/vegetation/hoenn_tree.glb")
const BRENDAN_HOUSE_SCENE: PackedScene = preload("res://assets/3d/buildings/brendan_house.glb")
const MAY_HOUSE_SCENE: PackedScene = preload("res://assets/3d/buildings/may_house.glb")
const BIRCH_LAB_SCENE: PackedScene = preload("res://assets/3d/buildings/birch_lab.glb")
const LITTLEROOT_SIGN_SCENE: PackedScene = preload("res://assets/3d/props/littleroot_sign.glb")
const LITTLEROOT_FLOWERS_SCENE: PackedScene = preload("res://assets/3d/props/littleroot_flowers.glb")
const CHARACTER_PIXEL := 0.035
const CHARACTER_DEPTH := 0.09
const PLAYER_WALK_FPS := 8.4
const VISUAL_YAW := 0.0
const FLOWER_METATILE := 0x004

var mesh_sprite: MeshInstance3D
var mesh_frames: Array[ArrayMesh] = []
var soft_grass_cache: Texture2D
var foliage_nodes: Array[Node3D] = []
var flower_wind_nodes: Array[Node3D] = []
var foliage_time := 0.0

func _build_environment() -> void:
    var world := WorldEnvironment.new()
    world.name = "WorldEnvironment"
    var env := Environment.new()
    env.background_mode = Environment.BG_COLOR
    env.background_color = Color(0.42,0.63,0.74)
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color(0.64,0.75,0.88)
    env.ambient_light_energy = 0.78
    env.tonemap_mode = Environment.TONE_MAPPER_AGX
    world.environment = env
    add_child(world)
    var sun := DirectionalLight3D.new()
    sun.name = "SunLight"
    sun.rotation_degrees = Vector3(-72,-28,0)
    sun.light_color = Color(1.0,0.91,0.78)
    sun.light_energy = 0.24
    sun.shadow_enabled = true
    sun.shadow_blur = 4.0
    sun.shadow_opacity = 0.58
    add_child(sun)

func _soft_grass_texture() -> Texture2D:
    if soft_grass_cache != null:
        return soft_grass_cache
    var image: Image = _render_metatile(0x001)
    var base := Color(0.30,0.55,0.40,1.0)
    for py in image.get_height():
        for px in image.get_width():
            var color: Color = image.get_pixel(px,py)
            color = color.lerp(base,0.82)
            image.set_pixel(px,py,color)
    soft_grass_cache = ImageTexture.create_from_image(image)
    return soft_grass_cache

func _ground_material(tex: Texture2D, x: int, y: int, grass_like: bool) -> StandardMaterial3D:
    var mat := _pixel_material(tex,true)
    if grass_like:
        var variation: float = float(((x * 5 + y * 3) % 5) - 2) * 0.008
        mat.albedo_color = Color(1.0 + variation,1.0 + variation * 0.7,1.0 + variation,1.0)
    return mat

func _build_ground_tiles() -> void:
    var grass := _soft_grass_texture()
    _build_terrain_apron(grass)
    for y in MAP_SIZE:
        for x in MAP_SIZE:
            var mid: int = _mid_at(x,y)
            var clean_object: bool = _uses_clean_ground(x,y,mid) or mid == FLOWER_METATILE
            var doorstep: bool = mid == 0x201
            var grass_like: bool = clean_object or doorstep or mid == 0x001
            var tex: Texture2D
            if grass_like:
                tex = grass
            elif _collision_at(x,y) != 0:
                tex = _texture_for_mid(mid,1)
            else:
                tex = _texture_for_mid(mid)
            var tile := MeshInstance3D.new()
            var plane := PlaneMesh.new()
            plane.size = Vector2(1.002,1.002)
            tile.mesh = plane
            tile.position = _cell_world(x,y)
            tile.material_override = _ground_material(tex,x,y,grass_like)
            add_child(tile)
            if doorstep:
                _create_doorstep_patch(x,y)
    _build_short_grass_accents()

func _build_short_grass_accents() -> void:
    var transforms: Array[Transform3D] = []
    for y in MAP_SIZE:
        for x in MAP_SIZE:
            var mid: int = _mid_at(x,y)
            var edge_zone: bool = x <= 2 or x >= MAP_SIZE - 3 or y <= 2 or y >= MAP_SIZE - 3
            var hash_value: int = x * 13 + y * 17
            var edge_accent: bool = edge_zone and (hash_value % 6) == 0
            var field_accent: bool = (not edge_zone) and (hash_value % 23) == 0
            if mid != 0x001 or _collision_at(x,y) != 0 or (not edge_accent and not field_accent):
                continue
            if _uses_clean_ground(x,y,mid):
                continue
            var cell := _cell_world(x,y)
            var count: int = 2
            for blade_index in count:
                var ox: float = -0.18 + float(blade_index) * 0.17
                var oz: float = 0.10 - float(blade_index % 2) * 0.19
                var pos := cell + Vector3(ox,0.075,oz)
                var yaw: float = deg_to_rad(float((x * 31 + y * 19 + blade_index * 47) % 90) - 45.0)
                var height_scale: float = 0.82 + float((x * 7 + y * 5 + blade_index * 3) % 5) * 0.07
                var basis := Basis(Vector3.UP,yaw).scaled(Vector3(1.0,height_scale,1.0))
                transforms.append(Transform3D(basis,pos))
    if transforms.is_empty():
        return
    var grass_mesh := BoxMesh.new()
    grass_mesh.size = Vector3(0.050,0.150,0.035)
    var shader := Shader.new()
    shader.code = "shader_type spatial; render_mode cull_disabled; void vertex(){ float phase=MODEL_MATRIX[3].x*1.73+MODEL_MATRIX[3].z*2.31; float top=clamp((VERTEX.y+0.075)/0.15,0.0,1.0); VERTEX.x += sin(TIME*0.82+phase)*0.010*top; VERTEX.z += cos(TIME*0.61+phase*1.7)*0.005*top; } void fragment(){ ALBEDO=vec3(0.30,0.56,0.17); ROUGHNESS=1.0; }"
    var grass_mat := ShaderMaterial.new()
    grass_mat.shader = shader
    grass_mesh.material = grass_mat
    var multimesh := MultiMesh.new()
    multimesh.transform_format = MultiMesh.TRANSFORM_3D
    multimesh.mesh = grass_mesh
    multimesh.instance_count = transforms.size()
    for i in transforms.size():
        multimesh.set_instance_transform(i,transforms[i])
    var instance := MultiMeshInstance3D.new()
    instance.name = "ShortGrassAccents"
    instance.multimesh = multimesh
    add_child(instance)

func _create_doorstep_patch(x: int, y: int) -> void:
    var root := Node3D.new()
    root.name = "DoorstepPatch_%d_%d" % [x,y]
    root.position = _cell_world(x,y)
    var outer := MeshInstance3D.new()
    var outer_mesh := CylinderMesh.new()
    outer_mesh.top_radius = 0.32
    outer_mesh.bottom_radius = 0.35
    outer_mesh.height = 0.015
    outer_mesh.radial_segments = 8
    outer.mesh = outer_mesh
    outer.position.y = 0.0075
    outer.rotation.y = deg_to_rad(22.5)
    outer.material_override = _color_material(Color(0.49,0.40,0.27))
    root.add_child(outer)
    var center := MeshInstance3D.new()
    var center_mesh := CylinderMesh.new()
    center_mesh.top_radius = 0.19
    center_mesh.bottom_radius = 0.22
    center_mesh.height = 0.009
    center_mesh.radial_segments = 8
    center.mesh = center_mesh
    center.position = Vector3(0.025,0.019,-0.030)
    center.rotation.y = deg_to_rad(22.5)
    center.material_override = _color_material(Color(0.64,0.55,0.38))
    root.add_child(center)
    add_child(root)

func _build_terrain_apron(grass: Texture2D) -> void:
    var apron := MeshInstance3D.new()
    apron.name = "TerrainApron"
    var plane := PlaneMesh.new()
    plane.size = Vector2(42.0,42.0)
    apron.mesh = plane
    apron.position.y = -0.028
    var shader := Shader.new()
    shader.code = "shader_type spatial; uniform sampler2D grass_tex : source_color, filter_nearest, repeat_enable; void fragment(){ ALBEDO = texture(grass_tex, UV * 42.0).rgb; }"
    var mat := ShaderMaterial.new()
    mat.shader = shader
    mat.set_shader_parameter("grass_tex",grass)
    apron.material_override = mat
    add_child(apron)

func _build_structures() -> void:
    _create_blender_building(BRENDAN_HOUSE_SCENE,"BrendanHouse",BRENDAN_HOUSE)
    _create_blender_building(MAY_HOUSE_SCENE,"MayHouse",MAY_HOUSE)
    _create_blender_building(BIRCH_LAB_SCENE,"BirchLab",BIRCH_LAB)

func _create_blender_building(packed: PackedScene, name: String, rect: Rect2i) -> void:
    var building := packed.instantiate() as Node3D
    building.name = name
    building.position = _rect_center(rect)
    add_child(building)
func _region_image(rect: Rect2i) -> Image:
    var image := Image.create(rect.size.x * 16, rect.size.y * 16, false, Image.FORMAT_RGBA8)
    image.fill(Color.TRANSPARENT)
    for ry in rect.size.y:
        for rx in rect.size.x:
            var mid: int = _mid_at(rect.position.x + rx, rect.position.y + ry)
            image.blit_rect(_render_metatile(mid), Rect2i(0,0,16,16), Vector2i(rx * 16, ry * 16))
    return image
func _create_blender_sign(x: int, y: int) -> void:
    var sign := LITTLEROOT_SIGN_SCENE.instantiate() as Node3D
    sign.name = "LittlerootSign_%d_%d" % [x,y]
    sign.position = _cell_world(x,y)
    sign.scale = Vector3(0.56,0.56,0.56)
    sign.rotation.x = deg_to_rad(-7.0)
    add_child(sign)

func _create_blender_flowers(x: int, y: int) -> void:
    var flowers := LITTLEROOT_FLOWERS_SCENE.instantiate() as Node3D
    flowers.name = "LittlerootFlowers_%d_%d" % [x,y]
    flowers.position = _cell_world(x,y)
    flowers.scale = Vector3(0.82,0.82,0.82)
    flowers.rotation.y = deg_to_rad(float(((x * 7 + y * 11) % 4) * 90))
    add_child(flowers)
    flowers.set_meta("wind_base_rotation",flowers.rotation)
    flowers.set_meta("wind_phase",float((x * 13 + y * 17) % 29) * 0.31)
    flower_wind_nodes.append(flowers)
func _build_player() -> void:
    player = CharacterBody3D.new()
    player.name = "Player"
    player.position = _cell_world(10,9) + Vector3(0,0.02,0)
    player.rotation = Vector3.ZERO
    var collision := CollisionShape3D.new()
    var capsule := CapsuleShape3D.new()
    capsule.radius = 0.18
    capsule.height = 0.56
    collision.shape = capsule
    collision.position.y = 0.29
    player.add_child(collision)

    _build_player_meshes()
    mesh_sprite = MeshInstance3D.new()
    mesh_sprite.name = "BrendanPixelMesh"
    mesh_sprite.mesh = mesh_frames[0]
    mesh_sprite.position = Vector3(0,0.02,0)
    mesh_sprite.rotation = Vector3(0,deg_to_rad(VISUAL_YAW),0)
    mesh_sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    player.add_child(mesh_sprite)
    var shadow := MeshInstance3D.new()
    shadow.name = "PlayerShadow"
    var shadow_mesh := CylinderMesh.new()
    shadow_mesh.top_radius = 0.22
    shadow_mesh.bottom_radius = 0.22
    shadow_mesh.height = 0.008
    shadow_mesh.radial_segments = 20
    shadow.mesh = shadow_mesh
    shadow.position.y = 0.008
    var shadow_mat := _color_material(Color(0.02,0.03,0.03,0.24))
    shadow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    shadow.material_override = shadow_mat
    player.add_child(shadow)
    add_child(player)
func _build_player_meshes() -> void:
    mesh_frames.clear()
    var source: Image = (load(SRC + "graphics/object_events/pics/people/brendan/walking.png") as Texture2D).get_image()
    source.convert(Image.FORMAT_RGBA8)
    var key: Color = source.get_pixel(0,0)
    for y in source.get_height():
        for x in source.get_width():
            var color: Color = source.get_pixel(x,y)
            if abs(color.r-key.r) < 0.002 and abs(color.g-key.g) < 0.002 and abs(color.b-key.b) < 0.002:
                color.a = 0.0
                source.set_pixel(x,y,color)
    var frame_width: int = source.get_width() / 9
    var frame_height: int = source.get_height()
    for i in 9:
        var frame := Image.create(frame_width,frame_height,false,Image.FORMAT_RGBA8)
        frame.fill(Color.TRANSPARENT)
        frame.blit_rect(source,Rect2i(i * frame_width,0,frame_width,frame_height),Vector2i.ZERO)
        mesh_frames.append(PMB.extruded_panel(frame,CHARACTER_PIXEL,CHARACTER_PIXEL,CHARACTER_DEPTH))
func _process(delta: float) -> void:
    foliage_time = fmod(foliage_time + delta,10000.0)
    for foliage in foliage_nodes:
        if not is_instance_valid(foliage):
            continue
        var base_rotation: Vector3 = foliage.get_meta("wind_base_rotation",foliage.rotation)
        var phase: float = float(foliage.get_meta("wind_phase",0.0))
        var primary: float = sin(foliage_time * 0.78 + phase)
        var secondary: float = sin(foliage_time * 1.31 + phase * 1.73) * 0.28
        var sway: float = deg_to_rad(0.48) * (primary + secondary)
        foliage.rotation = base_rotation + Vector3(sway * 0.30,0.0,sway)
    for flowers in flower_wind_nodes:
        if not is_instance_valid(flowers):
            continue
        var base_rotation: Vector3 = flowers.get_meta("wind_base_rotation",flowers.rotation)
        var phase: float = float(flowers.get_meta("wind_phase",0.0))
        var sway: float = deg_to_rad(0.72) * sin(foliage_time * 0.92 + phase)
        flowers.rotation = base_rotation + Vector3(sway * 0.65,0.0,sway * 0.35)

func _physics_process(delta: float) -> void:
    if player == null:
        return
    var left: bool = Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)
    var right: bool = Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)
    var up: bool = Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)
    var down: bool = Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)
    var horizontal: float = float(right) - float(left)
    var vertical: float = float(down) - float(up)
    var input := Vector2(horizontal,vertical)
    if horizontal != 0.0:
        input.y = 0.0
    elif vertical != 0.0:
        input.x = 0.0
    input = input.normalized()
    var target := Vector3(input.x,0,input.y) * PLAYER_SPEED
    var active: bool = input.length_squared() > 0.0
    var response: float = 1.0 - exp(-delta * (18.0 if active else 24.0))
    player.velocity.x = lerp(player.velocity.x,target.x,response)
    player.velocity.z = lerp(player.velocity.z,target.z,response)
    player.velocity.y = 0.0
    player.move_and_slide()
    player.position.x = clamp(player.position.x,-9.45,9.45)
    player.position.z = clamp(player.position.z,-9.45,9.45)
    player.rotation = Vector3.ZERO
    mesh_sprite.rotation = Vector3(0,deg_to_rad(VISUAL_YAW),0)
    _animate(input,delta)
    _update_camera(delta)
func _facing_base() -> int:
    if facing == "up":
        return 3
    if facing == "side":
        return 6
    return 0
func _animate(input: Vector2, delta: float) -> void:
    var base: int = _facing_base()
    if input.length_squared() < 0.01:
        walk_t = 0.0
        mesh_sprite.mesh = mesh_frames[base]
        return
    if input.x != 0.0:
        facing = "side"
        mesh_sprite.scale.x = -1.0 if input.x < 0.0 else 1.0
    elif input.y < 0.0:
        facing = "up"
        mesh_sprite.scale.x = 1.0
    else:
        facing = "down"
        mesh_sprite.scale.x = 1.0
    var speed_ratio: float = clamp(Vector2(player.velocity.x,player.velocity.z).length() / PLAYER_SPEED,0.0,1.0)
    walk_t += delta * PLAYER_WALK_FPS * speed_ratio
    var phase: int = int(walk_t) % 4
    var step: int = 0
    if phase == 1:
        step = 1
    elif phase == 3:
        step = 2
    base = _facing_base()
    mesh_sprite.mesh = mesh_frames[base + step]
func _build_camera() -> void:
    camera = Camera3D.new()
    camera.name = "FollowCamera"
    camera.projection = Camera3D.PROJECTION_ORTHOGONAL
    camera.size = 11.2
    camera.near = 0.05
    camera.far = 80.0
    camera.rotation_degrees = Vector3(-55.0,0.0,0.0)
    camera.current = true
    add_child(camera)
    _update_camera(1.0)
func _update_camera(delta: float) -> void:
    if player == null or camera == null:
        return
    var desired := player.position + Vector3(0.0,8.57,6.00)
    var weight: float = 1.0 if delta >= 1.0 else 1.0 - exp(-delta * 8.0)
    camera.position = camera.position.lerp(desired,weight)
    camera.rotation_degrees = Vector3(-55.0,0.0,0.0)
func _object_image_clean(mid: int) -> Image:
    var full: Image = _render_metatile(mid)
    var grass: Image = _render_metatile(0x001)
    for y in full.get_height():
        for x in full.get_width():
            var color: Color = full.get_pixel(x,y)
            var base: Color = grass.get_pixel(x,y)
            var diff: float = abs(color.r-base.r) + abs(color.g-base.g) + abs(color.b-base.b)
            if diff < 0.045:
                color.a = 0.0
                full.set_pixel(x,y,color)
    return full
func _build_trees_and_props() -> void:
    var occupied: Dictionary = {}
    for y in MAP_SIZE:
        for x in MAP_SIZE:
            var mid: int = _mid_at(x,y)
            if _is_tree(mid):
                var key: int = y * MAP_SIZE + x
                if occupied.has(key):
                    continue
                if _can_form_tree_2x2(x,y,occupied):
                    _create_blender_tree(x,y,false)
                    _mark_tree_2x2(x,y,occupied)
                elif y == MAP_SIZE - 1 and x + 1 < MAP_SIZE and _is_tree(_mid_at(x + 1,y)):
                    _create_blender_tree(x,y,true)
                    occupied[key] = true
                    occupied[y * MAP_SIZE + x + 1] = true
            elif mid == SIGN_METATILE:
                _create_blender_sign(x,y)
            elif mid == FLOWER_METATILE:
                _create_blender_flowers(x,y)
func _can_form_tree_2x2(x: int, y: int, occupied: Dictionary) -> bool:
    if x + 1 >= MAP_SIZE or y + 1 >= MAP_SIZE:
        return false
    for cy in range(y,y + 2):
        for cx in range(x,x + 2):
            var key: int = cy * MAP_SIZE + cx
            if occupied.has(key) or not _is_tree(_mid_at(cx,cy)):
                return false
    return true

func _mark_tree_2x2(x: int, y: int, occupied: Dictionary) -> void:
    for cy in range(y,y + 2):
        for cx in range(x,x + 2):
            occupied[cy * MAP_SIZE + cx] = true

func _create_blender_tree(x: int, y: int, partial_bottom: bool) -> void:
    var tree := HOENN_TREE_SCENE.instantiate() as Node3D
    tree.name = "HoennTree_%d_%d" % [x,y]
    var top_left: Vector3 = _cell_world(x,y)
    var bottom_right: Vector3 = _cell_world(x + 1,y + 1)
    tree.position = (top_left + bottom_right) * 0.5
    if partial_bottom:
        tree.position.z += 0.05
    var scale_variation: float = 1.0 + float(((x * 11 + y * 7) % 5) - 2) * 0.018
    tree.scale = Vector3(1.30,1.08,1.30) * scale_variation
    var yaw_variation: float = float(((x * 3 + y * 5) % 7) - 3) * 1.15
    tree.rotation.y = deg_to_rad(yaw_variation)
    add_child(tree)
    _register_tree_foliage(tree,x,y)

func _register_tree_foliage(tree: Node3D, x: int, y: int) -> void:
    var base_phase: float = float((x * 17 + y * 29) % 37) * 0.29
    var nodes: Array[Node] = [tree]
    var local_index := 0
    while not nodes.is_empty():
        var current: Node = nodes.pop_back()
        for child in current.get_children():
            nodes.append(child)
            if child is Node3D and String(child.name).begins_with("Crown"):
                var foliage := child as Node3D
                foliage.set_meta("wind_base_rotation",foliage.rotation)
                foliage.set_meta("wind_phase",base_phase + float(local_index) * 0.37)
                foliage_nodes.append(foliage)
                local_index += 1

func _append_spaced_trunk(trunks: Array[Vector2i], cell: Vector2i) -> void:
    for existing in trunks:
        if Vector2(existing).distance_to(Vector2(cell)) < 1.45:
            return
    trunks.append(cell)
func _canopy_only(source: Image) -> Image:
    var image: Image = source.duplicate()
    for y in image.get_height():
        for x in image.get_width():
            var color: Color = image.get_pixel(x,y)
            if color.a <= 0.05:
                continue
            var green: bool = color.g > color.r * 1.04 and color.g > color.b * 1.04
            if not green:
                color.a = 0.0
                image.set_pixel(x,y,color)
    return image
func _brown_pixel_count(image: Image) -> int:
    var count: int = 0
    for y in image.get_height():
        for x in image.get_width():
            var color: Color = image.get_pixel(x,y)
            if color.a <= 0.05:
                continue
            var brown: bool = color.r > color.g * 1.10 and color.r > color.b * 1.25 and color.r < 0.75
            if brown:
                count += 1
    return count

