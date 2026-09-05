extends RefCounted

const TOWN := "LittlerootTown"
const Z_SCALE := 1.3673274611 # 1 / sin(47 degrees): square source cells in projection.
var world: Dictionary
var maps: Dictionary

func _init(path: String = "res://data/world.json") -> void:
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	assert(parsed is Dictionary, "Run tools/import_emerald.py before launching.")
	world = parsed
	maps = world.maps

func cell_value(map_name: String, cell: Vector2i) -> int:
	var record: Dictionary = maps[map_name]
	if cell.x < 0 or cell.y < 0 or cell.x >= int(record.width) or cell.y >= int(record.height):
		return -1
	return int(record.cells[cell.y * int(record.width) + cell.x])

func passable(map_name: String, cell: Vector2i) -> bool:
	var value := cell_value(map_name, cell)
	return value >= 0 and ((value >> 10) & 3) == 0

func can_step(map_name: String, origin: Vector2i, destination: Vector2i, occupied: Array = []) -> bool:
	if absi(destination.x - origin.x) + absi(destination.y - origin.y) != 1:
		return false
	if (not passable(map_name, destination) and warp_at(map_name, destination).is_empty()) or destination in occupied:
		return false
	var elevation_a := (cell_value(map_name, origin) >> 12) & 15
	var elevation_b := (cell_value(map_name, destination) >> 12) & 15
	# Emerald elevation 0 is a wildcard (doors); 15 is an overpass layer.
	return elevation_a == 0 or elevation_b == 0 or elevation_a == elevation_b or elevation_a == 15 or elevation_b == 15

static func position_for(cell: Vector2i) -> Vector3:
	return Vector3(float(cell.x), 0.0, float(cell.y) * Z_SCALE)

func warp_at(map_name: String, cell: Vector2i) -> Dictionary:
	for warp in maps[map_name].warps:
		if Vector2i(int(warp.x), int(warp.y)) == cell:
			return warp
	return {}

func sign_at(map_name: String, cell: Vector2i) -> Dictionary:
	for sign in maps[map_name].signs:
		if Vector2i(int(sign.x), int(sign.y)) == cell:
			return sign
	return {}

func warp_destination(warp: Dictionary) -> Dictionary:
	var map_name: String = world.ids[warp.dest_map]
	var target: Dictionary = maps[map_name].warps[int(warp.dest_warp_id)]
	return {"map": map_name, "cell": Vector2i(int(target.x), int(target.y))}

func text_for_script(script: String) -> String:
	var aliases := {
		"LittlerootTown_EventScript_BrendansHouseSign": "LittlerootTown_Text_PlayersHouse",
		"LittlerootTown_EventScript_MaysHouseSign": "LittlerootTown_Text_ProfBirchsHouse",
		"LittlerootTown_EventScript_Twin": "LittlerootTown_Text_GoodLuckCatchingPokemon"
	}
	var result: String = world.texts.get(aliases.get(script, ""), world.events.get(script, ""))
	return result.replace("{PLAYER}", "BRENDAN").replace("{RIVAL}", "MAY").replace("{KUN}", "")
