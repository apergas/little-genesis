"""Generate house.blend and house.glb. Run with Blender in background."""
import bpy, math, random, os
from mathutils import Vector
from math import sin, cos, pi
from pathlib import Path
random.seed(8)
base = Path(__file__).resolve().parents[2]
bpy.ops.object.select_all(action='SELECT')
bpy.ops.object.delete(use_global=False)
for mat in bpy.data.materials:
    bpy.data.materials.remove(mat)
palette = {
 'plaster':'F3D9A5', 'timber':'694127', 'edge':'93552C',
 'tile':'D66527', 'tilelight':'ED8032', 'tiledark':'B95020',
 'stone':'A69A88', 'stonelight':'C9B89D', 'mortar':'796E60',
 'glass':'F6AC39', 'gold':'D5A13C', 'iron':'403831',
 'leaf':'56843A', 'flower':'D83D27', 'soil':'60452D'
}
mats={}
for name, hx in palette.items():
    rgb=[int(hx[i:i+2],16)/255 for i in (0,2,4)]
    rgb=[v/12.92 if v<0.04045 else ((v+0.055)/1.055)**2.4 for v in rgb]
    m=bpy.data.materials.new(name)
    m.diffuse_color=(*rgb,1)
    m.use_nodes=True
    p=m.node_tree.nodes.get('Principled BSDF')
    p.inputs['Base Color'].default_value=(*rgb,1)
    p.inputs['Roughness'].default_value=.78
    if name=='glass':
        p.inputs['Emission Color'].default_value=(*rgb,1)
        p.inputs['Emission Strength'].default_value=.35
    if name in ('gold','iron'):
        p.inputs['Metallic'].default_value=.55
    mats[name]=m
parts=[]
def finish(o,mat):
    o.data.materials.clear()
    o.data.materials.append(mats[mat])
    parts.append(o)
    return o
def cube(pos,dim,mat,rot=None):
    bpy.ops.mesh.primitive_cube_add(size=1,location=pos)
    o=bpy.context.object
    o.scale=dim
    bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
    if rot: o.rotation_euler=rot
    return finish(o,mat)
def mesh(verts,faces,mat):
    data=bpy.data.meshes.new(mat)
    data.from_pydata(verts,[],faces); data.update()
    o=bpy.data.objects.new(mat,data); bpy.context.collection.objects.link(o)
    return finish(o,mat)
def beam(a,b,w,d,mat):
    a,b=Vector(a),Vector(b)
    o=cube((a+b)/2,(w,d,(b-a).length),mat)
    o.rotation_euler=(b-a).to_track_quat('Z','Y').to_euler()
    return o
def ico(pos,scale,mat):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=1,radius=1,location=pos)
    o=bpy.context.object; o.scale=scale
    bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
    return finish(o,mat)
def cyl(pos,r,depth,mat,n=8):
    bpy.ops.mesh.primitive_cone_add(vertices=n,radius1=r,radius2=r,depth=depth,location=pos)
    return finish(bpy.context.object,mat)
# Foundation and coursed stone facing
cube((0,0,.13),(2.83,2.28,.26),'mortar')
for y in (-1.12,1.12):
    for i in range(7):
        cube((-1.21+i*.403,y,.16),(.385,.16,.28),random.choice(['stone','stonelight']))
for x in (-1.39,1.39):
    for i in range(5):
        cube((x,-.87+i*.435,.16),(.15,.417,.28),random.choice(['stone','stonelight']))
cube((0,0,1.03),(2.62,2.08,1.53),'plaster')
# Solid gable prism
mesh([(-1.31,-1.04,1.78),(1.31,-1.04,1.78),(0,-1.04,2.72),
      (-1.31,1.04,1.78),(1.31,1.04,1.78),(0,1.04,2.72)],
     [(0,1,2),(5,4,3),(0,3,4,1),(0,2,5,3),(1,4,5,2)],'plaster')
for y in (-1.065,1.065):
    cube((0,y,1.79),(2.7,.12,.13),'timber')
    beam((0,y,1.83),(0,y,2.65),.115,.12,'timber')
    for s in (-1,1):
        beam((s*1.35,y,1.78),(0,y,2.76),.13,.14,'timber')
        beam((s*.72,y,1.85),(s*.14,y,2.29),.075,.1,'edge')
        cube((s*1.25,y,1.02),(.13,.13,1.49),'timber')
for x in (-1.31,1.31):
    cube((x,0,1.78),(.13,2.28,.14),'timber')
    cube((x,0,.34),(.1,2.13,.1),'edge')
# Sloped roof deck and individually staggered overlapping shingles
angle=math.atan2(.98,1.48)
slope=math.hypot(.98,1.48)
for side in (-1,1):
    rot=(0,side*angle,0)
    cube((side*.74,0,2.27),(slope,2.61,.12),'tiledark',rot)
    for row in range(4):
        t=(row+.5)/4
        x=side*1.48*t
        z=2.76-.98*t+.095
        # each row has a tiny pitch change to lift its downhill edge
        edges=[-1.32]
        step=.53
        start=-1.32+(step/2 if row%2 else step)
        while start<1.319:
            edges.append(start); start+=step
        edges.append(1.32)
        for a,b in zip(edges,edges[1:]):
            cube((x,(a+b)/2,z),(slope/4+.055,b-a-.012,.065),
                 random.choice(['tile','tile','tilelight']), (0,side*(angle-.055),0))
for i in range(6):
    cube((0,-1.1+i*.44,2.84),(.23,.435,.15),'tilelight')
# Front door arch in local x,z plane, extrusion along y
def panel(poly,y,depth,mat):
    n=len(poly)
    vs=[(x,yy,z) for yy in (y,y+depth) for x,z in poly]
    fs=[tuple(range(n)),tuple(range(2*n-1,n-1,-1))]
    fs += [(i,i+n,(i+1)%n+n,(i+1)%n) for i in range(n)]
    mesh(vs,fs,mat)
def arch(w,bottom,spring):
    return [(-w,bottom),(w,bottom)]+[(w*cos(i*pi/6),spring+w*sin(i*pi/6)) for i in range(7)]
panel(arch(.40,.27,1.13),-1.18,.12,'timber')
panel(arch(.32,.28,1.12),-1.205,.035,'edge')
for x in (-.235,-.078,.078,.235):
    top=1.12+math.sqrt(max(0,.32**2-x*x))
    cube((x,-1.228,(.30+top)/2),(.14,.035,top-.30),'edge')
for z in (.52,1.0):
    cube((0,-1.255,z),(.58,.035,.055),'timber')
ico((.22,-1.31,.86),(.065,.065,.065),'gold')
cube((0,-1.34,.19),(.94,.47,.18),'stonelight')
cube((0,-1.59,.08),(1.12,.34,.16),'stone')
# Windows in facade-local coordinates, local front faces -Y
def window(origin,theta=0,flowers=True):
    ox,oy,oz=origin
    def point(x,y,z):
        return (ox+x*cos(theta)-y*sin(theta),oy+x*sin(theta)+y*cos(theta),oz+z)
    def block(x,y,z,dim,mat):
        cube(point(x,y,z),dim,mat,(0,0,theta))
    block(0,-.045,0,(.49,.11,.58),'timber')
    block(0,-.11,0,(.365,.04,.45),'glass')
    block(0,-.145,0,(.035,.035,.47),'edge')
    block(0,-.145,0,(.39,.035,.035),'edge')
    block(0,-.10,.29,(.56,.16,.065),'edge')
    if flowers:
        block(0,-.19,-.32,(.55,.25,.16),'edge')
        block(0,-.19,-.231,(.48,.20,.025),'soil')
        for x in (-.17,0,.17):
            ico(point(x,-.20,-.18),(.10,.09,.08),'leaf')
            ico(point(x,-.22,-.105),(.065,.065,.065),'flower')
for x in (-.91,.91):
    window((x,-1.055,1.11))
for y in (-.52,.52):
    window((1.32,y,1.08),pi/2)
    window((-1.32,y,1.08),-pi/2)
window((0,1.055,1.10),pi,False)
# Chimney masonry and cap
cube((.65,.53,2.55),(.39,.40,.77),'mortar')
for k in range(4):
    cube((.65,.53,2.27+k*.17),(.405,.415,.155), 'stone' if k%2 else 'stonelight')
cube((.65,.53,2.91),(.51,.52,.13),'stonelight')
cube((.65,.53,2.982),(.27,.28,.018),'iron')
# Hanging lantern at entrance
beam((-.49,-1.09,1.63),(-.49,-1.36,1.63),.045,.045,'iron')
cube((-.49,-1.36,1.43),(.16,.15,.23),'glass')
cube((-.49,-1.36,1.30),(.19,.18,.045),'iron')
cube((-.49,-1.36,1.56),(.22,.20,.055),'iron')
for x in (-.565,-.415):
    cube((x,-1.44,1.43),(.023,.024,.22),'iron')
# Barrel beside entrance
for k in range(3):
    cyl((1.08,-1.39,.12+k*.14),[.15,.18,.16][k],.145,'edge')
for z,r in ((.13,.17),(.36,.17)):
    cyl((1.08,-1.39,z),r,.035,'iron')
cyl((1.08,-1.39,.475),.15,.025,'timber')
# Join by material and apply transforms, one mesh per material.
groups={mat.name: [o for o in parts if o.data.materials[0]==mat] for mat in mats.values()}
for mat in mats.values():
    group=groups[mat.name]
    if not group: continue
    bpy.ops.object.select_all(action='DESELECT')
    for o in group: o.select_set(True)
    bpy.context.view_layer.objects.active=group[0]
    bpy.ops.object.join()
    o=bpy.context.object
    bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
    o.name=mat.name
bpy.ops.object.select_all(action='DESELECT')
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(base/'art_source/house/house.blend'))
out=base/'game/buildings/house/house.glb'
bpy.ops.export_scene.gltf(filepath=str(out),export_format='GLB',export_cameras=False,export_lights=False)
