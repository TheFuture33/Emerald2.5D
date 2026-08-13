import bpy
import math
import os
from mathutils import Vector

ROOT = r"C:\Users\Alihan & Maaike\Desktop\Emerald2.5D"
OUT = os.path.join(ROOT,"assets","3d","props")
SRC = os.path.join(ROOT,"local_assets","blender_sources")
QA = os.path.join(ROOT,"local_assets","qa","props")
os.makedirs(OUT,exist_ok=True)
os.makedirs(SRC,exist_ok=True)
os.makedirs(QA,exist_ok=True)


def clear_scene():
    for obj in list(bpy.data.objects):
        bpy.data.objects.remove(obj,do_unlink=True)
    for mat in list(bpy.data.materials):
        bpy.data.materials.remove(mat)


def mat(name,rgb,rough=0.95):
    m=bpy.data.materials.new(name)
    m.diffuse_color=(*rgb,1.0)
    m.use_nodes=True
    b=m.node_tree.nodes.get("Principled BSDF")
    b.inputs["Base Color"].default_value=(*rgb,1.0)
    b.inputs["Roughness"].default_value=rough
    return m


def image_mat(name,path):
    m=bpy.data.materials.new(name)
    m.use_nodes=True
    n=m.node_tree.nodes
    l=m.node_tree.links
    b=n.get("Principled BSDF")
    t=n.new("ShaderNodeTexImage")
    t.image=bpy.data.images.load(path,check_existing=False)
    t.interpolation='Closest'
    l.new(t.outputs["Color"],b.inputs["Base Color"])
    l.new(t.outputs["Alpha"],b.inputs["Alpha"])
    b.inputs["Roughness"].default_value=0.96
    return m


def box(name,loc,size,material,parent,rot=(0,0,0)):
    bpy.ops.mesh.primitive_cube_add(size=1.0,location=loc,rotation=rot)
    o=bpy.context.object
    o.name=name
    o.scale=size
    bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
    o.data.materials.append(material)
    o.parent=parent
    return o


def chamfer(obj,width=0.018):
    modifier=obj.modifiers.new("SpriteChamfer","BEVEL")
    modifier.width=width
    modifier.segments=1
    modifier.affect='EDGES'
    bpy.context.view_layer.objects.active=obj
    bpy.ops.object.modifier_apply(modifier=modifier.name)
    for poly in obj.data.polygons: poly.use_smooth=False
    return obj


def quad(name,verts,material,parent):
    me=bpy.data.meshes.new(name+"Mesh")
    me.from_pydata(verts,[],[(0,1,2,3)])
    me.update()
    uv=me.uv_layers.new(name="UVMap")
    coords=((0,0),(1,0),(1,1),(0,1))
    for loop in me.loops:
        uv.data[loop.index].uv=coords[loop.vertex_index]
    o=bpy.data.objects.new(name,me)
    bpy.context.collection.objects.link(o)
    o.data.materials.append(material)
    o.parent=parent
    return o


def export_selected(root,path):
    bpy.ops.object.select_all(action='DESELECT')
    root.select_set(True)
    for child in root.children_recursive: child.select_set(True)
    bpy.context.view_layer.objects.active=root
    bpy.ops.export_scene.gltf(filepath=path,export_format='GLB',use_selection=True,export_apply=True)


def build_sign():
    clear_scene()
    root=bpy.data.objects.new("LittlerootSign",None)
    bpy.context.collection.objects.link(root)
    dark=mat("SignFrame",(0.20,0.23,0.34))
    post=mat("SignPost",(0.25,0.20,0.18))
    back=mat("SignBack",(0.40,0.43,0.50))
    face=image_mat("SignPixels",os.path.join(ROOT,"local_assets","metatile_003.png"))
    box("Board",(0,0,0.72),(0.78,0.13,0.66),back,root)
    box("TopFrame",(0,-0.14,1.35),(0.90,0.10,0.10),dark,root)
    box("BottomFrame",(0,-0.14,0.09+0.72-0.66),(0.90,0.10,0.10),dark,root)
    box("LeftFrame",(-0.82,-0.14,0.72),(0.10,0.10,0.66),dark,root)
    box("RightFrame",(0.82,-0.14,0.72),(0.10,0.10,0.66),dark,root)
    box("LeftPost",(-0.55,0,0.18),(0.10,0.10,0.36),post,root)
    box("RightPost",(0.55,0,0.18),(0.10,0.10,0.36),post,root)
    quad("PixelFace",[(-0.72,-0.145,0.14),(0.72,-0.145,0.14),(0.72,-0.145,1.30),(-0.72,-0.145,1.30)],face,root)
    export_selected(root,os.path.join(OUT,"littleroot_sign.glb"))
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(SRC,"littleroot_sign.blend"))
    return root


def flower_head(root,x,y,z,scale,red,pink,cream,green):
    bpy.ops.mesh.primitive_cylinder_add(vertices=6,radius=0.038*scale,depth=0.30*scale,location=(x,y,z-0.15*scale))
    stem=bpy.context.object
    stem.name="Stem"
    stem.data.materials.append(green)
    stem.parent=root
    for poly in stem.data.polygons: poly.use_smooth=False
    petals=[
        (-0.105,0.0,(0.115,0.070,0.045),pink),
        (0.105,0.0,(0.115,0.070,0.045),red),
        (0.0,-0.105,(0.070,0.115,0.045),cream),
        (0.0,0.105,(0.070,0.115,0.045),cream),
    ]
    for dx,dy,size,material in petals:
        petal=box("Petal",(x+dx*scale,y+dy*scale,z),tuple(v*scale for v in size),material,root)
        chamfer(petal,0.018*scale)
    center=box("FlowerCenter",(x,y,z+0.026*scale),(0.055*scale,0.055*scale,0.055*scale),red,root)
    chamfer(center,0.012*scale)
    leaf_l=box("LeafL",(x-0.10*scale,y+0.03*scale,z-0.15*scale),(0.10*scale,0.038*scale,0.035*scale),green,root,rot=(0,math.radians(16),math.radians(-28)))
    leaf_r=box("LeafR",(x+0.10*scale,y-0.02*scale,z-0.13*scale),(0.10*scale,0.038*scale,0.035*scale),green,root,rot=(0,math.radians(-13),math.radians(28)))
    chamfer(leaf_l,0.012*scale)
    chamfer(leaf_r,0.012*scale)

def build_flowers():
    clear_scene()
    root=bpy.data.objects.new("LittlerootFlowers",None)
    bpy.context.collection.objects.link(root)
    red=mat("FlowerRed",(0.70,0.10,0.18))
    pink=mat("FlowerPink",(0.92,0.42,0.35))
    cream=mat("FlowerCream",(1.00,0.68,0.48))
    green=mat("FlowerGreen",(0.12,0.38,0.06))
    flower_head(root,-0.26,0.08,0.42,1.00,red,pink,cream,green)
    flower_head(root,0.25,0.02,0.39,0.92,red,pink,cream,green)
    flower_head(root,0.02,0.28,0.34,0.78,red,pink,cream,green)
    export_selected(root,os.path.join(OUT,"littleroot_flowers.glb"))
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(SRC,"littleroot_flowers.blend"))
    return root


def aim(obj,target):
    obj.rotation_euler=(Vector(target)-obj.location).to_track_quat('-Z','Y').to_euler()


def render_turntable(root,label,ortho_scale,target_z):
    ground=mat("QAGround",(0.20,0.24,0.22))
    bpy.ops.mesh.primitive_plane_add(size=6.0,location=(0,0,-0.012))
    bpy.context.object.data.materials.append(ground)
    bpy.ops.object.light_add(type='AREA',location=(-3,-4,5))
    key=bpy.context.object
    key.data.energy=620.0
    key.data.size=4.0
    bpy.ops.object.light_add(type='AREA',location=(3,2,3))
    fill=bpy.context.object
    fill.data.energy=220.0
    fill.data.size=3.0
    bpy.ops.object.camera_add(location=(3.8,-4.6,2.8))
    cam=bpy.context.object
    cam.data.type='ORTHO'
    cam.data.ortho_scale=ortho_scale
    bpy.context.scene.camera=cam
    scene=bpy.context.scene
    scene.render.engine='BLENDER_EEVEE_NEXT'
    scene.render.resolution_x=512
    scene.render.resolution_y=512
    scene.render.resolution_percentage=100
    scene.render.image_settings.file_format='PNG'
    scene.view_settings.look='AgX - Medium High Contrast'
    for i in range(8):
        a=math.radians(i*45.0)
        cam.location=(math.sin(a)*4.8,-math.cos(a)*4.8,2.7)
        aim(cam,(0,0,target_z))
        scene.render.filepath=os.path.join(QA,f"{label}_turntable_{i:02d}.png")
        bpy.ops.render.render(write_still=True)

sign=build_sign()
render_turntable(sign,"littleroot_sign",3.0,0.72)
flowers=build_flowers()
render_turntable(flowers,"littleroot_flowers",2.1,0.25)
print("PROPS_DONE")
