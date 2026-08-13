import bpy
import math
import os
from mathutils import Vector

ROOT = r"C:\Users\Alihan & Maaike\Desktop\Emerald2.5D"
REF = os.path.join(ROOT,"local_assets","qa","buildings")
OUT = os.path.join(ROOT,"assets","3d","buildings","birch_lab.glb")
SRC = os.path.join(ROOT,"local_assets","blender_sources","birch_lab.blend")
QA = os.path.join(ROOT,"local_assets","qa","buildings")
W, D = 6.65, 4.25
WALL_H, RIDGE_H = 1.72, 2.16
for obj in list(bpy.data.objects):
    bpy.data.objects.remove(obj,do_unlink=True)


def mat(name,rgb,rough=0.94):
    m=bpy.data.materials.new(name)
    m.diffuse_color=(*rgb,1.0)
    m.use_nodes=True
    b=m.node_tree.nodes.get("Principled BSDF")
    b.inputs["Base Color"].default_value=(*rgb,1.0)
    b.inputs["Roughness"].default_value=rough
    return m


def image_mat(path):
    m=bpy.data.materials.new("FrontPixels")
    m.use_nodes=True
    n=m.node_tree.nodes
    l=m.node_tree.links
    b=n.get("Principled BSDF")
    t=n.new("ShaderNodeTexImage")
    t.image=bpy.data.images.load(path,check_existing=False)
    t.interpolation='Closest'
    l.new(t.outputs["Color"],b.inputs["Base Color"])
    b.inputs["Roughness"].default_value=0.96
    return m


def box(name,loc,size,material,parent,rot_x=0.0):
    bpy.ops.mesh.primitive_cube_add(size=1.0,location=loc)
    o=bpy.context.object
    o.name=name
    o.scale=size
    bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
    o.rotation_euler.x=rot_x
    o.data.materials.append(material)
    o.parent=parent
    return o


def quad(name,verts,material,parent):
    me=bpy.data.meshes.new(name+"Mesh")
    me.from_pydata(verts,[],[(0,1,2,3)])
    me.update()
    uv=me.uv_layers.new(name="UVMap")
    uvv=((0,0),(1,0),(1,1),(0,1))
    for loop in me.loops:
        uv.data[loop.index].uv=uvv[loop.vertex_index]
    o=bpy.data.objects.new(name,me)
    bpy.context.collection.objects.link(o)
    o.data.materials.append(material)
    o.parent=parent
    return o


def tri(name,verts,material,parent):
    me=bpy.data.meshes.new(name+"Mesh")
    me.from_pydata(verts,[],[(0,1,2)])
    me.update()
    o=bpy.data.objects.new(name,me)
    bpy.context.collection.objects.link(o)
    o.data.materials.append(material)
    o.parent=parent
    return o
wall=mat("Wall",(0.73,0.73,0.62))
beam=mat("Beam",(0.31,0.32,0.42))
roof=mat("Roof",(0.35,0.40,0.22))
roof_hi=mat("RoofHighlight",(0.50,0.55,0.30))
roof_dark=mat("RoofSeam",(0.27,0.29,0.34))
glass=mat("Glass",(0.23,0.58,0.65),0.34)
vent_light=mat("VentLight",(0.68,0.71,0.82))
vent_dark=mat("VentDark",(0.27,0.30,0.40))
front_mat=image_mat(os.path.join(REF,"birch_lab_front.png"))
root=bpy.data.objects.new("BirchLab",None)
bpy.context.collection.objects.link(root)
box("WallBody",(0,0,WALL_H*0.5),(W,D,WALL_H),wall,root)
quad("FrontPixels",[
    (-W/2,-D/2-0.012,0),(W/2,-D/2-0.012,0),
    (W/2,-D/2-0.012,WALL_H),(-W/2,-D/2-0.012,WALL_H)
],front_mat,root)
for x in (-W/2,W/2):
    for y in (-D/2,D/2):
        box("CornerPost",(x,y,WALL_H*0.5),(0.11,0.11,WALL_H+0.06),beam,root)
dy=D*0.5+0.20
rise=RIDGE_H-WALL_H
angle=math.atan2(rise,dy)
width=W+0.34
quad("RoofFront",[
    (-width/2,-dy,WALL_H),(width/2,-dy,WALL_H),
    (width/2,0,RIDGE_H),(-width/2,0,RIDGE_H)
],roof,root)
quad("RoofBack",[
    (-width/2,0,RIDGE_H),(width/2,0,RIDGE_H),
    (width/2,dy,WALL_H),(-width/2,dy,WALL_H)
],roof,root)
tri("GableEast",[(W/2,-D/2,WALL_H),(W/2,D/2,WALL_H),(W/2,0,RIDGE_H)],wall,root)
tri("GableWest",[(-W/2,D/2,WALL_H),(-W/2,-D/2,WALL_H),(-W/2,0,RIDGE_H)],wall,root)
slope_len=math.sqrt(dy*dy+rise*rise)
for side in (-1,1):
    rot=angle if side<0 else -angle
    cy=side*dy*0.5
    cz=WALL_H+rise*0.5+0.035
    for col in range(1,10):
        x=-width/2+col*width/10.0
        box("RoofRib",(x,cy,cz),(0.055,slope_len,0.035),roof_dark,root,rot)
    for row in range(1,4):
        t=row/4.0
        y=side*dy*(1.0-t)
        z=WALL_H+rise*t+0.040
        box("RoofCrossSeam",(0,y,z),(width,0.055,0.035),roof_hi,root,rot)
box("RoofRidge",(0,0,RIDGE_H+0.045),(width+0.18,0.13,0.10),roof_dark,root)
box("FrontEave",(0,-dy,WALL_H),(width+0.18,0.11,0.12),roof_dark,root)
box("BackEave",(0,dy,WALL_H),(width+0.18,0.11,0.12),roof_dark,root)
vent_x,vent_y=-1.85,-0.46
vent_t=1.0-abs(vent_y)/dy
vent_z=WALL_H+rise*vent_t
box("VentBase",(vent_x,vent_y,vent_z+0.055),(1.20,1.02,0.11),vent_dark,root)
bpy.ops.mesh.primitive_cylinder_add(vertices=16,radius=0.53,depth=0.22,location=(vent_x,vent_y,vent_z+0.21))
vc=bpy.context.object
vc.name="RoofVentOuter"
vc.data.materials.append(vent_light)
vc.parent=root
for p in vc.data.polygons:p.use_smooth=False
bpy.ops.mesh.primitive_cylinder_add(vertices=16,radius=0.31,depth=0.25,location=(vent_x,vent_y,vent_z+0.29))
vi=bpy.context.object
vi.name="RoofVentInner"
vi.data.materials.append(vent_dark)
vi.parent=root
for p in vi.data.polygons:p.use_smooth=False
for sx in (-1,1):
    x=sx*(W/2+0.015)
    box("SideTopBeam",(x,0,WALL_H-0.16),(0.10,D,0.10),beam,root)
    box("SideBottomBeam",(x,0,0.10),(0.10,D,0.10),beam,root)
    for y in (-1.25,0.0,1.25):
        box("SideStud",(x,y,0.85),(0.10,0.10,1.35),beam,root)
    for y in (-0.68,0.68):
        box("SideWindowFrame",(x+sx*0.02,y,0.94),(0.09,0.66,0.55),beam,root)
        box("SideWindowGlass",(x+sx*0.03,y,0.94),(0.10,0.45,0.32),glass,root)
box("BackTopBeam",(0,D/2+0.015,WALL_H-0.16),(W,0.10,0.10),beam,root)
box("BackBottomBeam",(0,D/2+0.015,0.10),(W,0.10,0.10),beam,root)
for x in (-2.3,-0.8,0.8,2.3):
    box("BackStud",(x,D/2+0.018,0.86),(0.10,0.10,1.35),beam,root)
for x in (-1.55,0.0,1.55):
    box("BackWindowFrame",(x,D/2+0.028,0.96),(0.90,0.09,0.55),beam,root)
    box("BackWindowGlass",(x,D/2+0.038,0.96),(0.64,0.10,0.32),glass,root)
bpy.ops.object.select_all(action='DESELECT')
root.select_set(True)
for child in root.children_recursive: child.select_set(True)
bpy.context.view_layer.objects.active=root
bpy.ops.export_scene.gltf(filepath=OUT,export_format='GLB',use_selection=True,export_apply=True)
bpy.ops.wm.save_as_mainfile(filepath=SRC)
ground=mat("QAGround",(0.20,0.24,0.22))
bpy.ops.mesh.primitive_plane_add(size=14.0,location=(0,0,-0.015))
bpy.context.object.data.materials.append(ground)
bpy.ops.object.light_add(type='AREA',location=(-5,-6,7))
key=bpy.context.object
key.data.energy=760.0
key.data.size=5.0
bpy.ops.object.light_add(type='AREA',location=(5,2,4))
fill=bpy.context.object
fill.data.energy=260.0
fill.data.size=4.0
bpy.ops.object.light_add(type='SUN',location=(0,0,6))
sun=bpy.context.object
sun.rotation_euler=(math.radians(32),math.radians(-20),math.radians(28))
sun.data.energy=1.0
bpy.ops.object.camera_add(location=(8,-10,6))
cam=bpy.context.object
cam.data.type='ORTHO'
cam.data.ortho_scale=8.7
bpy.context.scene.camera=cam
scene=bpy.context.scene
scene.render.engine='BLENDER_EEVEE_NEXT'
scene.render.resolution_x=640
scene.render.resolution_y=512
scene.render.resolution_percentage=100
scene.render.image_settings.file_format='PNG'
scene.view_settings.look='AgX - Medium High Contrast'
def aim(o,target):
    o.rotation_euler=(Vector(target)-o.location).to_track_quat('-Z','Y').to_euler()

radius=11.2
target=(0,0,1.15)
for i in range(8):
    a=math.radians(i*45.0)
    cam.location=(math.sin(a)*radius,-math.cos(a)*radius,6.0)
    aim(cam,target)
    scene.render.filepath=os.path.join(QA,f"birch_lab_turntable_{i:02d}.png")
    bpy.ops.render.render(write_still=True)
print("BIRCH_LAB_GLB="+OUT)
