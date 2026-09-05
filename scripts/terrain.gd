extends RefCounted

const Grid = preload("res://scripts/map_data.gd")
const Art = preload("res://scripts/environment_art.gd")

static func build(parent: Node3D, record: Dictionary) -> void:
	var floor_node := MeshInstance3D.new()
	floor_node.name = "Meadow"
	var plane := PlaneMesh.new()
	plane.size = Vector2(64, 72)
	floor_node.mesh = plane
	floor_node.position = Vector3(9.5, -0.016, 12.0)
	var shader := Shader.new()
	shader.code = """shader_type spatial;
render_mode cull_back;
varying vec3 wp;
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float noise(vec2 p){vec2 i=floor(p);vec2 f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);}
void vertex(){wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;}
void fragment(){float n=noise(wp.xz*0.33);float fine=noise(wp.xz*21.0);ALBEDO=mix(vec3(0.31,0.49,0.25),vec3(0.49,0.64,0.34),n)*mix(0.93,1.04,fine);ROUGHNESS=0.98;}
"""
	var ground_material := ShaderMaterial.new()
	ground_material.shader = shader
	floor_node.material_override = ground_material
	parent.add_child(floor_node)
	var cells: Array = record.cells
	for i in cells.size():
		var cell := Vector2i(i % 20, i / 20)
		var mid := int(cells[i]) & 1023
		var pos := Grid.position_for(cell)
		if mid == 4:
			Art.build_flower(parent, pos + Vector3(-0.18, 0, 0.04), i)
			Art.build_flower(parent, pos + Vector3(0.20, 0, -0.12), i + 32)
		if mid == 0x1dc or mid == 0x1e4 or mid == 0x1e6:
			Art.build_tree(parent, pos + Vector3(0.50, 0, -0.22), i * 31)
		if mid == 0x201:
			threshold(parent, pos)
	for sign in record.signs:
		Art.build_sign(parent, Grid.position_for(Vector2i(int(sign.x), int(sign.y))))
	# Repeated source-style forest border beyond the playable map, including the Route 101 gap.
	for x in range(-6, 27, 2):
		for y in [-5, -3, -1, 21, 23, 25]:
			if y < 0 and x >= 9 and x <= 12:
				continue
			Art.build_tree(parent, Grid.position_for(Vector2i(x, y)), 1000 + x * 71 + y * 17)
	for y in range(1, 21, 2):
		for x in [-6, -4, -2, 21, 23, 25]:
			Art.build_tree(parent, Grid.position_for(Vector2i(x, y)), 2200 + x * 19 + y * 61)
	grass(parent, record)

static func threshold(parent: Node3D, pos: Vector3) -> void:
	var patch := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.52
	mesh.bottom_radius = 0.52
	mesh.height = 0.005
	mesh.radial_segments = 32
	patch.mesh = mesh
	patch.position = pos + Vector3(0, 0.006, 0)
	patch.scale.z = 0.80
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("c8bd86")
	mat.roughness = 1.0
	patch.material_override = mat
	parent.add_child(patch)

static func grass(parent: Node3D, record: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 33382
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for angle in [0.0, 2.1, 4.2]:
		var axis := Vector3(cos(angle), 0, sin(angle)) * 0.03
		for vertex in [-axis, axis, Vector3(0.025, 0.18, 0.005)]:
			surface.set_normal(Vector3.UP)
			surface.add_vertex(vertex)
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_colors = true
	multi.mesh = surface.commit()
	multi.instance_count = 12000
	var count := 0
	for _attempt in 24000:
		if count >= multi.instance_count:
			break
		var x := rng.randf_range(-8, 28)
		var z := rng.randf_range(-7, 37)
		var cell := Vector2i(roundi(x), roundi(z / Grid.Z_SCALE))
		if cell.x >= 0 and cell.y >= 0 and cell.x < 20 and cell.y < 20:
			var mid := int(record.cells[cell.y * 20 + cell.x]) & 1023
			if mid != 1 and mid != 4 and mid != 0x1ce and mid != 0x1cf:
				continue
		var size := rng.randf_range(0.40, 1.05)
		multi.set_instance_transform(count, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * size), Vector3(x, 0.0, z)))
		multi.set_instance_color(count, Color("76a455").lerp(Color("b4c479"), rng.randf() * 0.60))
		count += 1
	multi.visible_instance_count = count
	var instance := MultiMeshInstance3D.new()
	instance.name = "MeadowGrass"
	instance.multimesh = multi
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var shader := Shader.new()
	shader.code = """shader_type spatial;
render_mode cull_disabled;
void vertex(){vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;VERTEX.x+=sin(TIME*1.5+p.x*1.2+p.z)*VERTEX.y*0.13;}
void fragment(){ALBEDO=COLOR.rgb;ROUGHNESS=1.0;}
"""
	var mat := ShaderMaterial.new()
	mat.shader = shader
	instance.material_override = mat
	parent.add_child(instance)
