"""Render the fixed opening shot with Blender 5 Cycles. No external assets.
blender -b --factory-startup -P tools/title_scene.py -- final
"""
import bpy
import math
import random
import sys
from pathlib import Path
from math import sin, cos, pi, tau
from mathutils import Vector, noise

root = Path(__file__).resolve().parents[1]
art = root / "Spiel" / "art"
final = "final" in sys.argv
rand = random.Random(901)
r = rand.uniform
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.render.engine = "CYCLES"
scene.cycles.samples = 64 if final else 6
scene.cycles.use_denoising = True
scene.cycles.max_bounces = 5
scene.cycles.sample_clamp_indirect = 4
prefs = bpy.context.preferences.addons["cycles"].preferences
if sys.platform == "darwin":
    prefs.compute_device_type = "METAL"
    prefs.get_devices()
    for dev in prefs.devices:
        dev.use = dev.type == "METAL"
    if any(d.use for d in prefs.devices):
        scene.cycles.device = "GPU"
scene.render.resolution_x = 2560 if final else 1120
scene.render.resolution_y = int(scene.render.resolution_x * .625)
scene.render.resolution_percentage = 100
scene.render.image_settings.file_format = "WEBP" if final else "PNG"
scene.render.image_settings.quality = 97
scene.render.filepath = str(art / "title_scene.webp" if final else root / "local" / "title_scene.png")
scene.view_settings.view_transform = "AgX"
scene.view_settings.look = "AgX - Medium High Contrast"
scene.view_settings.exposure = -.32
scene.world = bpy.data.worlds.new("Sky")
scene.world.color = (.125,.194,.295)

def rgb(h):
    return [pow(i / 255,2.2) for i in bytes.fromhex(h)] + [1.]

def paint(name, color, rough=.55, metal=0, image=None, scale=(1,1,1),
          offset=(0,0,0), relief=0, face=False):
    m=bpy.data.materials.new(name)
    nodes=m.node_tree.nodes
    link=m.node_tree.links.new
    shader=nodes.get("Principled BSDF")
    shader.inputs["Base Color"].default_value=rgb(color)
    shader.inputs["Roughness"].default_value=rough
    shader.inputs["Metallic"].default_value=metal
    if image or relief:
        coord=nodes.new("ShaderNodeTexCoord")
        mapping=nodes.new("ShaderNodeMapping")
        link(coord.outputs["UV" if face else "Generated"],mapping.inputs[0])
        mapping.inputs["Scale"].default_value=scale
        mapping.inputs["Location"].default_value=offset
        if image:
            t=nodes.new("ShaderNodeTexImage")
            t.image=bpy.data.images.load(str(art/image),check_existing=True)
            if not face:
                t.projection="BOX"
                t.projection_blend=.28
            link(mapping.outputs[0],t.inputs[0])
            tint=nodes.new("ShaderNodeMixRGB")
            tint.blend_type="MULTIPLY"
            tint.inputs[0].default_value=1
            tint.inputs[2].default_value=rgb(color)
            link(t.outputs[0],tint.inputs[1])
            link(tint.outputs[0],shader.inputs["Base Color"])
        else:
            t=nodes.new("ShaderNodeTexNoise")
            t.inputs["Scale"].default_value=50.
            link(mapping.outputs[0],t.inputs[0])
        if relief:
            bump=nodes.new("ShaderNodeBump")
            bump.inputs["Strength"].default_value=.67
            bump.inputs["Distance"].default_value=relief
            link(t.outputs[0],bump.inputs["Height"])
            link(bump.outputs[0],shader.inputs["Normal"])
    return m

oak=paint("Groove","7c4728",.54,0,"maple.webp")
board=paint("Beech","fffbeb",.47,0,"maple.webp",(1.1,1,1),relief=.021)
stone=paint("Slate","d0f3f2",.84,0,"slate.webp",(1.52,1.52,1.52),(-.26,-.26,0),relief=.036)
brass=paint("Rivets","e9d8b8",.24,.68)
steel=paint("Steel","ccdade",.23,.8)
honed=paint("Bevel","fcffff",.32,.42)
seed=paint("Grain","cc802f")
bark=paint("Rye crust","ffe2bb",.68,0,"backstube.png",(.488,.485,.485),(.006,.505,.005),.054,True)
inside=paint("Crumb","fff6dd",.82,0,"krume.png",(.478,.472,.49),(.007,.514,.006),.034,True)
def finish(o,m,bevel=0):
    if m:o.data.materials.append(m)
    if bevel:
        edge=o.modifiers.new("Edge","BEVEL")
        edge.width=bevel
        edge.segments=4
        edge.harden_normals=True
    return o

def box(loc,size,m,b=0,angle=0):
    bpy.ops.mesh.primitive_cube_add(size=1,location=loc)
    o=bpy.context.object
    o.dimensions=size
    bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
    o.rotation_euler.z=angle
    return finish(o,m,b)

def disc(loc,radius,h,m,b=0,rot=(0,0,0),top=None):
    bpy.ops.mesh.primitive_cone_add(vertices=64,radius1=radius,
        radius2=radius if top is None else top,depth=h,location=loc,rotation=rot)
    return finish(bpy.context.object,m,b)

def mesh(name,verts,faces,materials,indices=None,uv=None):
    data=bpy.data.meshes.new(name)
    data.from_pydata(verts,[],faces)
    o=bpy.data.objects.new(name,data)
    scene.collection.objects.link(o)
    for m in materials:data.materials.append(m)
    if indices is not None:
        layer=data.uv_layers.new()
        for p,index in zip(data.polygons,indices):
            p.material_index=index
            p.use_smooth=True
            for i in p.loop_indices:
                layer.data[i].uv=uv[data.loops[i].vertex_index]
    return o

def aim(o,pt):
    o.rotation_euler=(Vector(pt)-o.location).to_track_quat("-Z","Y").to_euler()

# Narrow pools of light keep the late shift confined to the board.
def spot(loc,target,energy,cone,blend,radius,color):
    bpy.ops.object.light_add(type="SPOT",location=loc)
    light=bpy.context.object
    aim(light,target)
    light.data.energy=energy
    light.data.spot_size=math.radians(cone)
    light.data.spot_blend=blend
    light.data.shadow_soft_size=radius
    light.data.color=rgb(color)[:3]

bpy.ops.object.camera_add(location=(0,-6.45,8.35))
cam=scene.camera=bpy.context.object
aim(cam,(0,0,.44))
cam.data.lens=39
spot((-3.9,3.8,5.3),(1.6,0,.4),3220,78,.82,.13,"96d4ff")
spot((-.4,-3.6,3.9),(1.85,-.8,.85),390,51,.93,.58,"ffefd8")
spot((4.8,1.8,2.7),(2.3,.15,1.),195,72,.8,.26,"ff5334")
spot((5.,-3.1,2.4),(3.3,-1.15,.42),48,55,1.,.51,"bad5ff")
# Cast oblique stripes across the counter from outside the shot.
for i in range(-4,5):
    x=-2.08-.31*i
    y=2.22-.26*i
    slat=box((x,y,3.2),(7,.192,.018),None,angle=-.87)
    slat.visible_camera=False
# A narrow strip reflected by the blade, invisible to the camera.
strip=box((1.67,.43,3.8),(.44,3.,.01),None,angle=-.32)
strip.visible_camera=strip.visible_diffuse=strip.visible_shadow=False
glint=paint("Strip reflection","c9edff")
bsdf=glint.node_tree.nodes.get("Principled BSDF")
bsdf.inputs["Emission Color"].default_value=rgb("d1f6ff")
bsdf.inputs["Emission Strength"].default_value=8.
strip.data.materials.append(glint)
box((0,0,-.25),(22,18,.48),stone,.042)
# Worktop with a maple board and cutting groove.
def local(origin,angle,p):
    return (origin[0]+p[0]*cos(angle)-p[1]*sin(angle),origin[1]+p[0]*sin(angle)+p[1]*cos(angle),origin[2]+p[2])

a=.21
base=(1.73,-.04,.145)
box(base,(5.87,3.91,.307),board,.104,a)
for sign in [-1,1]:
    box(local(base,a,(0,sign*1.76,.152)),(5.47,.018,.004),oak,.001,a)
    box(local(base,a,(sign*2.73,0,.152)),(.018,3.52,.004),oak,.001,a)
# A single continuous dome, cut at three planes. Rings on the cut faces expose
# a narrow caramelised rim around the rye crumb.
def section(start,end,loc,angle,lean):
    v=[];uv=[];f=[];ids=[]
    n=160
    def point(t,k):
        x,z=cos(t),sin(t)
        w=math.sqrt(max(.0005,1-k*k))
        h=w**.63
        px=1.48*x*w*(1-.067*z)
        py=k*1.63
        pz=h*(.51+(.98*z if z>0 else .5*max(-1.,z*1.48)))
        noise_at=Vector((px,py,pz))
        b=noise.fractal(noise_at*5,1,2,4,noise_basis="PERLIN_ORIGINAL")
        s=py-.39*px
        g=sum(math.exp(-((s-.69*j)/.098)**2) for j in [-1,0,1,2])
        d=.024*b+.016*sin(t*8+k*5)+.011*sin(t*15-k*7)
        d+=.065*noise.noise(noise_at*1.1)
        return (px+x*d*w,py,max(0.,pz+d*min(1,pz*4)-g*.096*max(z,0.)))
    def bridge(prev,cur,mat,flip=False):
        for i in range(n):
            j=(i+1)%n
            p=(prev+i,cur+i,cur+j,prev+j)
            f.append(p[::-1] if flip else p)
            ids.append(mat)
    sides=max(5,int((end-start)*114))
    for j in range(sides+1):
        k=start+(end-start)*j/sides
        cur=len(v)
        for i in range(n):
            t=tau*i/n
            p=point(t,k)
            v.append(p)
            uv.append((.5+.303*p[0],.49+.46*k))
        if j:bridge(cur-n,cur,0)
    for k in [start,end]:
        cur=len(v)
        for s in [1.,.992,.968,.948,.93,.8,.58,.32,.001]:
            prev=cur
            cur=len(v)
            w=math.sqrt(max(.0005,1-k*k))
            for i in range(n):
                t=tau*i/n
                x,y,z=point(t,k)
                v.append((x*s,y,.61*w**.63*(1-s)+s*z))
                uv.append((.5+x*s*.313,.22+v[-1][2]*.34))
            if s<1:bridge(prev,cur,int(s<.947),k==start)
    obj=mesh("Bauernbrot",v,f,[bark,inside],ids,uv)
    obj.rotation_euler=(-lean,0,angle)
    obj.location=(loc[0],loc[1],.303-min((obj.rotation_euler.to_matrix()@Vector(p)).z for p in v))

section(-.068,1.,(2.23,.50),-.49,0)
section(-.188,-.094,(2.13,.355),-.49,.11)
section(-.308,-.214,(1.92,.124),-.49,.26)
section(-.428,-.334,(1.56,-.155),-.46,.48)
# Steel serrated bread knife with an oiled walnut handle and brass rivets.
handle=paint("Knife handle","6c3420",.3,0,"maple.webp",relief=.012)
ka=.226
ko=(2.64,-1.349,.37)
def knife(p):return local(ko,ka,p)
box(knife((.77,0,.033)),(1.58,.34,.18),handle,.088,ka)
box(knife((.04,0,.036)),(.135,.343,.193),steel,.023,ka)
for x in [.27,.85,1.32]:disc(knife((x,.0,.122)),.045,.011,brass,.005)
# Straight scalloped cutting edge. Round down only the spine at the nose.
def blade_point(x,y,bevel=0):
    return knife((x,y,.018+x*.022-bevel))

teeth=33
length=2.93
edge=[]
bevel=[]
for i in range(teeth*8+1):
    x=-length*i/(teeth*8)
    scallop=.019*math.sqrt(max(0,1-((i%8)/4-1)**2))
    edge.append(blade_point(x,-.195+scallop,.009))
    bevel.append(blade_point(x,-.15+1.6*scallop))
spine=[blade_point(-length+.33*(1-cos(pi*i/48)), -.15+.322*sin(pi*i/48)) for i in range(1,25)]
profile=bevel+spine+[blade_point(.025,.172)]
# Body and scallop grind are separate surfaces to catch different reflections.
o=mesh("Steel",profile,[list(reversed(range(len(profile))))],[steel])
o.modifiers.new("Spine","SOLIDIFY").thickness=.016
n=len(edge)
mesh("Scallops",bevel+edge,[(i,i+1,i+1+n,i+n) for i in range(n-1)],[honed])
# Scattered crumbs. Use one mesh to avoid thousands of scene objects.
v=[];f=[]
for i in range(850):
    p=(r(-2.6,2.6),r(-1.72,1.7),.155)
    size=.039*rand.random()**3+.003
    start=len(v)
    for j in range(6):
        v.append(local(base,a,(p[0]+size*cos(tau*j/6),p[1]+size*sin(tau*j/6),p[2])))
    v.append(local(base,a,(p[0],p[1],p[2]+size*r(.28,1.3))))
    for j in range(6):f.append((start+j,start+(j+1)%6,start+6))
mesh("Loose crumb",v,f,[seed])
bpy.ops.render.render(write_still=True)
