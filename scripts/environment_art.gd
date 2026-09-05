extends RefCounted
## Original, reusable environment geometry. Positions supplied by the map are world positions.
## Factories add one Node3D to parent and never create physics or gameplay nodes.

static var _materials: Dictionary = {}
static var _meshes: Dictionary = {}

static func build_house(parent: Node3D, door_cell: Vector3, mirrored: bool) -> Node3D:
	var root: Node3D = _root(parent, door_cell, "MayHome" if mirrored else "BrendanHome")
	var center_x: float = 1.0 if mirrored else -1.0
	var cream: Color = Color("f0e4c2")
	var wood: Color = Color("796043")
	_box(root, Vector3(center_x, 0.74, -1.30), Vector3(4.70, 1.48, 3.0), cream)
	_box(root, Vector3(center_x, 0.10, -1.30), Vector3(4.78, 0.20, 3.06), Color("9c987e"))
	_box(root, Vector3(center_x, 1.38, 0.23), Vector3(4.76, 0.17, 0.10), Color("fff0cc"))
	for side: float in [-1.0, 1.0]:
		_box(root, Vector3(center_x + side * 2.28, 0.80, 0.24), Vector3(0.13, 1.24, 0.11), Color("c0a57c"))
		_box(root, Vector3(center_x + side * 2.36, 0.80, -1.28), Vector3(0.055, 0.09, 2.92), Color("d8c59e"))
	_roof(root, center_x, -1.30, 5.12, 3.42, 1.48, 1.03, Color("bc8440"), Color("754b29"))
	# Pale horizontal fascia inset into the front slope, as in the source silhouette.
	var fascia: MeshInstance3D = _box(root, Vector3(center_x, 1.82, -0.09), Vector3(4.96, 0.095, 0.095), Color("f6ddb0"))
	fascia.rotation.x = -0.54
	_door(root, Vector3(0.0, 0.0, 0.27), false)
	var window_x: float = center_x + (0.94 if mirrored else -0.94)
	_window(root, Vector3(window_x, 0.86, 0.275), 0.88, 0.66, wood)
	# Under-eave beam ends give a readable crafted silhouette without clutter.
	for i: int in range(10):
		_box(root, Vector3(center_x - 2.22 + float(i) * 0.493, 1.435, 0.29), Vector3(0.075, 0.12, 0.25), wood)
	return root

static func build_lab(parent: Node3D, door_cell: Vector3) -> Node3D:
	var root: Node3D = _root(parent, door_cell, "BirchLaboratory")
	var center_x: float = -1.0
	_box(root, Vector3(center_x, 0.825, -1.30), Vector3(6.70, 1.65, 3.0), Color("e6e4cd"))
	_box(root, Vector3(center_x, 0.105, -1.30), Vector3(6.78, 0.21, 3.06), Color("929c92"))
	_box(root, Vector3(center_x, 1.53, 0.255), Vector3(6.76, 0.16, 0.14), Color("657774"))
	for side: float in [-1.0, 1.0]:
		_box(root, Vector3(center_x + side * 3.28, 0.86, 0.245), Vector3(0.13, 1.37, 0.13), Color("84908a"))
	_roof(root, center_x, -1.30, 7.12, 3.42, 1.65, 0.88, Color("628c70"), Color("385c52"))
	_window(root, Vector3(-2.98, 0.97, 0.275), 1.04, 0.77, Color("5b716b"))
	_window(root, Vector3(-1.71, 0.97, 0.275), 1.04, 0.77, Color("5b716b"))
	_door(root, Vector3(0.0, 0.0, 0.27), true)
	_box(root, Vector3(1.15, 1.0, 0.27), Vector3(0.50, 0.33, 0.07), Color("688c74"))
	_box(root, Vector3(1.15, 1.0, 0.315), Vector3(0.35, 0.035, 0.025), Color("d3dfbc"))
	_box(root, Vector3(1.15, 0.92, 0.315), Vector3(0.22, 0.025, 0.025), Color("d3dfbc"))
	# Large roof ventilator: inset shaft, flared rim, dark throat and weather cap.
	_cylinder(root, Vector3(-3.16, 2.60, -1.64), 0.30, 0.28, 0.80, Color("b8c4b7"), 16)
	_cylinder(root, Vector3(-3.16, 2.97, -1.64), 0.37, 0.35, 0.12, Color("d9ddca"), 20)
	_cylinder(root, Vector3(-3.16, 3.04, -1.64), 0.295, 0.295, 0.018, Color("3e5651"), 20)
	for i: int in range(4):
		var angle: float = float(i) * TAU / 4.0
		_cylinder(root, Vector3(-3.16 + cos(angle) * 0.24, 3.13, -1.64 + sin(angle) * 0.24), 0.025, 0.025, 0.20, Color("7d9387"), 6)
	_cylinder(root, Vector3(-3.16, 3.25, -1.64), 0.42, 0.32, 0.12, Color("bac9b8"), 20)
	return root

static func build_tree(parent: Node3D, position: Vector3, seed_value: int) -> Node3D:
	var root: Node3D = _root(parent, position, "BroadleafTree")
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value
	var height_scale: float = rng.randf_range(0.94, 1.06)
	root.scale = Vector3(1.0, height_scale, 1.0)
	root.rotation.y = rng.randf_range(-0.14, 0.14)
	var bark: SurfaceTool = SurfaceTool.new()
	bark.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bark_color: Color = Color("79664a")
	_taper_segment(bark, Vector3(0, 0, 0), Vector3(0.035, 0.72, -0.02), 0.16, 0.105, bark_color, 9)
	_taper_segment(bark, Vector3(0.035, 0.72, -0.02), Vector3(-0.055, 1.65, 0.045), 0.105, 0.037, bark_color.lightened(0.06), 8)
	for i: int in range(5):
		var angle: float = float(i) * TAU / 5.0 + 0.35
		_taper_segment(bark, Vector3(cos(angle) * 0.31, 0.025, sin(angle) * 0.28), Vector3(0.0, 0.32, 0.0), 0.025, 0.11, bark_color, 6)
	var cloud_surface: SurfaceTool = SurfaceTool.new()
	cloud_surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var centers: Array[Vector3] = []
	var scales: Array[Vector3] = []
	# Alternating overlapping whorls create broad, irregular layers rather than a cone.
	for layer: int in range(3):
		var count: int = 5 if layer < 2 else 3
		for i: int in range(count):
			var angle: float = float(i) * TAU / float(count) + float(layer) * 0.83
			var radius: float = 0.48 if layer == 0 else (0.45 if layer == 1 else 0.22)
			var center: Vector3 = Vector3(cos(angle) * radius, 1.60 + float(layer) * 0.40 + rng.randf_range(-0.07, 0.07), sin(angle) * radius)
			var cloud_scale: Vector3 = Vector3(rng.randf_range(0.48, 0.58), rng.randf_range(0.32, 0.41), rng.randf_range(0.43, 0.53))
			centers.append(center)
			scales.append(cloud_scale)
			_taper_segment(bark, Vector3(0.0, 0.78 + float(layer) * 0.34, 0.0), center, 0.052 - float(layer) * 0.01, 0.012, bark_color, 6)
			_foliage_cloud(cloud_surface, center, cloud_scale * 0.84, Color("36784b").lightened(float(layer) * 0.045), float(i) + float(layer) * 2.1)
	_attach_mesh(root, bark.commit(), _vertex_material(), "BranchNetwork")
	_attach_mesh(root, cloud_surface.commit(), _vertex_material(), "CanopyInterior")
	var leaves: MultiMesh = MultiMesh.new()
	leaves.transform_format = MultiMesh.TRANSFORM_3D
	leaves.use_colors = true
	leaves.mesh = _leaf_mesh()
	leaves.instance_count = 1170
	for i: int in range(leaves.instance_count):
		var cluster: int = i % centers.size()
		var direction: Vector3 = Vector3(rng.randf_range(-1.0, 1.0), rng.randf_range(-0.80, 1.0), rng.randf_range(-1.0, 1.0)).normalized()
		var shell: float = rng.randf_range(0.72, 1.06)
		var leaf_position: Vector3 = centers[cluster] + direction * scales[cluster] * shell
		var leaf_basis: Basis = Basis.from_euler(Vector3(rng.randf_range(-1.2, 1.2), rng.randf_range(0.0, TAU), rng.randf_range(-PI, PI)))
		leaf_basis = Basis(leaf_basis.x * rng.randf_range(0.12, 0.19), leaf_basis.y * rng.randf_range(0.22, 0.34), leaf_basis.z * rng.randf_range(0.12, 0.19))
		leaves.set_instance_transform(i, Transform3D(leaf_basis, leaf_position))
		var green: Color = Color("4f9755").lerp(Color("a5bc60"), rng.randf_range(0.0, 0.48))
		if direction.y < -0.15:
			green = green.darkened(0.14)
		leaves.set_instance_color(i, green)
	var leaf_node: MultiMeshInstance3D = MultiMeshInstance3D.new()
	leaf_node.name = "ModeledLeaves1170"
	leaf_node.multimesh = leaves
	leaf_node.material_override = _vertex_material()
	root.add_child(leaf_node)
	return root

static func build_flower(parent: Node3D, position: Vector3, seed_value: int) -> Node3D:
	var root: Node3D = _root(parent, position, "Wildflowers")
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value
	var surface: SurfaceTool = SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for bloom: int in range(3):
		var stem_position: Vector3 = Vector3(rng.randf_range(-0.18, 0.18), 0.0, rng.randf_range(-0.17, 0.17))
		var stem_height: float = rng.randf_range(0.17, 0.28)
		var tip: Vector3 = stem_position + Vector3(0.025, stem_height, 0.0)
		_taper_segment(surface, stem_position, tip, 0.012, 0.008, Color("4d7d42"), 5)
		for side: float in [-1.0, 1.0]:
			var p: Vector3 = stem_position + Vector3(0.0, stem_height * 0.45, 0.0)
			_triangle(surface, p, p + Vector3(side * 0.09, 0.045, 0.045), p + Vector3(side * 0.15, 0.08, 0.0), Color("60984c"))
			_triangle(surface, p, p + Vector3(side * 0.15, 0.08, 0.0), p + Vector3(side * 0.09, 0.025, -0.035), Color("427b43"))
		var petal_color: Color = Color("ec9e78") if seed_value % 2 == 0 else Color("e69ca9")
		for petal: int in range(5):
			var angle: float = float(petal) * TAU / 5.0 + float(bloom)
			var outward: Vector3 = Vector3(cos(angle), 0.0, sin(angle))
			var tangent: Vector3 = Vector3(-sin(angle), 0.0, cos(angle))
			var mid: Vector3 = tip + outward * 0.063 + Vector3(0.0, 0.035, 0.0)
			var end: Vector3 = tip + outward * 0.105 + Vector3(0.0, 0.021, 0.0)
			_triangle(surface, tip, mid - tangent * 0.039, mid + Vector3(0.0, -0.01, 0.0), petal_color)
			_triangle(surface, tip, mid + Vector3(0.0, -0.01, 0.0), mid + tangent * 0.039, petal_color.lightened(0.10))
			_triangle(surface, mid - tangent * 0.039, end, mid + Vector3(0.0, -0.01, 0.0), petal_color.lightened(0.13))
			_triangle(surface, end, mid + tangent * 0.039, mid + Vector3(0.0, -0.01, 0.0), petal_color)
		_taper_segment(surface, tip, tip + Vector3(0.0, 0.036, 0.0), 0.026, 0.032, Color("f5d46f"), 7)
	_attach_mesh(root, surface.commit(), _vertex_material(), "StemsLeavesAndPetals")
	return root

static func build_sign(parent: Node3D, position: Vector3) -> Node3D:
	var root: Node3D = _root(parent, position, "TownSign")
	_box(root, Vector3(0.0, 0.26, 0.0), Vector3(0.10, 0.52, 0.11), Color("7f7054"))
	# A chamfered board with gently arched top, modeled front/back thickness.
	var surface: SurfaceTool = SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var outline: Array[Vector2] = [Vector2(-0.34, 0.40), Vector2(-0.34, 0.66), Vector2(-0.28, 0.73), Vector2(0.0, 0.76), Vector2(0.28, 0.73), Vector2(0.34, 0.66), Vector2(0.34, 0.40), Vector2(0.27, 0.36), Vector2(-0.27, 0.36)]
	for i: int in range(outline.size()):
		var a: Vector2 = outline[i]
		var b: Vector2 = outline[(i + 1) % outline.size()]
		_triangle(surface, Vector3(0.0, 0.55, 0.075), Vector3(b.x, b.y, 0.075), Vector3(a.x, a.y, 0.075), Color("718e94"))
		_triangle(surface, Vector3(0.0, 0.55, -0.055), Vector3(a.x, a.y, -0.055), Vector3(b.x, b.y, -0.055), Color("59767b"))
		_quad(surface, Vector3(a.x, a.y, -0.055), Vector3(a.x, a.y, 0.075), Vector3(b.x, b.y, 0.075), Vector3(b.x, b.y, -0.055), Color("526c71"))
	_attach_mesh(root, surface.commit(), _vertex_material(), "CarvedBoard")
	for row: int in range(3):
		_box(root, Vector3(0.0, 0.63 - float(row) * 0.085, 0.082), Vector3(0.41 - float(row) * 0.07, 0.022, 0.012), Color("d6dbc3"))
	return root

static func _root(parent: Node3D, position: Vector3, node_name: String) -> Node3D:
	var root: Node3D = Node3D.new()
	root.name = node_name
	parent.add_child(root)
	root.global_position = position
	return root

static func _material(color: Color) -> StandardMaterial3D:
	var key: String = color.to_html()
	if not _materials.has(key):
		var material: StandardMaterial3D = StandardMaterial3D.new()
		material.albedo_color = color
		material.roughness = 0.87
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
		_materials[key] = material
	return _materials[key] as StandardMaterial3D

static func _vertex_material() -> StandardMaterial3D:
	if not _materials.has("vertex"):
		var material: StandardMaterial3D = StandardMaterial3D.new()
		material.vertex_color_use_as_albedo = true
		material.roughness = 0.92
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
		_materials["vertex"] = material
	return _materials["vertex"] as StandardMaterial3D

static func _attach_mesh(parent: Node3D, mesh: Mesh, material: Material, node_name: String = "Detail") -> MeshInstance3D:
	var instance: MeshInstance3D = MeshInstance3D.new()
	instance.name = node_name
	instance.mesh = mesh
	instance.material_override = material
	parent.add_child(instance)
	return instance

static func _box(parent: Node3D, position: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var key: String = "box_%s" % str(size)
	if not _meshes.has(key):
		var mesh: BoxMesh = BoxMesh.new()
		mesh.size = size
		_meshes[key] = mesh
	var instance: MeshInstance3D = _attach_mesh(parent, _meshes[key] as Mesh, _material(color))
	instance.position = position
	return instance

static func _cylinder(parent: Node3D, position: Vector3, bottom: float, top: float, height: float, color: Color, sides: int) -> void:
	var mesh: CylinderMesh = CylinderMesh.new()
	mesh.bottom_radius = bottom
	mesh.top_radius = top
	mesh.height = height
	mesh.radial_segments = sides
	mesh.rings = 1
	var instance: MeshInstance3D = _attach_mesh(parent, mesh, _material(color))
	instance.position = position

static func _door(parent: Node3D, position: Vector3, lab: bool) -> void:
	var frame: Color = Color("566c61") if lab else Color("6c573b")
	_box(parent, position + Vector3(0.0, 0.63, -0.025), Vector3(0.98, 1.26, 0.13), frame)
	_box(parent, position + Vector3(0.0, 0.59, 0.052), Vector3(0.75, 1.13, 0.045), Color("72946f") if lab else Color("a87f4e"))
	for y: float in [0.31, 0.86]:
		_box(parent, position + Vector3(0.0, y, 0.08), Vector3(0.55, 0.39, 0.025), Color("607e61") if lab else Color("927045"))
		_box(parent, position + Vector3(0.0, y + 0.165, 0.098), Vector3(0.49, 0.024, 0.016), Color("92ad80") if lab else Color("bb9562"))
	_box(parent, position + Vector3(0.25, 0.61, 0.13), Vector3(0.055, 0.055, 0.075), Color("e5c476"))
	_box(parent, position + Vector3(0.0, 0.035, 0.05), Vector3(1.03, 0.07, 0.36), Color("c5c0a3"))

static func _window(parent: Node3D, position: Vector3, width: float, height: float, frame: Color) -> void:
	_box(parent, position, Vector3(width + 0.16, height + 0.16, 0.11), frame)
	_box(parent, position + Vector3(0.0, 0.0, 0.066), Vector3(width, height, 0.025), Color("56b8c8"))
	_box(parent, position + Vector3(0.0, -height * 0.23, 0.084), Vector3(width - 0.035, height * 0.46, 0.013), Color("8ad8d9"))
	_box(parent, position + Vector3(-width * 0.31, height * 0.08, 0.09), Vector3(width * 0.12, height * 0.68, 0.015), Color("b2eeee"))
	_box(parent, position + Vector3(0.0, 0.0, 0.10), Vector3(0.055, height + 0.06, 0.04), Color("f1e5c4"))
	_box(parent, position + Vector3(0.0, -height * 0.5 - 0.09, 0.055), Vector3(width + 0.27, 0.10, 0.22), Color("d0c19b"))

static func _roof(parent: Node3D, center_x: float, center_z: float, width: float, depth: float, eave: float, rise: float, tile_color: Color, edge_color: Color) -> void:
	var half: float = depth * 0.5
	var x_left: float = center_x - width * 0.5
	var x_right: float = center_x + width * 0.5
	var front_z: float = center_z + half
	var back_z: float = center_z - half
	var ridge_y: float = eave + rise
	var surface: SurfaceTool = SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	_quad(surface, Vector3(x_left, eave, front_z), Vector3(x_right, eave, front_z), Vector3(x_right, ridge_y, center_z), Vector3(x_left, ridge_y, center_z), tile_color.darkened(0.12))
	_quad(surface, Vector3(x_right, eave, back_z), Vector3(x_left, eave, back_z), Vector3(x_left, ridge_y, center_z), Vector3(x_right, ridge_y, center_z), tile_color.darkened(0.12))
	for x: float in [x_left + 0.18, x_right - 0.18]:
		var front: Vector3 = Vector3(x, eave - 0.015, front_z - 0.13)
		var peak: Vector3 = Vector3(x, ridge_y - 0.05, center_z)
		var back: Vector3 = Vector3(x, eave - 0.015, back_z + 0.13)
		if x < center_x:
			_triangle(surface, front, peak, back, Color("dacda9"))
		else:
			_triangle(surface, back, peak, front, Color("dacda9"))
	_attach_mesh(parent, surface.commit(), _vertex_material(), "ShapedRoof")
	_box(parent, Vector3(center_x, eave - 0.03, front_z), Vector3(width + 0.04, 0.13, 0.13), edge_color)
	_box(parent, Vector3(center_x, eave - 0.03, back_z), Vector3(width + 0.04, 0.13, 0.13), edge_color)
	# Individual gently cambered ceramic pieces, staggered and overlapping downhill.
	var columns: int = int(ceil(width / 0.34))
	var rows: int = 7
	var tile_width: float = width / float(columns)
	var slope_length: float = Vector2(half, rise).length()
	var row_length: float = slope_length / float(rows)
	var tiles: MultiMesh = MultiMesh.new()
	tiles.transform_format = MultiMesh.TRANSFORM_3D
	tiles.use_colors = true
	tiles.mesh = _tile_mesh()
	tiles.instance_count = columns * rows * 2
	var index: int = 0
	for roof_side: float in [1.0, -1.0]:
		var down: Vector3 = Vector3(0.0, -rise, half * roof_side).normalized()
		var normal: Vector3 = Vector3(0.0, half, rise * roof_side).normalized()
		var basis: Basis = Basis(Vector3(roof_side, 0.0, 0.0), normal, down)
		for row: int in range(rows):
			for col: int in range(columns):
				var stagger: float = 0.10 if row % 2 == 1 else 0.0
				var x: float = x_left + (float(col) + 0.5) * tile_width + stagger * tile_width
				var center: Vector3 = Vector3(x, ridge_y, center_z) + down * ((float(row) + 0.5) * row_length) + normal * (0.024 + float(rows - row) * 0.002)
				var tile_basis: Basis = Basis(basis.x * tile_width * 0.975, basis.y, basis.z * row_length * 1.12)
				tiles.set_instance_transform(index, Transform3D(tile_basis, center))
				var variation: float = float((row * 17 + col * 7) % 11) / 10.0
				tiles.set_instance_color(index, tile_color.darkened(0.10).lerp(tile_color.lightened(0.12), variation))
				index += 1
	var tile_node: MultiMeshInstance3D = MultiMeshInstance3D.new()
	tile_node.name = "IndividualCeramicTiles"
	tile_node.multimesh = tiles
	tile_node.material_override = _vertex_material()
	parent.add_child(tile_node)
	# Rounded segmented ridge tiles and tapered dark bargeboards at each gable end.
	var caps: SurfaceTool = SurfaceTool.new()
	caps.begin(Mesh.PRIMITIVE_TRIANGLES)
	for col: int in range(columns):
		var x0: float = x_left + float(col) * tile_width
		var x1: float = x0 + tile_width * 0.97
		for segment: int in range(6):
			var a: float = float(segment) * PI / 6.0
			var b: float = float(segment + 1) * PI / 6.0
			_quad(caps, Vector3(x0, ridge_y + sin(a) * 0.10, center_z + cos(a) * 0.12), Vector3(x1, ridge_y + sin(a) * 0.10, center_z + cos(a) * 0.12), Vector3(x1, ridge_y + sin(b) * 0.10, center_z + cos(b) * 0.12), Vector3(x0, ridge_y + sin(b) * 0.10, center_z + cos(b) * 0.12), tile_color.lightened(0.08 + float(col % 3) * 0.025))
	_attach_mesh(parent, caps.commit(), _vertex_material(), "RoundedRidgeCaps")
	for x: float in [x_left, x_right]:
		for roof_side: float in [-1.0, 1.0]:
			var beam: MeshInstance3D = _box(parent, Vector3(x, eave + rise * 0.5, center_z + roof_side * half * 0.5), Vector3(0.10, 0.12, slope_length + 0.07), edge_color)
			beam.rotation.x = roof_side * atan2(rise, half)

static func _tile_mesh() -> ArrayMesh:
	if _meshes.has("ceramic_tile"):
		return _meshes["ceramic_tile"] as ArrayMesh
	var surface: SurfaceTool = SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Actual convex cross section with a thicker, softly bevelled lower lip.
	for strip: int in range(6):
		var x0: float = float(strip) / 6.0 - 0.5
		var x1: float = float(strip + 1) / 6.0 - 0.5
		var y0: float = 0.026 * cos(x0 * PI)
		var y1: float = 0.026 * cos(x1 * PI)
		_quad(surface, Vector3(x0, y0, -0.50), Vector3(x0, y0 + 0.009, 0.43), Vector3(x1, y1 + 0.009, 0.43), Vector3(x1, y1, -0.50), Color.WHITE)
		_quad(surface, Vector3(x0, y0 + 0.009, 0.43), Vector3(x0, y0 - 0.008, 0.50), Vector3(x1, y1 - 0.008, 0.50), Vector3(x1, y1 + 0.009, 0.43), Color("e6e6e6"))
		_quad(surface, Vector3(x0, y0 - 0.008, 0.50), Vector3(x0, -0.018, 0.50), Vector3(x1, -0.018, 0.50), Vector3(x1, y1 - 0.008, 0.50), Color("cccccc"))
	var mesh: ArrayMesh = surface.commit()
	_meshes["ceramic_tile"] = mesh
	return mesh

static func _leaf_mesh() -> ArrayMesh:
	if _meshes.has("curved_leaf"):
		return _meshes["curved_leaf"] as ArrayMesh
	var surface: SurfaceTool = SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var root: Vector3 = Vector3(0.0, -0.5, 0.0)
	var waist: Vector3 = Vector3(0.0, 0.0, 0.13)
	var neck: Vector3 = Vector3(0.0, 0.32, 0.09)
	var tip: Vector3 = Vector3(0.0, 0.5, -0.04)
	var left: Vector3 = Vector3(-0.48, -0.01, 0.0)
	var right: Vector3 = Vector3(0.48, -0.01, 0.0)
	var left_top: Vector3 = Vector3(-0.26, 0.31, 0.015)
	var right_top: Vector3 = Vector3(0.26, 0.31, 0.015)
	_triangle(surface, root, waist, left, Color("dddddd"))
	_triangle(surface, root, right, waist, Color.WHITE)
	_quad(surface, left, waist, neck, left_top, Color("e5e5e5"))
	_quad(surface, waist, right, right_top, neck, Color.WHITE)
	_triangle(surface, left_top, neck, tip, Color("eeeeee"))
	_triangle(surface, neck, right_top, tip, Color.WHITE)
	var mesh: ArrayMesh = surface.commit()
	_meshes["curved_leaf"] = mesh
	return mesh

static func _foliage_cloud(surface: SurfaceTool, center: Vector3, size: Vector3, color: Color, phase: float) -> void:
	var rings: int = 6
	var sides: int = 13
	for ring: int in range(rings):
		for side: int in range(sides):
			var a: Vector3 = _cloud_point(ring, side, rings, sides, center, size, phase)
			var b: Vector3 = _cloud_point(ring, side + 1, rings, sides, center, size, phase)
			var c: Vector3 = _cloud_point(ring + 1, side + 1, rings, sides, center, size, phase)
			var d: Vector3 = _cloud_point(ring + 1, side, rings, sides, center, size, phase)
			_quad(surface, a, d, c, b, color.lightened(float((side * 3 + ring) % 5) * 0.018))

static func _cloud_point(ring: int, side: int, rings: int, sides: int, center: Vector3, size: Vector3, phase: float) -> Vector3:
	var latitude: float = -PI * 0.5 + float(ring) * PI / float(rings)
	var longitude: float = float(side) * TAU / float(sides)
	var ripple: float = 1.0 + 0.10 * sin(longitude * 5.0 + phase) * cos(latitude) + 0.05 * cos(longitude * 3.0 - latitude * 4.0 + phase)
	return center + Vector3(cos(latitude) * cos(longitude), sin(latitude), cos(latitude) * sin(longitude)) * size * ripple

static func _taper_segment(surface: SurfaceTool, start: Vector3, end: Vector3, bottom: float, top: float, color: Color, sides: int) -> void:
	var axis: Vector3 = (end - start).normalized()
	var reference: Vector3 = Vector3.RIGHT if absf(axis.dot(Vector3.UP)) > 0.9 else Vector3.UP
	var tangent: Vector3 = axis.cross(reference).normalized()
	var bitangent: Vector3 = axis.cross(tangent).normalized()
	for i: int in range(sides):
		var a: float = float(i) * TAU / float(sides)
		var b: float = float(i + 1) * TAU / float(sides)
		var radial_a: Vector3 = tangent * cos(a) + bitangent * sin(a)
		var radial_b: Vector3 = tangent * cos(b) + bitangent * sin(b)
		_quad(surface, start + radial_a * bottom, start + radial_b * bottom, end + radial_b * top, end + radial_a * top, color.lightened(float(i % 3) * 0.035))
		_triangle(surface, end, end + radial_a * top, end + radial_b * top, color)

static func _triangle(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, color: Color) -> void:
	var normal: Vector3 = (b - a).cross(c - a).normalized()
	if normal.length_squared() < 0.1:
		return
	# Godot uses clockwise front faces; retain the outward geometric normal.
	for vertex: Vector3 in [a, c, b]:
		surface.set_normal(normal)
		surface.set_color(color)
		surface.add_vertex(vertex)

static func _quad(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color) -> void:
	_triangle(surface, a, b, c, color)
	_triangle(surface, a, c, d, color)
