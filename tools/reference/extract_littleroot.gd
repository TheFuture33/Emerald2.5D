extends SceneTree

const SRC := "res://local_assets/source/"
const OUT := "res://local_assets/reference_pack/"
const CHECKPOINT := "res://captures/checkpoints/01_source_reference.png"
const MAP_SIZE := 20
const TILE_GRAY: Array[int] = [255,238,222,205,189,172,156,139,115,98,82,65,49,32,16,0]

var map_values: PackedInt32Array
var primary_tiles: Image
var secondary_tiles: Image
var primary_meta: PackedByteArray
var secondary_meta: PackedByteArray
var palettes: Array = []

func _initialize() -> void:
    DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
    DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://captures/checkpoints/"))
    _load_source()
    var native := _render_map()
    _save_scaled(native, OUT + "littleroot_native.png", 1)
    _save_scaled(native, OUT + "littleroot_4x.png", 4)
    _save_scaled(native, CHECKPOINT, 4)
    _export_collision_reference(native)
    _export_used_metatiles()
    _export_brendan_reference()
    _write_manifest()
    print("SOURCE_REFERENCE=PASS")
    print("MAP_SIZE=%dx%d" % [MAP_SIZE, MAP_SIZE])
    print("CHECKPOINT=" + ProjectSettings.globalize_path(CHECKPOINT))
    quit()

func _load_source() -> void:
    var primary_path := ProjectSettings.globalize_path(SRC + "data/tilesets/primary/general/tiles.png")
    var secondary_path := ProjectSettings.globalize_path(SRC + "data/tilesets/secondary/petalburg/tiles.png")
    primary_tiles = Image.load_from_file(primary_path)
    secondary_tiles = Image.load_from_file(secondary_path)
    primary_meta = FileAccess.get_file_as_bytes(SRC + "data/tilesets/primary/general/metatiles.bin")
    secondary_meta = FileAccess.get_file_as_bytes(SRC + "data/tilesets/secondary/petalburg/metatiles.bin")
    var map_bytes := FileAccess.get_file_as_bytes(SRC + "data/layouts/LittlerootTown/map.bin")
    if map_bytes.size() != MAP_SIZE * MAP_SIZE * 2:
        push_error("Unexpected Littleroot map size: %d bytes" % map_bytes.size())
        quit(1)
        return
    for i in MAP_SIZE * MAP_SIZE:
        map_values.append(_u16(map_bytes, i * 2))
    for p in range(0, 6):
        palettes.append(_read_palette(SRC + "data/tilesets/primary/general/palettes/%02d.pal" % p))
    for p in range(6, 16):
        palettes.append(_read_palette(SRC + "data/tilesets/secondary/petalburg/palettes/%02d.pal" % p))

func _read_palette(path: String) -> Array:
    var out: Array = []
    var lines := FileAccess.get_file_as_string(path).replace("\r", "").split("\n")
    for i in range(3, mini(19, lines.size())):
        var parts := lines[i].strip_edges().split(" ", false)
        if parts.size() >= 3:
            out.append(Color8(int(parts[0]), int(parts[1]), int(parts[2]), 255))
    return out
func _u16(bytes: PackedByteArray, at: int) -> int:
    if at < 0 or at + 1 >= bytes.size():
        return 0
    return int(bytes[at]) | (int(bytes[at + 1]) << 8)

func _gray_index(red: float) -> int:
    var value := int(round(red * 255.0))
    var best := 0
    var best_distance := 999
    for i in TILE_GRAY.size():
        var distance: int = abs(TILE_GRAY[i] - value)
        if distance < best_distance:
            best_distance = distance
            best = i
    return best

func _render_map() -> Image:
    var image := Image.create(MAP_SIZE * 16, MAP_SIZE * 16, false, Image.FORMAT_RGBA8)
    image.fill(Color.TRANSPARENT)
    for y in MAP_SIZE:
        for x in MAP_SIZE:
            var mid: int = map_values[y * MAP_SIZE + x] & 0x3ff
            image.blit_rect(_render_metatile(mid), Rect2i(0, 0, 16, 16), Vector2i(x * 16, y * 16))
    return image
func _render_metatile(mid: int) -> Image:
    var out := Image.create(16, 16, false, Image.FORMAT_RGBA8)
    out.fill(Color.TRANSPARENT)
    var blob := primary_meta if mid < 512 else secondary_meta
    var offset := mid * 16 if mid < 512 else (mid - 512) * 16
    for layer in 2:
        for quadrant in 4:
            var entry := _u16(blob, offset + (layer * 4 + quadrant) * 2)
            _paint_tile(out, (quadrant % 2) * 8, (quadrant / 2) * 8, entry, layer == 1)
    return out

func _paint_tile(dst: Image, dx: int, dy: int, entry: int, transparent_zero: bool) -> void:
    var tile_id := entry & 0x3ff
    var hflip := ((entry >> 10) & 1) == 1
    var vflip := ((entry >> 11) & 1) == 1
    var palette_id := (entry >> 12) & 0xf
    var source := primary_tiles if tile_id < 512 else secondary_tiles
    var local_id := tile_id if tile_id < 512 else tile_id - 512
    var columns: int = source.get_width() >> 3
    if local_id < 0 or local_id >= columns * (source.get_height() >> 3):
        return
    var palette: Array = palettes[palette_id]
    var sx0: int = (local_id % columns) * 8
    var sy0: int = (local_id / columns) * 8
    for py in 8:
        for px in 8:
            var sx := sx0 + (7 - px if hflip else px)
            var sy := sy0 + (7 - py if vflip else py)
            var index := _gray_index(source.get_pixel(sx, sy).r)
            if transparent_zero and index == 0:
                continue
            dst.set_pixel(dx + px, dy + py, palette[index])

func _save_scaled(source: Image, path: String, scale: int) -> void:
    var image := source.duplicate()
    if scale > 1:
        image.resize(source.get_width() * scale, source.get_height() * scale, Image.INTERPOLATE_NEAREST)
    if image.save_png(ProjectSettings.globalize_path(path)) != OK:
        push_error("Failed to save " + path)

func _export_brendan_reference() -> void:
    var path := ProjectSettings.globalize_path(SRC + "graphics/object_events/pics/people/brendan/walking.png")
    var image := Image.load_from_file(path)
    _save_scaled(image, OUT + "brendan_walking_8x.png", 8)
func _export_collision_reference(native: Image) -> void:
    var image := native.duplicate()
    var collision_colors := [
        Color.TRANSPARENT,
        Color(1.0, 0.18, 0.12, 0.42),
        Color(1.0, 0.65, 0.08, 0.42),
        Color(0.75, 0.15, 1.0, 0.42)
    ]
    for y in MAP_SIZE:
        for x in MAP_SIZE:
            var collision: int = (map_values[y * MAP_SIZE + x] >> 10) & 3
            if collision == 0:
                continue
            var overlay := Image.create(16, 16, false, Image.FORMAT_RGBA8)
            overlay.fill(collision_colors[collision])
            image.blend_rect(overlay, Rect2i(0, 0, 16, 16), Vector2i(x * 16, y * 16))
    _save_scaled(image, OUT + "littleroot_collision_4x.png", 4)
func _used_metatile_ids() -> Array[int]:
    var seen: Dictionary = {}
    for value in map_values:
        seen[int(value) & 0x3ff] = true
    var ids: Array[int] = []
    for key in seen.keys():
        ids.append(int(key))
    ids.sort()
    return ids

func _export_used_metatiles() -> void:
    var ids := _used_metatile_ids()
    var columns := 8
    var rows: int = ceili(float(ids.size()) / float(columns))
    var atlas := Image.create(columns * 16, rows * 16, false, Image.FORMAT_RGBA8)
    atlas.fill(Color(0.08, 0.09, 0.11, 1.0))
    for i in ids.size():
        var x := (i % columns) * 16
        var y := (i / columns) * 16
        atlas.blit_rect(_render_metatile(ids[i]), Rect2i(0, 0, 16, 16), Vector2i(x, y))
    _save_scaled(atlas, OUT + "used_metatiles_4x.png", 4)
func _write_manifest() -> void:
    var ids := _used_metatile_ids()
    var counts: Dictionary = {}
    var collision_counts := [0, 0, 0, 0]
    for value in map_values:
        var mid: int = int(value) & 0x3ff
        counts[mid] = int(counts.get(mid, 0)) + 1
        collision_counts[(int(value) >> 10) & 3] += 1
    var lines := PackedStringArray()
    lines.append("Littleroot source reference")
    lines.append("map=20x20 metatiles / 320x320 native pixels")
    lines.append("unique_metatiles=%d" % ids.size())
    lines.append("collision_cells=0:%d 1:%d 2:%d 3:%d" % collision_counts)
    lines.append("")
    lines.append("metatile atlas order (row-major):")
    for mid in ids:
        lines.append("0x%03X count=%d" % [mid, counts[mid]])
    var file := FileAccess.open(OUT + "littleroot_manifest.txt", FileAccess.WRITE)
    file.store_string("\n".join(lines) + "\n")
