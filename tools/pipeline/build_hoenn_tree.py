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


def mat(name, rgb, rough=0.94):
    material = bpy.data.materials.new(name)
    material.diffuse_color = (*rgb, 1.0)
    material.use_nodes = True
    bsdf = material.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (*rgb, 1.0)
    bsdf.inputs["Roughness"].default_value = rough
    return material


LEAF_SHADOW = mat("Leaf_Shadow", (0.025, 0.10, 0.014))
LEAF_DARK = mat("Leaf_Dark", (0.055, 0.18, 0.025))
LEAF_MID = mat("Leaf_Mid", (0.115, 0.32, 0.042))
LEAF_LIGHT = mat("Leaf_Light", (0.22, 0.48, 0.070))
LEAF_HI = mat("Leaf_Highlight", (0.38, 0.68, 0.140))
TRUNK_DARK = mat("Trunk_Dark", (0.22, 0.12, 0.06))
TRUNK_LIGHT = mat("Trunk_Light", (0.42, 0.25, 0.11))


def add_cluster(name, loc, size, material, bevel=0.09, parent=None):
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=loc)
    obj = bpy.context.object
    obj.name = name
    obj.scale = size
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    obj.data.materials.append(material)
    modifier = obj.modifiers.new("SpriteSoftEdge", "BEVEL")
    modifier.width = bevel
    modifier.segments = 1
    modifier.affect = 'EDGES'
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.modifier_apply(modifier=modifier.name)
    for poly in obj.data.polygons:
        poly.use_smooth = False
    obj.parent = parent
    return obj


def add_pixel(name, loc, size, material, parent):
    return add_cluster(name, loc, size, material, 0.025, parent)


def add_trunk(parent):
    bpy.ops.mesh.primitive_cone_add(
        vertices=8, radius1=0.16, radius2=0.11,
        depth=0.58, location=(0, 0.04, 0.29)
    )
    trunk = bpy.context.object
    trunk.name = "HoennTree_Trunk"
    trunk.data.materials.append(TRUNK_DARK)
    trunk.data.materials.append(TRUNK_LIGHT)
    for poly in trunk.data.polygons:
        poly.material_index = 1 if poly.center.x < 0 and poly.center.y < 0 else 0
        poly.use_smooth = False
    trunk.parent = parent
    add_pixel("BarkHighlight", (-0.055, -0.145, 0.31), (0.045, 0.025, 0.14), TRUNK_LIGHT, parent)
    return trunk


root = bpy.data.objects.new("HoennTree", None)
bpy.context.collection.objects.link(root)
add_trunk(root)

# Broad stepped volumes reproduce the readable Emerald tree silhouette without
# the generic low-poly-sphere look.  Depth stays shallow so it still reads as a sprite.
clusters = [
    ("CrownTop", (-0.03, 0.10, 1.48), (0.82, 0.62, 0.48), LEAF_LIGHT, 0.20),
    ("CrownUpperL", (-0.31, 0.04, 1.36), (0.76, 0.64, 0.50), LEAF_MID, 0.20),
    ("CrownUpperR", (0.31, 0.04, 1.32), (0.78, 0.64, 0.50), LEAF_MID, 0.20),
    ("CrownSideL", (-0.53, 0.02, 1.18), (0.54, 0.60, 0.50), LEAF_DARK, 0.17),
    ("CrownSideR", (0.54, 0.02, 1.14), (0.55, 0.60, 0.50), LEAF_DARK, 0.17),
]
clusters += [
    ("CrownFrontL", (-0.20, -0.18, 1.14), (0.64, 0.54, 0.46), LEAF_MID, 0.19),
    ("CrownFrontR", (0.20, -0.17, 1.13), (0.64, 0.54, 0.46), LEAF_DARK, 0.19),
    ("CrownLowL", (-0.34, -0.12, 0.98), (0.76, 0.54, 0.48), LEAF_DARK, 0.16),
    ("CrownLowR", (0.34, -0.12, 0.98), (0.76, 0.54, 0.48), LEAF_DARK, 0.16),
    ("CrownLowCenter", (0.00, -0.26, 0.73), (0.60, 0.44, 0.40), LEAF_SHADOW, 0.14),
    ("CrownBack", (0.00, 0.28, 1.22), (1.00, 0.48, 0.54), LEAF_DARK, 0.16),
]
for name, loc, size, material, bevel in clusters:
    add_cluster(name, loc, size, material, bevel, root)

# The stepped crown materials carry the pixel shading; no floating highlight cards.

# Export only the production hierarchy.  Separate clusters stay independent so
# Godot can later apply subtle asynchronous foliage motion without rebuilding the mesh.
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

# QA setup.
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
camera.data.ortho_scale = 2.25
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

target = (0.0, 0.0, 1.00)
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
