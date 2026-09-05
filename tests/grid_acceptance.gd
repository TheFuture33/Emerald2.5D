extends SceneTree

const Grid = preload("res://scripts/map_data.gd")
var failures := 0

func check(condition: bool, detail: String) -> void:
	if not condition:
		push_error(detail)
		failures += 1

func _initialize() -> void:
	var grid = Grid.new()
	check(grid.maps.size() == 6, "Six source maps must load")
	for name in grid.maps:
		var record: Dictionary = grid.maps[name]
		var bytes := FileAccess.get_file_as_bytes("res://data/raw/" + name + ".bin")
		for i in record.cells.size():
			var cell := Vector2i(i % int(record.width), i / int(record.width))
			var source := int(bytes[i * 2]) | (int(bytes[i * 2 + 1]) << 8)
			check(grid.passable(name, cell) == (((source >> 10) & 3) == 0), "Collision differs from source: " + name)
		check(not grid.passable(name, Vector2i(-1, 0)), "Negative cell must be blocked")
		check(not grid.passable(name, Vector2i(int(record.width), 0)), "East border must be blocked")
		for warp in record.warps:
			var destination: Dictionary = grid.warp_destination(warp)
			var back: Dictionary = grid.warp_at(destination.map, destination.cell)
			check(back.dest_map == record.id, "Warp roundtrip points to wrong map")
	check(grid.can_step(Grid.TOWN, Vector2i(10, 10), Vector2i(10, 11)), "Open grass should be walkable")
	check(not grid.can_step(Grid.TOWN, Vector2i(10, 10), Vector2i(11, 11)), "Diagonal step must be rejected")
	check(not grid.can_step(Grid.TOWN, Vector2i(10, 10), Vector2i(10, 11), [Vector2i(10, 11)]), "NPC collision must block movement")
	check(not grid.can_step(Grid.TOWN, Vector2i(5, 9), Vector2i(4, 9), [Vector2i(4, 9)]), "Reserved NPC tile must be blocked")
	check(grid.can_step(Grid.TOWN, Vector2i(5, 9), Vector2i(5, 8)), "Door warp must allow entry despite source door collision bit")
	check(grid.text_for_script("LittlerootTown_EventScript_TownSign").begins_with("LITTLEROOT TOWN"), "Source sign dialogue missing")
	print("GRID_ACCEPTANCE: ", "PASS" if failures == 0 else "FAIL", " (source cells, bounds, actors, cardinal movement, warps, text)")
	quit(0 if failures == 0 else 1)
