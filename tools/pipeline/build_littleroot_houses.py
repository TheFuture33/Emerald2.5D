import bpy
import math
import os
from mathutils import Vector

ROOT = r"C:\Users\Alihan & Maaike\Desktop\Emerald2.5D"
REF = os.path.join(ROOT, "local_assets", "qa", "buildings")
OUT = os.path.join(ROOT, "assets", "3d", "buildings")
SRC = os.path.join(ROOT, "local_assets", "blender_sources")
os.makedirs(OUT, exist_ok=True)
os.makedirs(SRC, exist_ok=True)

W = 4.70
D = 3.10
WALL_H = 2.05
RIDGE_H = 2.62
OVERHANG = 0.22


def clear_scene():
    for obj in list(bpy.data.objects):
        bpy.data.objects.remove(obj, do_unlink=True)
    for mat in list(bpy.data.materials):
        bpy.data.materials.remove(mat)


def solid_mat(name, rgb, rough=0.95):
    m = bpy.data.materials.new(name)
    m.diffuse_color = (*rgb, 1.0)
    m.use_nodes = True
    bsdf = m.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (*rgb, 1.0)
    bsdf.inputs["Roughness"].default_value = rough
    return m


def image_mat(name, path):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nodes = m.node_tree.nodes
    links = m.node_tree.links
    bsdf = nodes.get("Principled BSDF")
    tex = nodes.new("ShaderNodeTexImage")
    tex.image = bpy.data.images.load(path, check_existing=False)
    tex.interpolation = 'Closest'
    links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    links.new(tex.outputs["Alpha"], bsdf.inputs["Alpha"])
    bsdf.inputs["Roughness"].default_value = 0.96
    return m


def add_box(name, loc, size, material, parent):
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=loc)
    obj = bpy.context.object
    obj.name = name
    obj.scale = size
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    obj.data.materials.append(material)
    obj.parent = parent
    return obj


def add_rot_box(name, loc, size, rot_x, material, parent):
    obj = add_box(name, loc, size, material, parent)
    obj.rotation_euler.x = rot_x
    return obj


def add_quad(name, verts, uvs, material, parent):
    mesh = bpy.data.meshes.new(name + "Mesh")
    mesh.from_pydata(verts, [], [(0, 1, 2, 3)])
    mesh.update()
    uv_layer = mesh.uv_layers.new(name="UVMap")
    for loop in mesh.loops:
        uv_layer.data[loop.index].uv = uvs[loop.vertex_index]
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    obj.data.materials.append(material)
    obj.parent = parent
    return obj


def add_tri(name, verts, material, parent):
    mesh = bpy.data.meshes.new(name + "Mesh")
    mesh.from_pydata(verts, [], [(0, 1, 2)])
    mesh.update()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    obj.data.materials.append(material)
    obj.parent = parent
    return obj


def add_tiled_roof(root, roof_pixels, roof_trim, roof_back):
    dy = D * 0.5 + OVERHANG
    width = W + OVERHANG * 2.0
    rise = RIDGE_H - WALL_H
    angle = -math.atan2(rise, dy * 2.0)
    add_quad('RoofTop', [(-width/2,-dy,WALL_H), (width/2,-dy,WALL_H), (width/2,dy,RIDGE_H), (-width/2,dy,RIDGE_H)], [(0,0),(1,0),(1,1),(0,1)], roof_pixels, root)
    add_box('FrontEaveTrim', (0,-dy,WALL_H), (width+0.10,0.10,0.10), roof_trim, root)
    add_box('BackEaveTrim', (0,dy,RIDGE_H), (width+0.10,0.10,0.10), roof_trim, root)

def build_house(label, door_x):
    clear_scene()
    root = bpy.data.objects.new(label.title().replace('_',''), None)
    bpy.context.collection.objects.link(root)

    wall = solid_mat("Wall", (0.66, 0.67, 0.55))
    beam = solid_mat("Beam", (0.24, 0.25, 0.32))
    roof_dark = solid_mat("RoofTrim", (0.31,0.25,0.37))
    roof_back = solid_mat("RoofBack", (0.49,0.28,0.20))
    roof_pixels = image_mat("RoofPixels", os.path.join(REF, label + "_roof_clean.png"))
    glass = solid_mat("Glass", (0.23, 0.58, 0.66), 0.35)
    step_mat = solid_mat("Step", (0.40, 0.38, 0.34))
    door_mat = solid_mat("DoorWood", (0.49,0.34,0.17))
    wall_accent = solid_mat("WallAccent", (0.58,0.58,0.48))
    front_mat = image_mat("FrontPixels", os.path.join(REF, label + "_front.png"))

    body = add_box("WallBody", (0,0,WALL_H * 0.5), (W,D,WALL_H), wall, root)
    front = add_quad("FrontPixels", [
        (-W/2,-D/2-0.012,0), (W/2,-D/2-0.012,0),
        (W/2,-D/2-0.012,WALL_H), (-W/2,-D/2-0.012,WALL_H)
    ], [(0,0),(1,0),(1,1),(0,1)], front_mat, root)
    window_x = -door_x
    add_box('FrontTopBeam',(0,-D/2-0.035,WALL_H-0.16),(W,0.08,0.10),beam,root)
    add_box('FrontBottomBeam',(0,-D/2-0.035,0.10),(W,0.08,0.10),beam,root)
    add_box('FrontWindowFrame',(window_x,-D/2-0.045,1.02),(1.12,0.08,0.68),beam,root)
    add_box('FrontWindowGlass',(window_x,-D/2-0.092,1.02),(0.82,0.05,0.42),glass,root)
    add_box('FrontWindowSill',(window_x,-D/2-0.105,0.69),(1.18,0.16,0.08),beam,root)
    add_box('DoorFrame',(door_x,-D/2-0.045,0.79),(0.96,0.09,1.48),beam,root)
    add_box('DoorPanel',(door_x,-D/2-0.095,0.79),(0.68,0.06,1.18),door_mat,root)
    for dx in (-0.20,0.0,0.20):
        add_box('DoorSlat',(door_x+dx,-D/2-0.132,0.79),(0.035,0.025,1.04),beam,root)
    add_box('DoorLintel',(door_x,-D/2-0.14,1.46),(0.82,0.08,0.09),wall_accent,root)
    wx = W * 0.5 + OVERHANG
    dy = D * 0.5 + OVERHANG
    add_tiled_roof(root,roof_pixels,roof_dark,roof_back)
    add_tri("GableEast", [
        (W/2,-D/2,WALL_H), (W/2,D/2,WALL_H), (W/2,D/2,RIDGE_H)
    ], wall, root)
    add_tri("GableWest", [
        (-W/2,D/2,RIDGE_H), (-W/2,-D/2,WALL_H), (-W/2,D/2,WALL_H)
    ], wall, root)
    for x in (-W/2, W/2):
        for y in (-D/2, D/2):
            add_box("CornerPost", (x,y,WALL_H*0.5), (0.10,0.10,WALL_H+0.08), beam, root)

    add_box("EastTopBeam", (W/2+0.01,0,WALL_H-0.18), (0.09,D,0.10), beam, root)
    add_box("WestTopBeam", (-W/2-0.01,0,WALL_H-0.18), (0.09,D,0.10), beam, root)
    add_box("BackTopBeam", (0,D/2+0.01,WALL_H-0.18), (W,0.09,0.10), beam, root)
    add_box("EastBottomBeam", (W/2+0.012,0,0.10), (0.09,D,0.10), beam, root)
    add_box("WestBottomBeam", (-W/2-0.012,0,0.10), (0.09,D,0.10), beam, root)
    add_box("BackBottomBeam", (0,D/2+0.012,0.10), (W,0.09,0.10), beam, root)
    for y in (-1.20,1.20):
        add_box("EastStud", (W/2+0.018,y,0.92), (0.095,0.095,1.46), beam, root)
        add_box("WestStud", (-W/2-0.018,y,0.92), (0.095,0.095,1.46), beam, root)
    for x in (-1.65,0.0,1.65):
        add_box("BackStud", (x,D/2+0.018,0.92), (0.095,0.095,1.46), beam, root)
    for x in (-W/2-0.035, W/2+0.035):
        add_box("SideWindowFrame", (x,0,0.96), (0.075,0.92,0.62), beam, root)
        add_box("SideWindowGlass", (x*1.001,0,0.96), (0.085,0.66,0.37), glass, root)

    for x in (-0.86, 0.86):
        add_box("BackWindowFrame", (x,D/2+0.035,0.96), (0.82,0.075,0.62), beam, root)
        add_box("BackWindowGlass", (x,D/2+0.044,0.96), (0.58,0.085,0.37), glass, root)
    add_box("DoorStep", (door_x,-D/2-0.20,0.07), (0.82,0.40,0.14), step_mat, root)
    add_box("DoorStepLower", (door_x,-D/2-0.34,0.035), (1.02,0.22,0.07), step_mat, root)

    return root


def export_house(root, label):
    bpy.ops.object.select_all(action='DESELECT')
    root.select_set(True)
    for child in root.children_recursive:
        child.select_set(True)
    bpy.context.view_layer.objects.active = root
    glb = os.path.join(OUT, label + ".glb")
    bpy.ops.export_scene.gltf(filepath=glb, export_format='GLB', use_selection=True, export_apply=True)
    blend = os.path.join(SRC, label + ".blend")
    bpy.ops.wm.save_as_mainfile(filepath=blend)
    return glb


def aim(obj, target):
    direction = Vector(target) - obj.location
    obj.rotation_euler = direction.to_track_quat('-Z', 'Y').to_euler()


def render_turntable(root, label):
    ground_mat = solid_mat("QA_Ground", (0.20,0.24,0.22))
    bpy.ops.mesh.primitive_plane_add(size=12.0, location=(0,0,-0.015))
    ground = bpy.context.object
    ground.data.materials.append(ground_mat)
    bpy.ops.object.light_add(type='AREA', location=(-4.0,-5.0,7.0))
    key = bpy.context.object
    key.data.energy = 720.0
    key.data.size = 5.0
    bpy.ops.object.light_add(type='AREA', location=(4.0,2.0,4.5))
    fill = bpy.context.object
    fill.data.energy = 260.0
    fill.data.size = 4.0
    bpy.ops.object.light_add(type='SUN', location=(0,0,6))
    sun = bpy.context.object
    sun.data.energy = 1.0
    sun.rotation_euler = (math.radians(32),math.radians(-20),math.radians(28))
    bpy.ops.object.camera_add(location=(6.6,-8.2,5.2))
    camera = bpy.context.object
    camera.data.type = 'ORTHO'
    camera.data.ortho_scale = 7.2
    bpy.context.scene.camera = camera
    scene = bpy.context.scene
    scene.render.engine = 'BLENDER_EEVEE_NEXT'
    scene.render.resolution_x = 640
    scene.render.resolution_y = 512
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = 'PNG'
    scene.view_settings.look = 'AgX - Medium High Contrast'
    radius = 9.4
    target = (0.0,0.0,1.15)
    for i in range(8):
        angle = math.radians(i * 45.0)
        camera.location = (math.sin(angle)*radius,-math.cos(angle)*radius,5.0)
        aim(camera,target)
        scene.render.filepath = os.path.join(REF, f"{label}_turntable_{i:02d}.png")
        bpy.ops.render.render(write_still=True)


for label, door_x in (("brendan_house",1.15),("may_house",-1.15)):
    house = build_house(label,door_x)
    path = export_house(house,label)
    render_turntable(house,label)
    print("HOUSE_GLB=" + path)
