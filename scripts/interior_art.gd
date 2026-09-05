extends RefCounted
## Source-anchored, entirely modeled cutaway interiors. No physics or actors.
const Grid = preload("res://scripts/map_data.gd")
const Art = preload("res://scripts/environment_art.gd")
const WOOD: Color = Color("aa8950")
const PALE: Color = Color("eee7ca")
const METAL: Color = Color("727e7a")

func build(parent: Node3D, map_name: String, record: Dictionary) -> void:
	var root: Node3D = Node3D.new()
	root.name = "ModeledInterior"
	parent.add_child(root)
	var lab: bool = map_name.ends_with("ProfessorBirchsLab")
	var upstairs: bool = map_name.ends_with("2F")
	var mirrored: bool = map_name.contains("MaysHouse")
	var floor_surface: SurfaceTool = _surface()
	var furniture: SurfaceTool = _surface()
	var walls: SurfaceTool = _surface()
	_floor(floor_surface, record, lab)
	_walls(walls, record, lab)
	if lab:
		_laboratory(furniture)
	elif upstairs:
		_bedroom(furniture, mirrored)
	else:
		_living_room(furniture, mirrored)
	for warp: Dictionary in record.warps:
		var cell: Vector2i = Vector2i(int(warp.x), int(warp.y))
		if cell.y < int(record.height) - 1:
			_stair(furniture, cell, upstairs)
		else:
			# Flat entry textile leaves source exits completely unobstructed.
			var p: Vector3 = Grid.position_for(cell)
			_box(furniture, p + Vector3(0, 0.009, 0), Vector3(0.97, 0.018, Grid.Z_SCALE * 0.90), Color("c87950") if not lab else Color("bb6861"))
			_box(furniture, p + Vector3(0, 0.022, 0), Vector3(0.83, 0.008, Grid.Z_SCALE * 0.77), Color("e6b974") if not lab else Color("d58a80"))
	Art._attach_mesh(root, floor_surface.commit(), Art._vertex_material(), "IndividualFloorboards" if not lab else "CeramicFloorTiles")
	Art._attach_mesh(root, furniture.commit(), Art._vertex_material(), "SourceAnchoredFurniture")
	Art._attach_mesh(root, walls.commit(), Art._vertex_material(), "NorthCutawayWalls")

func _surface() -> SurfaceTool:
	var result: SurfaceTool = SurfaceTool.new()
	result.begin(Mesh.PRIMITIVE_TRIANGLES)
	return result

func _floor(surface: SurfaceTool, record: Dictionary, lab: bool) -> void:
	var width: int = int(record.width)
	var height: int = int(record.height)
	for y: int in range(height):
		for x: int in range(width):
			var tile: int = int(record.cells[y * width + x]) & 1023
			if not lab and tile == 0x21f:
				continue # Source void in the notched ground-floor outline.
			var p: Vector3 = Grid.position_for(Vector2i(x, y))
			_box(surface, p + Vector3(0, -0.09, 0), Vector3(1.0, 0.15, Grid.Z_SCALE), Color("817b58") if not lab else Color("969d88"))
			if lab:
				for row: int in range(2):
					for col: int in range(2):
						var offset: Vector3 = Vector3((float(col) - 0.5) * 0.50, -0.01, (float(row) - 0.5) * Grid.Z_SCALE * 0.5)
						var color: Color = Color("c4c8ad").lightened(float((x * 3 + y * 7 + row + col) % 5) * 0.018)
						_top(surface, p + offset, Vector2(0.476, Grid.Z_SCALE * 0.5 - 0.024), color)
			else:
				for row: int in range(3):
					var offset: Vector3 = Vector3(0, -0.01, (float(row) - 1.0) * Grid.Z_SCALE / 3.0)
					var color: Color = Color("bcaa64").lerp(Color("d2bd75"), float((x * 13 + y * 7 + row * 5) % 9) / 8.0)
					_top(surface, p + offset, Vector2(0.989, Grid.Z_SCALE / 3.0 - 0.018), color)
					# Short fine grain strokes are modeled, not a texture.
					_top(surface, p + offset + Vector3(0.15, 0.001, 0.105), Vector2(0.43, 0.008), color.darkened(0.08))

func _walls(surface: SurfaceTool, record: Dictionary, lab: bool) -> void:
	var width: int = int(record.width)
	for x: int in range(width):
		var row: int = 0
		if not lab and (int(record.cells[x]) & 1023) == 0x21f:
			row = 1
		var p: Vector3 = Grid.position_for(Vector2i(x, row)) + Vector3(0, 0, -Grid.Z_SCALE * 0.49)
		_box(surface, p + Vector3(0, 0.72, 0), Vector3(1.002, 1.45, 0.17), Color("d8d8be") if lab else Color("e0dfbe"))
		_box(surface, p + Vector3(0, 0.19, 0.095), Vector3(1.002, 0.31, 0.055), Color("a3ac9b") if lab else Color("bebd9d"))
		_box(surface, p + Vector3(0, 1.38, 0.095), Vector3(1.005, 0.075, 0.095), PALE)
		_box(surface, p + Vector3(0, 0.045, 0.12), Vector3(1.005, 0.09, 0.075), Color("7b887a") if lab else Color("a29061"))
	# Low side edging preserves the dollhouse cutaway and all south exits.
	for side: float in [-0.5, float(width) - 0.5]:
		_box(surface, Vector3(side, 0.055, float(int(record.height) - 1) * Grid.Z_SCALE * 0.5), Vector3(0.08, 0.11, float(record.height) * Grid.Z_SCALE), Color("a8a688"))

func _living_room(surface: SurfaceTool, mirrored: bool) -> void:
	var flip: float = -1.0 if mirrored else 1.0
	var origin: float = 10.0 if mirrored else 0.0
	# Every raised kitchen volume lies in the blocked two-row kitchen footprint.
	var fridge_x: float = origin
	var center_z: float = Grid.Z_SCALE * 1.52
	_box(surface, Vector3(fridge_x, 0.70, center_z), Vector3(0.83, 1.40, Grid.Z_SCALE * 1.84), Color("afb5a7"))
	_box(surface, Vector3(fridge_x, 0.73, center_z + Grid.Z_SCALE * 0.93), Vector3(0.80, 1.32, 0.055), Color("d3d8c6"))
	_box(surface, Vector3(fridge_x, 1.12, center_z + Grid.Z_SCALE * 0.965), Vector3(0.81, 0.035, 0.035), Color("8a9389"))
	_box(surface, Vector3(fridge_x - flip * 0.27, 0.62, center_z + Grid.Z_SCALE * 0.98), Vector3(0.05, 0.22, 0.055), METAL)
	var sink_x: float = origin + flip * 1.5
	_cabinet(surface, Vector3(sink_x, 0, center_z), Vector2(1.82, Grid.Z_SCALE * 1.84), false)
	_box(surface, Vector3(sink_x - flip * 0.35, 0.82, center_z + 0.35), Vector3(0.65, 0.045, 0.65), METAL)
	_box(surface, Vector3(sink_x - flip * 0.35, 0.846, center_z + 0.35), Vector3(0.49, 0.012, 0.49), Color("425e61"))
	_cylinder(surface, Vector3(sink_x - flip * 0.35, 0.94, center_z - 0.05), 0.025, 0.025, 0.27, Color("b8c7bc"))
	_box(surface, Vector3(sink_x - flip * 0.35, 1.07, center_z + 0.045), Vector3(0.05, 0.04, 0.23), Color("bccbc4"))
	_cylinder(surface, Vector3(sink_x + flip * 0.48, 0.834, center_z + 0.33), 0.21, 0.21, 0.04, PALE)
	var cupboard_x: float = origin + flip * 3.5
	_cabinet(surface, Vector3(cupboard_x, 0, center_z), Vector2(1.80, Grid.Z_SCALE * 1.84), false)
	_box(surface, Vector3(cupboard_x, 1.18, center_z - 0.44), Vector3(1.79, 0.88, 0.45), WOOD)
	for side: float in [-1.0, 1.0]:
		_box(surface, Vector3(cupboard_x + side * 0.42, 1.2, center_z - 0.195), Vector3(0.71, 0.58, 0.06), Color("93b9bd"))
		_box(surface, Vector3(cupboard_x + side * 0.42, 1.2, center_z - 0.151), Vector3(0.035, 0.59, 0.025), PALE)
	# Freestanding TV and its two-cell stand at exact source blockers.
	var tv_x: float = 6.0 if mirrored else 4.0
	_tv(surface, Grid.position_for(Vector2i(int(tv_x), 4)), 0.89)
	var stand_x: float = 7.5 if mirrored else 2.5
	_cabinet(surface, Vector3(stand_x, 0, 4.0 * Grid.Z_SCALE), Vector2(1.82, Grid.Z_SCALE * 0.84), true)
	var table_x: float = 6.5 if mirrored else 3.5
	var rug_x: float = 6.5 if mirrored else 3.5
	_rug(surface, Vector3(rug_x, 0.007, 6.5 * Grid.Z_SCALE), Vector2(5.6, Grid.Z_SCALE * 3.77), Color("6696b4") if not mirrored else Color("b49bba"))
	_table(surface, Vector3(table_x, 0, 6.5 * Grid.Z_SCALE), Vector2(1.82, Grid.Z_SCALE * 1.82), Color("c999b6"))
	# Source chairs are passable: keep their cushions as flat embroidered seat motifs.
	for side: float in [-1.0, 1.0]:
		for row: int in [6, 7]:
			_box(surface, Vector3(table_x + side * 1.48, 0.032, float(row) * Grid.Z_SCALE), Vector3(0.59, 0.025, 0.63), Color("9bc875"))
	for x: int in ([4, 5, 9] if mirrored else [2, 5, 6]):
		_window(surface, Vector3(float(x), 0.90, -Grid.Z_SCALE * 0.49 + 0.13))

func _bedroom(surface: SurfaceTool, mirrored: bool) -> void:
	var desk_x: float = 7.5 if mirrored else 0.5
	_cabinet(surface, Vector3(desk_x, 0, Grid.Z_SCALE), Vector2(1.83, Grid.Z_SCALE * 0.83), true)
	_computer(surface, Vector3(8.0 if mirrored else 0.0, 0.80, Grid.Z_SCALE - 0.12), 0.72)
	_book_stack(surface, Vector3(7.0 if mirrored else 1.0, 0.81, Grid.Z_SCALE + 0.12), 3)
	_tv(surface, Grid.position_for(Vector2i(4, 1)), 0.83)
	var chest_x: float = 5.0 if mirrored else 3.0
	_cabinet(surface, Grid.position_for(Vector2i(int(chest_x), 1)), Vector2(0.70, Grid.Z_SCALE * 0.70), true)
	_box(surface, Vector3(chest_x, 0.90, Grid.Z_SCALE), Vector3(0.54, 0.22, 0.51), Color("767ba8"))
	var bed_x: float = 7.0 if mirrored else 1.0
	var bed: Vector3 = Grid.position_for(Vector2i(int(bed_x), 5))
	_box(surface, bed + Vector3(0, 0.20, 0), Vector3(0.89, 0.31, Grid.Z_SCALE * 0.88), Color("887853"))
	_box(surface, bed + Vector3(0, 0.43, 0), Vector3(0.85, 0.22, Grid.Z_SCALE * 0.85), Color("e5e7d8"))
	_box(surface, bed + Vector3(0, 0.59, -0.44), Vector3(0.91, 0.60, 0.10), Color("82919a"))
	_box(surface, bed + Vector3(0, 0.563, -0.26), Vector3(0.63, 0.10, 0.35), Color("f6f0da"))
	_box(surface, bed + Vector3(0, 0.556, 0.18), Vector3(0.86, 0.06, 0.61), Color("d5b3c8") if mirrored else Color("bfcde0"))
	_box(surface, bed + Vector3(0, 0.59, -0.075), Vector3(0.87, 0.025, 0.12), Color("f1c36d"))
	_box(surface, bed + Vector3(0, 0.29, 0.57), Vector3(0.92, 0.42, 0.08), Color("8a939b"))
	_rug(surface, Vector3(2.5 if mirrored else 5.5, 0.007, 4.5 * Grid.Z_SCALE), Vector2(3.70, Grid.Z_SCALE * 3.73), Color("bb94b7") if mirrored else Color("6e99bc"))
	var frame_x: float = 6.0 if mirrored else 2.0
	_box(surface, Vector3(frame_x, 0.99, -Grid.Z_SCALE * 0.49 + 0.15), Vector3(0.61, 0.47, 0.07), Color("79939a"))
	_box(surface, Vector3(frame_x, 0.99, -Grid.Z_SCALE * 0.49 + 0.195), Vector3(0.48, 0.33, 0.025), Color("eee7bd"))
	_box(surface, Vector3(frame_x + 0.06, 1.0, -Grid.Z_SCALE * 0.49 + 0.216), Vector3(0.24, 0.10, 0.01), Color("8db9bc"))
	# Clock on the north wall, in the source clock column.
	var clock_x: float = 3.0 if mirrored else 5.0
	_disc(surface, Vector3(clock_x, 1.0, -Grid.Z_SCALE * 0.49 + 0.15), 0.25, Color("727f86"))
	_disc(surface, Vector3(clock_x, 1.0, -Grid.Z_SCALE * 0.49 + 0.17), 0.205, PALE)
	_box(surface, Vector3(clock_x, 1.075, -Grid.Z_SCALE * 0.49 + 0.195), Vector3(0.025, 0.16, 0.02), Color("6c7279"))
	_box(surface, Vector3(clock_x + 0.058, 1.0, -Grid.Z_SCALE * 0.49 + 0.195), Vector3(0.13, 0.025, 0.02), Color("6c7279"))

func _laboratory(surface: SurfaceTool) -> void:
	_bookshelf(surface, Vector3(0.5, 0, Grid.Z_SCALE), Vector2(1.83, Grid.Z_SCALE * 0.86))
	for center_x: float in [0.5, 2.5]:
		_bookshelf(surface, Vector3(center_x, 0, 6.5 * Grid.Z_SCALE), Vector2(1.83, Grid.Z_SCALE * 1.83))
	for center_x: float in [3.5, 6.5, 8.5]:
		_cabinet(surface, Vector3(center_x, 0, Grid.Z_SCALE), Vector2(1.83, Grid.Z_SCALE * 0.85), false)
	_computer(surface, Vector3(3.7, 0.82, Grid.Z_SCALE - 0.08), 0.81)
	_box(surface, Vector3(3.05, 1.08, Grid.Z_SCALE - 0.10), Vector3(0.25, 0.50, 0.47), Color("b7bbae"))
	_book_stack(surface, Vector3(7.05, 0.83, Grid.Z_SCALE), 3)
	_book_stack(surface, Vector3(8.65, 0.83, Grid.Z_SCALE), 4)
	for x: int in [6, 7, 8]:
		_box(surface, Vector3(float(x) + 0.12, 1.02, -Grid.Z_SCALE * 0.49 + 0.15), Vector3(0.28, 0.37, 0.03), Color("eaf0d9"))
		for line: int in range(3):
			_box(surface, Vector3(float(x) + 0.12, 1.10 - float(line) * 0.075, -Grid.Z_SCALE * 0.49 + 0.176), Vector3(0.16, 0.019, 0.015), Color("a3c5b4"))
	_crate(surface, Grid.position_for(Vector2i(0, 3)), Vector2(0.87, Grid.Z_SCALE * 0.87), 0.73)
	for cell: Vector2i in [Vector2i(9, 4), Vector2i(10, 4), Vector2i(12, 11)]:
		_crate(surface, Grid.position_for(cell), Vector2(0.87, Grid.Z_SCALE * 0.85), 0.72 if cell.x == 9 else 0.94)
	for cell: Vector2i in [Vector2i(11, 2), Vector2i(12, 2), Vector2i(12, 3), Vector2i(0, 10), Vector2i(0, 11)]:
		_book_stack(surface, Grid.position_for(cell) + Vector3(0, 0.03, 0), 5)
	for cell: Vector2i in [Vector2i(2, 2), Vector2i(12, 9), Vector2i(3, 12)]:
		_plant(surface, Grid.position_for(cell))
	# Two side workstations follow three blocked cells each; their work faces point inward.
	for x: int in [1, 11]:
		var p: Vector3 = Grid.position_for(Vector2i(x, 10))
		_cabinet(surface, p, Vector2(0.84, Grid.Z_SCALE * 2.82), false)
		_computer(surface, p + Vector3(0, 0.82, -Grid.Z_SCALE * 0.80), 0.68)
		_cylinder(surface, p + Vector3(0, 0.846, Grid.Z_SCALE * 0.78), 0.20, 0.20, 0.045, PALE)
	# The recovery machine is contained in source cells (10,6)..(11,7).
	var machine: Vector3 = Vector3(10.5, 0, 6.5 * Grid.Z_SCALE)
	_cylinder(surface, machine + Vector3(0, 0.23, 0), 0.85, 0.89, 0.46, Color("68736f"), 8)
	_cylinder(surface, machine + Vector3(0, 0.50, 0), 0.90, 0.83, 0.16, Color("cdd2c3"), 8)
	_cylinder(surface, machine + Vector3(0, 0.68, 0), 0.72, 0.69, 0.30, Color("8a9590"), 12)
	_cylinder(surface, machine + Vector3(0, 0.90, 0), 0.78, 0.67, 0.16, Color("e2e4d5"), 12)
	_cylinder(surface, machine + Vector3(0, 1.025, 0), 0.59, 0.48, 0.17, Color("c86352"), 16)
	_cylinder(surface, machine + Vector3(0, 1.12, 0), 0.48, 0.34, 0.06, Color("e67e62"), 16)
	_box(surface, machine + Vector3(-0.08, 1.163, -0.11), Vector3(0.20, 0.017, 0.16), Color("f2c9a6"))
	_box(surface, machine + Vector3(0, 0.45, 0.88), Vector3(0.75, 0.21, 0.055), Color("394f53"))
	for i: int in range(6):
		_box(surface, machine + Vector3(-0.29 + float(i) * 0.115, 0.45, 0.914), Vector3(0.065, 0.08, 0.017), Color("b2dfc8"))
	_cabinet(surface, Grid.position_for(Vector2i(12, 7)), Vector2(0.80, Grid.Z_SCALE * 0.83), true)
	_computer(surface, Grid.position_for(Vector2i(12, 7)) + Vector3(0, 0.82, 0), 0.61)
	for cell: Vector2i in [Vector2i(4, 3), Vector2i(2, 10), Vector2i(10, 10)]:
		# Passable source chairs are represented by low seat textiles, not collision props.
		_box(surface, Grid.position_for(cell) + Vector3(0, 0.022, 0), Vector3(0.65, 0.03, 0.75), Color("7ebd67"))

func _stair(surface: SurfaceTool, cell: Vector2i, upstairs: bool) -> void:
	var p: Vector3 = Grid.position_for(cell)
	_box(surface, p + Vector3(0, 0.004, 0), Vector3(0.97, 0.015, Grid.Z_SCALE * 0.97), Color("514f43"))
	for step: int in range(5):
		var height: float = 0.025 + float(4 - step if upstairs else step) * 0.009
		_box(surface, p + Vector3(0, height, (float(step) - 2.0) * 0.22), Vector3(0.86, 0.025, 0.205), Color("b2a363"))
	for side: float in [-1.0, 1.0]:
		_box(surface, p + Vector3(side * 0.59, 0.56, -0.38), Vector3(0.14, 1.12, 0.16), Color("a69656"))
	_box(surface, p + Vector3(0, 1.13, -0.38), Vector3(1.30, 0.11, 0.16), Color("c6b778"))

func _cabinet(surface: SurfaceTool, p: Vector3, size: Vector2, pale: bool) -> void:
	var color: Color = Color("b5b6a4") if pale else WOOD
	_box(surface, p + Vector3(0, 0.38, 0), Vector3(size.x, 0.71, size.y), color)
	_box(surface, p + Vector3(0, 0.78, 0), Vector3(size.x + 0.035, 0.10, size.y + 0.035), PALE if pale else Color("d9c384"))
	_box(surface, p + Vector3(0, 0.065, size.y * 0.5 + 0.01), Vector3(size.x * 0.92, 0.11, 0.025), color.darkened(0.22))
	for side: float in [-1.0, 1.0]:
		_box(surface, p + Vector3(side * size.x * 0.25, 0.43, size.y * 0.5 + 0.017), Vector3(size.x * 0.43, 0.51, 0.025), color.lightened(0.11))
		_box(surface, p + Vector3(side * size.x * 0.11, 0.54, size.y * 0.5 + 0.045), Vector3(0.095, 0.035, 0.035), Color("6f796d"))

func _table(surface: SurfaceTool, p: Vector3, size: Vector2, cloth: Color) -> void:
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			_box(surface, p + Vector3(x * size.x * 0.38, 0.34, z * size.y * 0.40), Vector3(0.12, 0.68, 0.12), Color("917c4d"))
	_box(surface, p + Vector3(0, 0.70, 0), Vector3(size.x, 0.13, size.y), Color("baa56a"))
	_box(surface, p + Vector3(0, 0.778, 0), Vector3(size.x * 0.84, 0.028, size.y * 0.91), Color("eee0d8"))
	_box(surface, p + Vector3(0, 0.80, 0), Vector3(size.x * 0.77, 0.019, size.y * 0.85), cloth)
	_cylinder(surface, p + Vector3(0, 0.837, 0), 0.20, 0.20, 0.04, PALE)
	_cylinder(surface, p + Vector3(0, 0.91, 0), 0.08, 0.065, 0.14, Color("93ac82"))

func _tv(surface: SurfaceTool, p: Vector3, width: float) -> void:
	_cabinet(surface, p, Vector2(width, Grid.Z_SCALE * 0.76), true)
	_box(surface, p + Vector3(0, 1.11, -0.12), Vector3(width * 0.96, 0.58, 0.55), Color("737b78"))
	_box(surface, p + Vector3(0, 1.12, 0.169), Vector3(width * 0.76, 0.41, 0.035), Color("365b60"))
	_box(surface, p + Vector3(-width * 0.14, 1.20, 0.191), Vector3(width * 0.31, 0.12, 0.009), Color("9ac4bb"))
	_box(surface, p + Vector3(width * 0.31, 0.86, 0.16), Vector3(0.052, 0.031, 0.03), Color("d6c178"))

func _computer(surface: SurfaceTool, p: Vector3, width: float) -> void:
	_box(surface, p + Vector3(0, 0.08, 0.02), Vector3(width * 0.85, 0.10, 0.53), Color("808a81"))
	_box(surface, p + Vector3(0, 0.36, -0.10), Vector3(width, 0.48, 0.47), Color("b9c0b2"))
	_box(surface, p + Vector3(0, 0.36, 0.146), Vector3(width * 0.77, 0.33, 0.025), Color("395b65"))
	_box(surface, p + Vector3(-width * 0.12, 0.40, 0.165), Vector3(width * 0.38, 0.12, 0.018), Color("85bec1"))
	_box(surface, p + Vector3(0, 0.035, 0.43), Vector3(width * 0.91, 0.048, 0.22), Color("d3d6c5"))
	for row: int in range(2):
		for col: int in range(5):
			_box(surface, p + Vector3((float(col) - 2.0) * width * 0.135, 0.064, 0.38 + float(row) * 0.085), Vector3(width * 0.10, 0.016, 0.05), Color("88978f"))

func _bookshelf(surface: SurfaceTool, p: Vector3, size: Vector2) -> void:
	_box(surface, p + Vector3(0, 0.76, 0), Vector3(size.x, 1.49, size.y), Color("77837c"))
	_box(surface, p + Vector3(0, 1.54, 0), Vector3(size.x + 0.035, 0.09, size.y + 0.025), Color("e1e0cd"))
	for row: int in range(3):
		var y: float = 0.30 + float(row) * 0.43
		_box(surface, p + Vector3(0, y - 0.14, size.y * 0.5 + 0.012), Vector3(size.x * 0.91, 0.05, 0.06), Color("cad0bb"))
		for book: int in range(9):
			var color: Color = [Color("7babc3"), Color("cf977a"), Color("abbd73"), Color("8d81a8"), Color("d6c799")][(book + row * 2) % 5]
			var height: float = 0.22 + float((book * 3 + row) % 4) * 0.025
			_box(surface, p + Vector3((float(book) - 4.0) * size.x * 0.096, y + height * 0.12, size.y * 0.5 + 0.018), Vector3(size.x * 0.074, height, 0.075), color)

func _book_stack(surface: SurfaceTool, p: Vector3, count: int) -> void:
	for i: int in range(count):
		var color: Color = [Color("7786ad"), Color("d0b47e"), Color("b7776d"), Color("85a09a")][i % 4]
		var offset: Vector3 = Vector3(0.025 * float(i % 2), float(i) * 0.09, 0)
		_box(surface, p + offset + Vector3(0, 0.035, 0), Vector3(0.55, 0.07, 0.64), Color("dcd7bd"))
		_box(surface, p + offset + Vector3(0, 0.077, 0), Vector3(0.59, 0.022, 0.67), color)

func _crate(surface: SurfaceTool, p: Vector3, size: Vector2, height: float) -> void:
	_box(surface, p + Vector3(0, height * 0.5, 0), Vector3(size.x, height, size.y), Color("b6a650"))
	_box(surface, p + Vector3(0, height + 0.018, 0), Vector3(size.x + 0.022, 0.07, size.y + 0.022), Color("d6c567"))
	for x: float in [-1.0, 1.0]:
		_box(surface, p + Vector3(x * size.x * 0.30, height * 0.50, size.y * 0.5 + 0.02), Vector3(0.065, height, 0.045), Color("837f43"))
	_box(surface, p + Vector3(0, height * 0.46, size.y * 0.5 + 0.035), Vector3(size.x, 0.065, 0.038), Color("887f43"))

func _plant(surface: SurfaceTool, p: Vector3) -> void:
	_cylinder(surface, p + Vector3(0, 0.19, 0), 0.19, 0.26, 0.36, Color("b59664"), 10)
	_cylinder(surface, p + Vector3(0, 0.38, 0), 0.29, 0.29, 0.09, Color("cbb17a"), 10)
	_cylinder(surface, p + Vector3(0, 0.426, 0), 0.245, 0.245, 0.012, Color("655943"), 10)
	for i: int in range(12):
		var angle: float = float(i) * TAU / 12.0
		var axis: Vector3 = Vector3(cos(angle), 0, sin(angle))
		var side: Vector3 = Vector3(-sin(angle), 0, cos(angle)) * 0.095
		var start: Vector3 = p + Vector3(0, 0.41, 0)
		var mid: Vector3 = p + axis * 0.17 + Vector3(0, 0.76 + float(i % 3) * 0.08, 0)
		var tip: Vector3 = p + axis * 0.39 + Vector3(0, 0.60 + float(i % 3) * 0.11, 0)
		Art._triangle(surface, start, mid - side, mid, Color("4d905b"))
		Art._triangle(surface, start, mid, mid + side, Color("82b466"))
		Art._triangle(surface, mid - side, tip, mid, Color("609e55"))
		Art._triangle(surface, mid, tip, mid + side, Color("a0bd68"))

func _rug(surface: SurfaceTool, p: Vector3, size: Vector2, color: Color) -> void:
	_box(surface, p, Vector3(size.x, 0.018, size.y), color.darkened(0.14))
	_box(surface, p + Vector3(0, 0.012, 0), Vector3(size.x - 0.09, 0.013, size.y - 0.09), color.lightened(0.35))
	_box(surface, p + Vector3(0, 0.021, 0), Vector3(size.x - 0.24, 0.009, size.y - 0.24), color)
	for side: float in [-1.0, 1.0]:
		_box(surface, p + Vector3(side * (size.x * 0.5 - 0.18), 0.028, 0), Vector3(0.025, 0.006, size.y - 0.35), color.lightened(0.23))

func _window(surface: SurfaceTool, p: Vector3) -> void:
	_box(surface, p, Vector3(0.89, 0.60, 0.095), Color("879da5"))
	_box(surface, p + Vector3(0, 0, 0.057), Vector3(0.72, 0.45, 0.025), Color("8dc6d3"))
	_box(surface, p + Vector3(-0.17, 0.05, 0.078), Vector3(0.17, 0.29, 0.011), Color("c2e9de"))
	_box(surface, p + Vector3(0, 0, 0.089), Vector3(0.045, 0.49, 0.025), PALE)
	_box(surface, p + Vector3(0, -0.33, 0.075), Vector3(1.01, 0.085, 0.24), PALE)

func _disc(surface: SurfaceTool, center: Vector3, radius: float, color: Color) -> void:
	for i: int in range(20):
		var a: float = float(i) * TAU / 20.0
		var b: float = float(i + 1) * TAU / 20.0
		Art._triangle(surface, center, center + Vector3(cos(a), sin(a), 0) * radius, center + Vector3(cos(b), sin(b), 0) * radius, color)

func _cylinder(surface: SurfaceTool, p: Vector3, bottom: float, top: float, height: float, color: Color, sides: int = 12) -> void:
	Art._taper_segment(surface, p - Vector3(0, height * 0.5, 0), p + Vector3(0, height * 0.5, 0), bottom, top, color, sides)

func _top(surface: SurfaceTool, p: Vector3, size: Vector2, color: Color) -> void:
	var a: Vector3 = p + Vector3(-size.x, 0, -size.y) * 0.5
	var b: Vector3 = p + Vector3(-size.x, 0, size.y) * 0.5
	var c: Vector3 = p + Vector3(size.x, 0, size.y) * 0.5
	var d: Vector3 = p + Vector3(size.x, 0, -size.y) * 0.5
	Art._quad(surface, a, b, c, d, color)

func _box(surface: SurfaceTool, p: Vector3, size: Vector3, color: Color) -> void:
	var h: Vector3 = size * 0.5
	var a: Vector3 = p + Vector3(-h.x, -h.y, -h.z)
	var b: Vector3 = p + Vector3(h.x, -h.y, -h.z)
	var c: Vector3 = p + Vector3(h.x, -h.y, h.z)
	var d: Vector3 = p + Vector3(-h.x, -h.y, h.z)
	var e: Vector3 = p + Vector3(-h.x, h.y, -h.z)
	var f: Vector3 = p + Vector3(h.x, h.y, -h.z)
	var g: Vector3 = p + Vector3(h.x, h.y, h.z)
	var k: Vector3 = p + Vector3(-h.x, h.y, h.z)
	Art._quad(surface, e, k, g, f, color)
	Art._quad(surface, d, c, g, k, color)
	Art._quad(surface, b, a, e, f, color)
	Art._quad(surface, a, d, k, e, color)
	Art._quad(surface, c, b, f, g, color)
	Art._quad(surface, a, b, c, d, color)
