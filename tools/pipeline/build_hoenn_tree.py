import bpy
import math
import os
from mathutils import Vector

ROOT = r"C:\Users\Alihan & Maaike\Desktop\Emerald2.5D"
GLB = os.path.join(ROOT, "assets", "3d", "vegetation", "hoenn_tree.glb")
BLEND = os.path.join(ROOT, "local_assets", "blender_sources", "hoenn_tree.blend")
QA = os.path.join(ROOT, "local_assets", "qa", "tree")
os.makedirs(os.path.dirname(BLEND), exist_ok=True)
os.makedirs(QA, exist_ok=True)

for obj in list(bpy.data.objects):
    bpy.data.objects.remove(obj, do_unlink=True)


def mat(name, rgb, rough=0.9):
    m = bpy.data.materials.new(name)
    m.diffuse_color = (*rgb, 1.0)
    m.use_nodes = True
    bsdf = m.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (*rgb, 1.0)
    bsdf.inputs["Roughness"].default_value = rough
    return m
LEAF_DARK = mat("Leaf_Dark", (0.025, 0.11, 0.010))
LEAF_MID = mat("Leaf_Mid", (0.070, 0.24, 0.025))
LEAF_LIGHT = mat("Leaf_Light", (0.18, 0.42, 0.070))
LEAF_HI = mat("Leaf_Highlight", (0.40, 0.72, 0.160))
TRUNK_DARK = mat("Trunk_Dark", (0.19, 0.105, 0.055))
TRUNK_LIGHT = mat("Trunk_Light", (0.34, 0.19, 0.09))


def apply_leaf_palette(obj, top_bias=0.0):
    for m in (LEAF_DARK, LEAF_MID, LEAF_LIGHT, LEAF_HI):
        obj.data.materials.append(m)
    obj.data.update()
    max_z = max(v.co.z for v in obj.data.vertices)
    min_z = min(v.co.z for v in obj.data.vertices)
    span = max(max_z - min_z, 0.001)
    for poly in obj.data.polygons:
        z = (poly.center.z - min_z) / span
        n = poly.normal
        light = 0.55 * z + 0.25 * max(n.z, 0.0)
        light += 0.12 * max(-n.x + n.y, 0.0) + top_bias
        if light > 0.92:
            poly.material_index = 3
        elif light > 0.70:
            poly.material_index = 2
        elif light > 0.44:
            poly.material_index = 1
        else:
            poly.material_index = 0


def add_lobe(name, loc, scale, bias=0.0, rot_z=0.0):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2, radius=1.0, location=loc)
    obj = bpy.context.object
    obj.name = name
    obj.scale = scale
    obj.rotation_euler.z = rot_z
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    for p in obj.data.polygons:
        p.use_smooth = False
    apply_leaf_palette(obj, bias)
    return obj


def add_trunk():
    bpy.ops.mesh.primitive_cone_add(vertices=8, radius1=0.135, radius2=0.090, depth=0.62, location=(0, 0, 0.31))
    trunk = bpy.context.object
    trunk.name = "HoennTree_Trunk"
    trunk.data.materials.append(TRUNK_DARK)
    trunk.data.materials.append(TRUNK_LIGHT)
    for p in trunk.data.polygons:
        p.material_index = 1 if p.normal.y < -0.15 else 0
        p.use_smooth = False
    return trunk


root = bpy.data.objects.new("HoennTree", None)
bpy.context.collection.objects.link(root)
trunk = add_trunk()
trunk.parent = root

lobes = [
    ("CrownTop", (0.00, 0.00, 1.32), (0.48, 0.43, 0.39), 0.10, 0.0),
    ("CrownMidL", (-0.34, -0.01, 1.13), (0.43, 0.40, 0.38), 0.02, -0.12),
    ("CrownMidR", (0.34, 0.02, 1.13), (0.43, 0.40, 0.38), 0.03, 0.10),
    ("CrownFront", (0.00, -0.27, 1.04), (0.50, 0.39, 0.37), 0.01, 0.03),
    ("CrownBack", (0.00, 0.29, 1.06), (0.46, 0.37, 0.37), -0.02, -0.03),
    ("CrownLowL", (-0.31, -0.12, 0.86), (0.41, 0.37, 0.35), -0.05, 0.08),
    ("CrownLowR", (0.31, -0.10, 0.86), (0.41, 0.37, 0.35), -0.05, -0.08),
    ("CrownSideL", (-0.48, 0.14, 0.98), (0.31, 0.33, 0.31), -0.06, 0.18),
    ("CrownSideR", (0.48, 0.14, 0.98), (0.31, 0.33, 0.31), -0.06, -0.18),
]
for args in lobes:
    lobe = add_lobe(*args)
    lobe.parent = root

# Stepped clusters keep the GBA silhouette from becoming too round.
steps = [
    (-0.52, -0.05, 1.18, 0.16),
    (0.52, -0.03, 1.18, 0.16),
    (-0.25, -0.39, 1.11, 0.15),
    (0.25, -0.39, 1.11, 0.15),
    (0.00, 0.38, 1.28, 0.14),
]
for x, y, z, s in steps:
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=(x, y, z))
    block = bpy.context.object
    block.name = "LeafStep"
    block.scale = (s, s, s * 0.8)
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    block.data.materials.append(LEAF_MID)
    block.parent = root

# Join only the leaf geometry so the exported hierarchy stays simple.
leaf_objects = [o for o in bpy.context.scene.objects if o.parent == root and o.type == 'MESH' and o != trunk and not o.name.startswith('BarkBand')]
for o in leaf_objects:
    o.select_set(True)
bpy.context.view_layer.objects.active = leaf_objects[0]
bpy.ops.object.join()
canopy = bpy.context.object
canopy.name = "HoennTree_Canopy"
canopy.parent = root

# Export production tree hierarchy.
bpy.ops.object.select_all(action='DESELECT')
root.select_set(True)
for child in root.children_recursive:
    child.select_set(True)
bpy.context.view_layer.objects.active = root
bpy.ops.export_scene.gltf(
    filepath=GLB,
    export_format='GLB',
    use_selection=True,
    export_apply=True,
)

# QA scene is not part of the exported GLB.
bpy.ops.object.select_all(action='DESELECT')
qa_mat = mat("QA_Ground", (0.20, 0.24, 0.22), 1.0)
bpy.ops.mesh.primitive_plane_add(size=8.0, location=(0, 0, -0.012))
floor = bpy.context.object
floor.name = "QA_Ground"
floor.data.materials.append(qa_mat)
world = bpy.context.scene.world
world.color = (0.055, 0.075, 0.07)

bpy.ops.object.light_add(type='AREA', location=(-3.0, -4.0, 6.0))
key = bpy.context.object
key.name = "QA_Key"
key.data.energy = 900.0
key.data.shape = 'DISK'
key.data.size = 4.0
bpy.ops.object.light_add(type='AREA', location=(3.0, 2.0, 3.5))
fill = bpy.context.object
fill.name = "QA_Fill"
fill.data.energy = 350.0
fill.data.size = 3.0

bpy.ops.object.light_add(type='SUN', location=(0, 0, 5))
sun = bpy.context.object
sun.name = "QA_Sun"
sun.rotation_euler = (math.radians(28), math.radians(-18), math.radians(22))
sun.data.energy = 1.2
bpy.ops.object.camera_add(location=(3.6, -4.8, 2.7))
camera = bpy.context.object
camera.name = "QA_Camera"
camera.data.type = 'ORTHO'
camera.data.ortho_scale = 2.45
bpy.context.scene.camera = camera

scene = bpy.context.scene
scene.render.engine = 'BLENDER_EEVEE_NEXT'
scene.render.resolution_x = 512
scene.render.resolution_y = 512
scene.render.resolution_percentage = 100
scene.render.image_settings.file_format = 'PNG'
scene.render.film_transparent = False
scene.render.image_settings.color_mode = 'RGBA'
scene.view_settings.look = 'AgX - Medium High Contrast'


def aim(obj, target):
    direction = Vector(target) - obj.location
    obj.rotation_euler = direction.to_track_quat('-Z', 'Y').to_euler()
target = (0.0, 0.0, 0.88)
radius = 4.8
for i in range(8):
    angle = math.radians(i * 45.0)
    camera.location = (math.sin(angle) * radius, -math.cos(angle) * radius, 2.55)
    aim(camera, target)
    scene.render.filepath = os.path.join(QA, f"turntable_{i:02d}.png")
    bpy.ops.render.render(write_still=True)

bpy.ops.wm.save_as_mainfile(filepath=BLEND)
print("TREE_GLB=" + GLB)
print("TREE_BLEND=" + BLEND)
print("TREE_QA=" + QA)








