extends Node3D

const MAP_SIZE := 20
const PLAYER_SPEED := 3.35
const PLAYER_ACCEL := 18.0
const SRC := "res://local_assets/source/"
const TILE_GRAY: Array[int] = [255,238,222,205,189,172,156,139,115,98,82,65,49,32,16,0]

const BRENDAN_HOUSE := Rect2i(2, 4, 5, 5)
const MAY_HOUSE := Rect2i(13, 4, 5, 5)
const BIRCH_LAB := Rect2i(3, 12, 7, 5)
const TREE_MIN := 0x1CE
const TREE_MAX := 0x1E7
const SIGN_METATILE := 0x003

var map_values: PackedInt32Array
var primary_tiles: Image
var secondary_tiles: Image
var primary_meta: PackedByteArray
var secondary_meta: PackedByteArray
var palettes: Array = []
var texture_cache: Dictionary = {}

var player: CharacterBody3D
var sprite: Sprite3D
var camera: Camera3D
var walk_t := 0.0
var facing := "down"
func _ready() -> void:
    _load_source()
    _build_environment()
    _build_ground_tiles()
    _build_structures()
    _build_trees_and_props()
    _build_collision()
    _build_player()
    _build_camera()

func _load_source() -> void:
    primary_tiles = (load(SRC + "data/tilesets/primary/general/tiles.png") as Texture2D).get_image()
    secondary_tiles = (load(SRC + "data/tilesets/secondary/petalburg/tiles.png") as Texture2D).get_image()
    primary_meta = FileAccess.get_file_as_bytes(SRC + "data/tilesets/primary/general/metatiles.bin")
    secondary_meta = FileAccess.get_file_as_bytes(SRC + "data/tilesets/secondary/petalburg/metatiles.bin")
    var map_bytes := FileAccess.get_file_as_bytes(SRC + "data/layouts/LittlerootTown/map.bin")
    for i in MAP_SIZE * MAP_SIZE:
        map_values.append(_u16(map_bytes, i * 2))
    for p in 6:
        palettes.append(_read_palette(SRC + "data/tilesets/primary/general/palettes/%02d.pal" % p))
    for p in range(6, 13):
        palettes.append(_read_palette(SRC + "data/tilesets/secondary/petalburg/palettes/%02d.pal" % p))

func _read_palette(path: String) -> Array:
    var out: Array = []
    var lines := FileAccess.get_file_as_string(path).replace("\r", "").split("\n")
    for i in range(3, min(19, lines.size())):
        var parts := lines[i].strip_edges().split(" ")
        if parts.size() >= 3:
            out.append(Color8(int(parts[0]), int(parts[1]), int(parts[2]), 255))
    return out

func _u16(bytes: PackedByteArray, at: int) -> int:
    if at < 0 or at + 1 >= bytes.size():
        return 0
    return int(bytes[at]) | (int(bytes[at + 1]) << 8)

func _mid_at(x: int, y: int) -> int:
    return map_values[y * MAP_SIZE + x] & 0x3ff

func _collision_at(x: int, y: int) -> int:
    return (map_values[y * MAP_SIZE + x] >> 10) & 3
func _texture_for_mid(mid: int, layer_mask: int = 3) -> Texture2D:
    var key := "%d:%d" % [mid, layer_mask]
    if texture_cache.has(key):
        return texture_cache[key]
    var tex := ImageTexture.create_from_image(_render_metatile(mid, layer_mask))
    texture_cache[key] = tex
    return tex

func _render_metatile(mid: int, layer_mask: int = 3) -> Image:
    var out := Image.create(16, 16, false, Image.FORMAT_RGBA8)
    out.fill(Color.TRANSPARENT)
    var blob := primary_meta if mid < 512 else secondary_meta
    var offset := mid * 16 if mid < 512 else (mid - 512) * 16
    for layer in 2:
        if (layer_mask & (1 << layer)) == 0:
            continue
        for q in 4:
            var entry := _u16(blob, offset + (layer * 4 + q) * 2)
            _paint_tile(out, (q % 2) * 8, (q / 2) * 8, entry, layer == 1 or layer_mask != 3)
    return out
func _paint_tile(dst: Image, dx: int, dy: int, entry: int, transparent_zero: bool) -> void:
    var tile_id := entry & 0x3ff
    var hflip := ((entry >> 10) & 1) == 1
    var vflip := ((entry >> 11) & 1) == 1
    var pal_id := (entry >> 12) & 0xf
    var src := primary_tiles if tile_id < 512 else secondary_tiles
    var tid := tile_id if tile_id < 512 else tile_id - 512
    var cols: int = src.get_width() >> 3
    var rows: int = src.get_height() >> 3
    if tid < 0 or tid >= cols * rows:
        return
    var palette: Array = palettes[pal_id] if pal_id < palettes.size() else palettes[0]
    var sx0: int = (tid % cols) * 8
    var sy0: int = (tid / cols) * 8
    for py in 8:
        for px in 8:
            var sx := sx0 + (7 - px if hflip else px)
            var sy := sy0 + (7 - py if vflip else py)
            var idx := _gray_index(src.get_pixel(sx, sy).r)
            if transparent_zero and idx == 0:
                continue
            dst.set_pixel(dx + px, dy + py, palette[idx])
func _gray_index(r: float) -> int:
    var value := int(round(r * 255.0))
    var best := 0
    var dist := 999
    for i in TILE_GRAY.size():
        var d: int = abs(TILE_GRAY[i] - value)
        if d < dist:
            dist = d
            best = i
    return best

func _build_environment() -> void:
    var world := WorldEnvironment.new()
    var env := Environment.new()
    env.background_mode = Environment.BG_COLOR
    env.background_color = Color(0.46, 0.70, 0.82)
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color(0.78, 0.88, 1.0)
    env.ambient_light_energy = 0.62
    env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
    world.environment = env
    add_child(world)
    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-55, -32, 0)
    sun.light_color = Color(1.0, 0.94, 0.82)
    sun.light_energy = 1.05
    sun.shadow_enabled = true
    add_child(sun)

func _build_ground_tiles() -> void:
    var grass := _texture_for_mid(0x001)
    for y in MAP_SIZE:
        for x in MAP_SIZE:
            var mid := _mid_at(x, y)
            var tex := grass if _uses_clean_ground(x, y, mid) else _texture_for_mid(mid)
            var tile := MeshInstance3D.new()
            var mesh := PlaneMesh.new()
            mesh.size = Vector2(1.002, 1.002)
            tile.mesh = mesh
            tile.position = _cell_world(x, y)
            tile.material_override = _pixel_material(tex)
            add_child(tile)

func _uses_clean_ground(x: int, y: int, mid: int) -> bool:
    return _inside(BRENDAN_HOUSE, x, y) or _inside(MAY_HOUSE, x, y) \
        or _inside(BIRCH_LAB, x, y) or _is_tree(mid) or mid == SIGN_METATILE
func _inside(rect: Rect2i, x: int, y: int) -> bool:
    return x >= rect.position.x and x < rect.end.x and y >= rect.position.y and y < rect.end.y

func _is_tree(mid: int) -> bool:
    return mid >= TREE_MIN and mid <= TREE_MAX

func _pixel_material(tex: Texture2D, shaded: bool = false) -> StandardMaterial3D:
    var mat := StandardMaterial3D.new()
    mat.albedo_texture = tex
    mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
    mat.roughness = 1.0
    if not shaded:
        mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    return mat

func _color_material(color: Color) -> StandardMaterial3D:
    var mat := StandardMaterial3D.new()
    mat.albedo_color = color
    mat.roughness = 0.92
    return mat

func _region_texture(rect: Rect2i) -> Texture2D:
    var image := Image.create(rect.size.x * 16, rect.size.y * 16, false, Image.FORMAT_RGBA8)
    image.fill(Color.TRANSPARENT)
    for ry in rect.size.y:
        for rx in rect.size.x:
            var mid := _mid_at(rect.position.x + rx, rect.position.y + ry)
            image.blit_rect(_render_metatile(mid), Rect2i(0, 0, 16, 16), Vector2i(rx * 16, ry * 16))
    image.generate_mipmaps()
    return ImageTexture.create_from_image(image)
func _build_structures() -> void:
    _create_building("BrendanHouse", BRENDAN_HOUSE, 1.58, Color(0.72, 0.62, 0.49))
    _create_building("MayHouse", MAY_HOUSE, 1.58, Color(0.72, 0.62, 0.49))
    _create_building("BirchLab", BIRCH_LAB, 1.48, Color(0.68, 0.72, 0.63))

func _create_building(name: String, rect: Rect2i, height: float, wall_color: Color) -> void:
    var root := Node3D.new()
    root.name = name
    add_child(root)
    var center := _rect_center(rect)

    var body := MeshInstance3D.new()
    var body_mesh := BoxMesh.new()
    body_mesh.size = Vector3(rect.size.x - 0.08, height, rect.size.y - 0.08)
    body.mesh = body_mesh
    body.position = center + Vector3(0, height * 0.5, 0)
    body.material_override = _color_material(wall_color)
    root.add_child(body)
    var front_rows: int = mini(2, rect.size.y)
    var roof_rows: int = rect.size.y
    var roof_rect := Rect2i(rect.position.x, rect.position.y, rect.size.x, roof_rows)
    var roof := MeshInstance3D.new()
    var roof_mesh := PlaneMesh.new()
    roof_mesh.size = Vector2(rect.size.x + 0.08, roof_rows + 0.08)
    roof.mesh = roof_mesh
    roof.position = _rect_center(roof_rect) + Vector3(0, height + sin(deg_to_rad(12.0)) * float(roof_rows) * 0.5 + 0.055, 0)
    roof.rotation.x = deg_to_rad(12.0)
    roof.material_override = _roof_material(_region_texture(roof_rect))
    root.add_child(roof)

    var front_rect := Rect2i(rect.position.x, rect.end.y - front_rows, rect.size.x, front_rows)
    var facade := MeshInstance3D.new()
    var facade_mesh := QuadMesh.new()
    facade_mesh.size = Vector2(rect.size.x, height * 1.08)
    facade.mesh = facade_mesh
    facade.position = Vector3(center.x, height * 0.52, _south_edge(rect) + 0.012)
    facade.material_override = _pixel_material(_region_texture(front_rect))
    root.add_child(facade)
    var trim := MeshInstance3D.new()
    var trim_mesh := BoxMesh.new()
    trim_mesh.size = Vector3(rect.size.x + 0.16, 0.10, rect.size.y + 0.16)
    trim.mesh = trim_mesh
    trim.position = center + Vector3(0, height - 0.015, 0)
    trim.material_override = _color_material(wall_color * 0.78)
    root.add_child(trim)
func _rect_center(rect: Rect2i) -> Vector3:
    var first := _cell_world(rect.position.x, rect.position.y)
    var last := _cell_world(rect.end.x - 1, rect.end.y - 1)
    return (first + last) * 0.5

func _south_edge(rect: Rect2i) -> float:
    return _cell_world(rect.position.x, rect.end.y - 1).z + 0.5

func _build_trees_and_props() -> void:
    for y in MAP_SIZE:
        for x in MAP_SIZE:
            var mid := _mid_at(x, y)
            if _is_tree(mid):
                _create_tree(x, y, _texture_for_mid(mid))
            elif mid == SIGN_METATILE:
                _create_sign(x, y)
func _create_tree(x: int, y: int, tex: Texture2D) -> void:
    var pos := _cell_world(x, y)
    var trunk := MeshInstance3D.new()
    var trunk_mesh := BoxMesh.new()
    trunk_mesh.size = Vector3(0.20, 0.62, 0.20)
    trunk.mesh = trunk_mesh
    trunk.position = pos + Vector3(0, 0.31, 0)
    trunk.material_override = _color_material(Color(0.32, 0.20, 0.10))
    add_child(trunk)

    var canopy := MeshInstance3D.new()
    var canopy_mesh := BoxMesh.new()
    canopy_mesh.size = Vector3(0.94, 0.58, 0.94)
    canopy.mesh = canopy_mesh
    canopy.position = pos + Vector3(0, 0.82, 0)
    canopy.material_override = _color_material(Color(0.20, 0.48, 0.22))
    add_child(canopy)

    var top := MeshInstance3D.new()
    var top_mesh := PlaneMesh.new()
    top_mesh.size = Vector2(0.98, 0.98)
    top.mesh = top_mesh
    top.position = pos + Vector3(0, 1.115, 0)
    top.material_override = _pixel_material(tex)
    add_child(top)
func _create_sign(x: int, y: int) -> void:
    var pos := _cell_world(x, y)
    var pole := MeshInstance3D.new()
    var pole_mesh := BoxMesh.new()
    pole_mesh.size = Vector3(0.10, 0.54, 0.10)
    pole.mesh = pole_mesh
    pole.position = pos + Vector3(0, 0.27, 0)
    pole.material_override = _color_material(Color(0.30, 0.20, 0.11))
    add_child(pole)

    var board := MeshInstance3D.new()
    var board_mesh := BoxMesh.new()
    board_mesh.size = Vector3(0.72, 0.48, 0.08)
    board.mesh = board_mesh
    board.position = pos + Vector3(0, 0.67, 0.06)
    board.material_override = _color_material(Color(0.72, 0.57, 0.32))
    add_child(board)

func _build_collision() -> void:
    var body := StaticBody3D.new()
    body.name = "LittlerootCollision"
    add_child(body)
    for y in MAP_SIZE:
        for x in MAP_SIZE:
            if _collision_at(x, y) == 0:
                continue
            var shape_node := CollisionShape3D.new()
            var shape := BoxShape3D.new()
            shape.size = Vector3(0.92, 1.4, 0.92)
            shape_node.shape = shape
            shape_node.position = _cell_world(x, y) + Vector3(0, 0.70, 0)
            body.add_child(shape_node)

func _build_player() -> void:
    player = CharacterBody3D.new()
    player.name = "Player"
    player.position = _cell_world(10, 9) + Vector3(0, 0.02, 0)

    var col := CollisionShape3D.new()
    var capsule := CapsuleShape3D.new()
    capsule.radius = 0.19
    capsule.height = 0.58
    col.shape = capsule
    col.position.y = 0.30
    player.add_child(col)

    var shadow := MeshInstance3D.new()
    var shadow_mesh := CylinderMesh.new()
    shadow_mesh.top_radius = 0.22
    shadow_mesh.bottom_radius = 0.22
    shadow_mesh.height = 0.012
    shadow.mesh = shadow_mesh
    shadow.position.y = 0.01
    var shadow_mat := _color_material(Color(0.02, 0.03, 0.03, 0.28))
    shadow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    shadow.material_override = shadow_mat
    player.add_child(shadow)
    sprite = Sprite3D.new()
    sprite.name = "BrendanSprite"
    sprite.texture = _chroma_key_texture(SRC + "graphics/object_events/pics/people/brendan/walking.png")
    sprite.hframes = 9
    sprite.frame = 0
    sprite.pixel_size = 0.035
    sprite.position.y = 0.57
    sprite.billboard = BaseMaterial3D.BILLBOARD_DISABLED
    sprite.rotation = Vector3(0, deg_to_rad(31.5), 0)
    sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
    sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
    sprite.shaded = false
    sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    player.add_child(sprite)
    add_child(player)

func _chroma_key_texture(path: String) -> Texture2D:
    var source := (load(path) as Texture2D).get_image()
    source.convert(Image.FORMAT_RGBA8)
    var key := source.get_pixel(0, 0)
    for y in source.get_height():
        for x in source.get_width():
            var c := source.get_pixel(x, y)
            if abs(c.r - key.r) < 0.001 and abs(c.g - key.g) < 0.001 and abs(c.b - key.b) < 0.001:
                c.a = 0.0
                source.set_pixel(x, y, c)
    return ImageTexture.create_from_image(source)
func _build_camera() -> void:
    camera = Camera3D.new()
    camera.name = "FollowCamera"
    camera.fov = 36.0
    camera.near = 0.05
    camera.current = true
    add_child(camera)
    _update_camera(1.0)

func _physics_process(delta: float) -> void:
    if player == null:
        return
    var horizontal := float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) \
        - float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT))
    var vertical := float(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)) \
        - float(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP))
    var input := Vector2(horizontal, vertical)
    if horizontal != 0.0:
        input.y = 0.0
    elif vertical != 0.0:
        input.x = 0.0
    input = input.normalized()

    var target := Vector3(input.x, 0, input.y) * PLAYER_SPEED
    player.velocity.x = move_toward(player.velocity.x, target.x, PLAYER_ACCEL * delta)
    player.velocity.z = move_toward(player.velocity.z, target.z, PLAYER_ACCEL * delta)
    player.velocity.y = 0.0
    player.move_and_slide()
    player.position.x = clamp(player.position.x, -9.45, 9.45)
    player.position.z = clamp(player.position.z, -9.45, 9.45)
    _animate(input, delta)
    _update_camera(delta)
    if Input.is_key_pressed(KEY_ESCAPE):
        get_tree().quit()

func _animate(input: Vector2, delta: float) -> void:
    if input.length_squared() < 0.01:
        walk_t = 0.0
        sprite.frame = {"down":0, "up":3, "side":6}.get(facing, 0)
        return
    if input.x != 0.0:
        facing = "side"
        sprite.flip_h = input.x < 0.0
    elif input.y < 0.0:
        facing = "up"
        sprite.flip_h = false
    else:
        facing = "down"
        sprite.flip_h = false
    walk_t += delta * 8.0
    sprite.frame = {"down":0, "up":3, "side":6}[facing] + (int(walk_t) % 3)

func _update_camera(delta: float) -> void:
    if player == null or camera == null:
        return
    var desired := player.position + Vector3(3.2, 10.0, 5.0)
    var focus := player.position + Vector3(0, 0.42, -0.55)
    var weight := 1.0 if delta >= 1.0 else 1.0 - exp(-delta * 6.0)
    camera.position = camera.position.lerp(desired, weight)
    camera.look_at(focus, Vector3.UP)

func _cell_world(x: int, y: int) -> Vector3:
    return Vector3((float(x) + 0.5) - MAP_SIZE / 2.0, 0, (float(y) + 0.5) - MAP_SIZE / 2.0)


func _roof_material(tex: Texture2D) -> StandardMaterial3D:
    var mat := StandardMaterial3D.new()
    mat.albedo_texture = tex
    mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS_ANISOTROPIC
    mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    mat.roughness = 1.0
    return mat
