"""Blender background renderer for the Lazaret. Run from repo root:
blender -b -P scripts/tools/lazaret.py -- medbay generator
Outputs 2560×1440 lighting and placement guides to temp/act for AI painting. Never ship these as final colour plates. Never writes to rooms or modifies the depth pass.
"""
import json
import math
import sys
from pathlib import Path

import bpy
import numpy as np
from mathutils import Vector

sys.path.insert(0, str(Path(__file__).parent))
import build_room as room
from clearance import Clearance, audit

ROOT = Path.cwd()
MAPS = ROOT / 'assets/source/lazaret'
OUT = ROOT / 'temp/act'
SHEETS = ['shell', 'machine', 'clinic', 'systems', 'service', 'detail', 'ward', 'ops']
# Slots 0..3 per sheet in reading order. Crops are UV windows within a tile.
WINDOW = {36:(28,.032,.17,.97,.9),37:(29,.181,0,.81,1),38:(30,0,0,1,1),39:(31,0,0,1,1),
          32:(24,0,0,1,1),33:(25,0,0,1,1),34:(26,0,0,1,1),35:(27,0,0,1,1),
          24:(10, .02,.01,.98,.545), 25:(0,.06,.24,.92,.78),
          26:(3,.02,.78,.98,.98), 27:(11,.47,.12,.93,.8),
          28:(12,.04,.235,.96,.81), 29:(14,.15,0,.849,1),
          30:(6,.01,.83,.99,.99), 31:(8,.1,.16,.3,.85)}
SLOT = {
    'cell':21,'relay_cage':21,'gate_controls':12,'terminal':4,'terminal_screen':28,
    'log_terminal':12,'monitors':4,'monitor_glow':28,'panel':12,'key_switch':12,
    'map':23,'diagram':23,'note_board':23,'clipboard':23,'log_pad':28,
    'banner':0,'logo':0,'sign_b4':0,'mark_b4':0,'lift_doors':1,'shutter':15,
    'alcove':4,'ducts_e':6,'feeds':6,'trays':6,'conduit':30,'camera':4,
    'racks':22,'vests':19,'lockers':8,'window':13,'obs_window':13,'fridges':8,
    'hoods':9,'drug_cabinet':9,'safe':8,'hose':8,'crates':7,'booth':24,
    'cart':7,'trolley':24,'barricade':7,'bodies':27,'guard':27,'insulation':27,
    'drain':18,'grate':18,'grille':18,'catwalk':18,'landing':18,'raised_floor':2,
    'plant':25,'ladder':21,'glass_floor':2,'smear':2,'puddle':2,'lever_plate':31,
    'landing_post':0,'benches':31,'station':24,'desk':24,'table':24,'bench':24,
}
SEALED_PANELS = {'shut_cold_store':'COLD STORE','shut_lab4b':'LAB 4B',
                 'shut_showers':'SHOWERS','shut_offices':'OFFICES','shut_records':'RECORDS'}


def tile_for(name, top, width, height, short):
    if name=='plant': return 31 if top else 37
    if name=='monitor_glow': return 36
    if top and name in ('bench_0','bench_3','station','desk','gate_controls'): return 38
    if name.startswith('wall'): return 0
    if name == 'floor': return 2
    if name == 'ceiling': return 3
    if name.startswith('door_'): return 1 if width > .25 else 31
    if name in SEALED_PANELS: return 25 if width > .25 else 31
    if name.startswith('shut_'): return 15 if width > .25 else 31
    if name.startswith('flight_'): return 20 if top else 25
    if name.startswith('vat_'): return 31 if top else 7
    if name.startswith('sandbags'): return 17
    if name.startswith('pipes'): return 30 if height < .5 else 6
    if name.startswith('flood'): return 3
    if name.startswith('gen_'): return 26 if top else 5
    if name.startswith('rack_'): return 26 if top else 4
    if name.startswith('curtain'): return 27
    if name.startswith(('bed_', 'bunk_', 'photo_bunk','gurney')):
        if top: return 11 if height < 1 else 25
        if width < 1.15: return 32
        return 16 if height > 1 else 35
    if name.startswith('drawer_'): return 8 if not top and not short else 31
    if name.startswith('table_'): return 34 if top else 8
    if name.startswith('bench_') or name.startswith('shelf_'):
        return 25 if top or short else (9 if name.startswith('shelf') else 24)
    if name in ('station','desk','table','bench','booth','trolley','cart','racks',
                'monitors','drug_cabinet','fridges','hoods','lockers','cell') and (top or short):
        return 31 if name in ('cart','racks','monitors','cell') else 25
    if width < .14 and height > .5: return 31
    return SLOT.get(name,25)


def surface(tile, name, cache):
    special = name if name in ('floor','wall','smear','puddle','hose','bodies','guard','glass_floor','plant','banner') else ''
    key = tile, special
    if key in cache: return cache[key]
    m = room.material(str(key),(.3,.3,.3))
    cache[key] = m
    nodes = m.node_tree.nodes
    link = m.node_tree.links.new
    def node(t): return nodes.new('ShaderNode'+t)
    bs = nodes.get('Principled BSDF')
    slot,x,y,X,Y = WINDOW.get(tile,(tile,0,0,1,1))
    coord = node('TexCoord')
    frac = node('VectorMath')
    frac.operation = 'FRACTION'
    link(coord.outputs['UV'], frac.inputs[0])
    uv = node('VectorMath')
    uv.operation = 'MULTIPLY_ADD'
    link(frac.outputs[0],uv.inputs[0])
    uv.inputs[1].default_value = ((X-x)*.494,(Y-y)*.494,1)
    uv.inputs[2].default_value = (.003+.5*(slot%2)+x*.494,.003+.5*(1-slot%4//2)+y*.494,0)
    tex = node('TexImage')
    tex.image = bpy.data.images.load(str(MAPS/(SHEETS[slot//4]+'.png')),check_existing=True)
    link(uv.outputs[0],tex.inputs[0])
    color = tex.outputs[0]
    tint = {'hose':(.9,.06,.04),'smear':(.55,.026,.014),'guard':(.085,.12,.135),
            'bodies':(.105,.121,.133),'plant':(.86,.95,1),'banner':(.07,.12,.19),
            'glass_floor':(.3,.54,.56),'puddle':(.44,.55,.57)}.get(special,(.87,.94,1))
    mult = node('VectorMath')
    mult.operation = 'MULTIPLY'
    link(color,mult.inputs[0])
    mult.inputs[1].default_value = tint
    link(mult.outputs[0],bs.inputs['Base Color'])
    bs.inputs['Metallic'].default_value = .38 if tile in (4,5,6,7,8,18,20,26,30,31) else .11
    noise = node('TexNoise')
    link(coord.outputs['Object'],noise.inputs[0])
    noise.inputs['Scale'].default_value = 4
    noise.inputs['Detail'].default_value = 6
    rough = node('Math')
    rough.operation = 'MULTIPLY_ADD'
    link(noise.outputs[0],rough.inputs[0])
    rough.inputs[1].default_value = .33
    rough.inputs[2].default_value = .005 if name in ('puddle','glass_floor') else (.098 if tile==2 else .235)
    link(rough.outputs[0],bs.inputs['Roughness'])
    bump = node('Bump')
    bump.inputs['Strength'].default_value = .28
    bump.inputs['Distance'].default_value = .022 if tile!=2 else .004
    link(color,bump.inputs['Height'])
    link(bump.outputs[0],bs.inputs['Normal'])
    if name in ('smear','puddle'):
        # Feather the decal within its original outline.
        distance=node('VectorMath')
        distance.operation='DISTANCE'
        distance.inputs[1].default_value=(.5,.5,0)
        link(coord.outputs['UV'],distance.inputs[0])
        threshold=node('Math')
        threshold.operation='MULTIPLY'
        threshold.inputs[1].default_value=.67 if name=='puddle' else .48
        link(noise.outputs[0],threshold.inputs[0])
        inside=node('Math')
        inside.operation='LESS_THAN'
        link(distance.outputs[1],inside.inputs[0])
        link(threshold.outputs[0],inside.inputs[1])
        transparent=node('BsdfTransparent')
        mix=node('MixShader')
        link(inside.outputs[0],mix.inputs[0])
        link(transparent.outputs[0],mix.inputs[1])
        link(bs.outputs[0],mix.inputs[2])
        link(mix.outputs[0],nodes.get('Material Output').inputs[0])
    if tile in (1,3,4,5,8,9,12,13,15,16,28,29,32,33,36):
        sep = node('SeparateColor')
        link(color,sep.inputs[0])
        def op(fn,a,b):
            t=node('Math')
            t.operation=fn
            link(a,t.inputs[0])
            if isinstance(b,float): t.inputs[1].default_value=b
            else: link(b,t.inputs[1])
            return t.outputs[0]
        r,g,b = sep.outputs[:3]
        signal = op('MAXIMUM',op('SUBTRACT',b,r),op('SUBTRACT',g,r))
        if tile in (8,15): signal=op('SUBTRACT',r,g)
        if tile==3: signal=op('SUBTRACT',g,.52)
        light = op('MULTIPLY',op('MAXIMUM',op('SUBTRACT',signal,.09),0.),15. if tile!=29 else 3.)
        link(light,bs.inputs['Emission Strength'])
        link(color,bs.inputs['Emission Color'])
    return m

def decorate(o, cache):
    name=o.name
    mesh=o.data
    if name in ('smear','puddle'):
        # These are thin decals. The coplanar underside interferes with the floor.
        face=next(f for f in mesh.polygons if f.normal.z>.99)
        corners=[mesh.vertices[i].co.copy() for i in face.vertices]
        mesh.clear_geometry()
        mesh.from_pydata(corners,[],[(0,1,2,3)])
        mesh.update()
        o.visible_shadow=False
    mesh.materials.clear()
    uv=mesh.uv_layers.new()
    dims=[max(v.co[i] for v in mesh.vertices)-min(v.co[i] for v in mesh.vertices) for i in range(3)]
    for poly in mesh.polygons:
        n=poly.normal
        top=abs(n.z)>.1
        verts=[mesh.vertices[i].co for i in poly.vertices]
        right=Vector((-n.y,n.x,0)).normalized()
        up=n.cross(right)
        if abs(n.z)>.999:
            right=Vector((1,0,0))
            up=Vector((0,1,0))
            if dims[1]>dims[0] and name.startswith(('bed','bunk','photo','gurney','pipe','duct','conduit','catwalk')):
                right,up=-up,right
        u=[p.dot(right) for p in verts]
        v=[p.dot(up) for p in verts]
        w,h=max(u)-min(u),max(v)-min(v)
        short=w < max(dims[:2])*.72
        t=tile_for(name,top,w,dims[2],short)
        if name.startswith('wall') and w>1.8 and (int(name[4:])%2==0 or (w>10 and int(name[4:])==1)): t=33
        if name=='floor' and bpy.context.scene['area'] in ('checkpoint','service','east_b4','maintenance','generator'): t=39
        mat=surface(t,'wall' if name.startswith('wall') else name,cache)
        idx=mesh.materials.find(mat.name)
        if idx<0:
            idx=len(mesh.materials)
            mesh.materials.append(mat)
        poly.material_index=idx
        nx=ny=1
        if name.startswith('wall'): nx,ny=max(1,round(w/3.3)),max(1,round(h/3.6))
        if name in ('floor','ceiling','raised_floor','glass_floor'): nx,ny=w/3.4,h/3.4
        if t in (6,30,18): nx,ny=max(1,round(w/1.6)),max(1,round(h/1.6))
        if t in (9,22,17,24,28,8) and w>2: nx=max(1,round(w/1.65))
        if t==36: nx,ny=2,1
        if t==20: ny=2
        for i,k in enumerate(poly.loop_indices):
            a=(u[i]-min(u))/max(.001,w)*nx
            b=(v[i]-min(v))/max(.001,h)*ny
            if t in (29,37):
                # Use a continuous arc across each facet, including the wrap.
                a=math.atan2(n.y,n.x)/math.pi+(.5 if (verts[i]-poly.center).dot(right)>0 else -.5)*w/(math.pi*dims[0]/2)
            uv.data[k].uv=(a,b)


def light(pos,color,power,size=.28):
    data=bpy.data.lights.new('Spill','POINT')
    data.energy=power
    data.shadow_soft_size=size
    data.color=color
    obj=bpy.data.objects.new('Spill',data)
    bpy.context.scene.collection.objects.link(obj)
    obj.location=pos


def label(text,pos,normal,size,mat):
    if not text: return
    data=bpy.data.curves.new('Stencil','FONT')
    data.body=text
    data.align_x=data.align_y='CENTER'
    data.size=size
    data.space_character=1.16
    obj=bpy.data.objects.new('Decal',data)
    bpy.context.scene.collection.objects.link(obj)
    obj.location=pos
    obj.rotation_euler=normal.to_track_quat('Z','Y').to_euler()
    data.materials.append(mat)


def sealed_panel(name,mid,n,w,h,ink,white):
    right=Vector((-n.y,n.x,0))
    red=room.material('Interlock',(1,.012,.008),3)
    steel=room.material('Steel',(.21,.26,.29),rough=.32)
    def plate(x,z,width,height,depth,mat):
        bpy.ops.mesh.primitive_cube_add(size=1,location=mid+right*x+n*(depth/2)+Vector((0,0,z)))
        o=bpy.context.object
        o.rotation_euler.z=math.atan2(right.y,right.x)
        o.scale=(width,depth,height)
        bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
        o.data.materials.append(mat)
        edge=o.modifiers.new('Edges','BEVEL')
        edge.width=min(.008,depth*.25)
        edge.segments=2
    for sign in (-1,1):
        plate(sign*(w/2-.04),0,.08,h,.024,ink)
        plate(0,sign*(h/2-.04),w-.16,.08,.024,ink)
    plate(0,.99,.42,.035,.034,red)
    plate(0,.47,.86,.21,.012,ink)
    label(SEALED_PANELS[name],mid+n*.014+Vector((0,0,.47)),n,.086,white)
    plate(0,-.87,w-.19,.25,.012,steel)
    plate(.38,0,.14,.32,.034,ink)
    plate(.38,.09,.08,.025,.04,red)
    if name=='shut_cold_store':
        for z in (-.7,0,.7):
            plate(-.45,z,.23,.09,.045,steel)
        plate(.23,-.025,.38,.07,.07,steel)
        plate(.16,-.025,.22,.076,.073,ink)
    else:
        plate(0,0,.024,h-.16,.008,ink)
        for sign in (-1,1):
            plate(sign*.09,-.07,.04,.32,.035,steel)


def collapse(pos,depth):
    """The entire corridor beyond this face is inaccessible. Dress into the volume."""
    import random
    import scenic
    rng=random.Random(310)
    rand=rng.uniform
    bpy.data.objects['south_collapse'].hide_render=True
    front=pos+Vector((0,depth/2,0))
    pile=scenic.Set(front,math.pi)
    concrete=[scenic.finish('Fracture',tuple(v*f for v in (.31,.305,.28)),.94)
              for f in (.35,.6,.87,1.15)]
    black=scenic.finish('Scorched',(.026,.023,.022),.85)
    steel=scenic.finish('Girder',(.18,.19,.2),.48,.65)
    rust=scenic.finish('Rebar',(.19,.071,.028),.75,.4)
    yellow=scenic.finish('Caution',(.72,.33,.033),.66)
    pile.box(0,2.4,1.5,3.2,.3,3,black)
    # Broken aggregate, bedding further back at the top. Keep the toe behind the collision edge.
    for i in range(430):
        scale=rand(.04,.18) if i<240 else rand(.15,.55)
        x=rand(-1.6,1.6)
        y=rand(0,1.65)
        z=rand(-.1,min(3,1.45*y+.27+abs(x)*.32))
        bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=1)
        o=bpy.context.object
        o.parent=pile.root
        o.scale=(scale,scale*rand(.55,1),scale*rand(.32,.85))
        o.rotation_euler=(rand(-.6,.6),rand(-1,1),rand(-1,1))
        for v in o.data.vertices:
            v.co*=rand(.72,1.22)
        o.location=(x,y+scale*1.25,z)
        o.data.materials.append(rng.choice(concrete))
    for x,y,z,angle,length in [(-.72,.92,1.02,.58,2.3),(.91,1.22,1.54,-.84,2.6),(-.25,1.51,2.37,.26,3.4),(.74,.58,.52,-.32,1.6)]:
        slab=pile.box(x,y,z,length,.72,.28,concrete[2],.023)
        slab.rotation_euler.y=angle
        for i in range(6):
            bolt=slab.rotation_euler.to_matrix() @ Vector((rand(-.49,.49)*length,-.34,0))+slab.location
            tip=bolt+Vector((rand(-.23,.23),-.16,rand(-.21,.21)))
            pile.rod(bolt,tip,.012,rust)
    for dz,thick,width in [(0,.14,.045),(.073,.022,.18),(-.073,.022,.18)]:
        beam=pile.box(-.34,.66,1.61+dz,3.84,width,thick,steel,.006)
        beam.rotation_euler.y=.71
    for i in range(5):
        x=rand(-1.42,.5)
        last=(x,.45,3.02)
        for j in range(1,17):
            t=j/16
            p=(x+.93*t,.45+.25*t,3.02-(.42+i*.14)*math.sin(t*math.pi)-.44*t)
            pile.rod(last,p,.013 if i else .027,black if i else yellow)
            last=p
    light(front+Vector((1.21,.18,2.26)),(1,.19,.04),35,.25)


def finish(spec,powered):
    sc=bpy.context.scene
    cache={}
    rid=spec['id'][3:]
    sc['area']=rid
    standby=rid in ('stairwell','generator') and not powered
    for o in list(sc.objects):
        if o.type=='MESH':
            if o.name in REPLACED.get(rid, ()):
                o.hide_render=True
                continue
            decorate(o,cache)
        if o.type=='LIGHT':
            o.data.energy*=.28 if standby else .48
            o.data.shadow_soft_size=.52
            if powered: o.data.color=(.76,.88,1)
    ink=room.material('ink',(.012,.026,.046))
    white=room.material('porcelain',(.77,.85,1),.42)
    if rid in ('corridor','east_b4','east_b3','north_b3','north_b4','west_b3','generator','maintenance','stairwell','service','research'):
        for li in spec['lights'][::2]:
            point=room.b(li['pos'])
            point.z=min(point.z,spec.get('wall_h',3.2)-.35)
            light(point,(.46,.75,1),55 if standby else 122,.65)
    for p in spec['props']:
        if p.get('model'): continue
        name=p['name']
        if name in REPLACED.get(rid, ()):
            continue
        pos=room.b(p['pos'])
        w,h,d=p['size']
        if name=='south_collapse':
            collapse(pos,d)
        if rid=='morgue' and name.startswith('drawer_'):
            label(name.split('_')[-1].zfill(2),pos+Vector((w/2+.002,.23,.68)),Vector((1,0,0)),.11,white)
        if rid in ('tank_room','decontamination','hall','office'):
            continue  # These doors have their own frames, lamps and stencils.
        if name.startswith('door_'):
            # Registered wall prop at a hatch zone, facing into the room.
            for door in spec['doors']:
                if not door.get('hatch'): continue
                zone=door['zone']
                cx,cz=(sum(axis)/len(zone) for axis in zip(*zone))
                inward=Vector((cx-pos.x,-cz-pos.y,0))
                if inward.length > .48: continue
                import intake
                from scenic import Set, palette, finish as material
                bpy.data.objects[name].hide_render=True
                angle=math.radians(p.get('rot',0))
                normal=Vector((math.sin(angle),-math.cos(angle),0))
                if inward.dot(normal)<0:
                    normal.negate()
                    angle+=math.pi
                colors={'red':(1,.045,.009),'warm':(1,.5,.16),'pink':(1,.095,.47),'ice':(.66,.95,1)}
                intake.hatch(Set(pos+normal*(d/2),angle),palette(),door,material('Lamp',colors[door['hatch']],glow=5),w)
                break
            if bpy.data.objects[name].hide_render: continue
        if name.startswith(('door_','shut_')) or name in ('lift_doors','banner','logo','mark_b4','sign_b4'):
            title=name.removeprefix('door_').removeprefix('lz_').replace('_',' ').upper()
            if name.startswith('shut_'): title=''
            if name in ('banner','logo'): title='O R I S O N'
            if name in ('mark_b4','sign_b4'): title='B4'
            if name=='lift_doors': title='LIFT'
            angle=math.radians(p.get('rot',0))
            for s in [-1,1]:
                n=Vector((math.sin(angle)*s,-math.cos(angle)*s,0))
                mid=pos+n*(d/2+.001)
                mid.z+=h*.5
                if name in SEALED_PANELS:
                    sealed_panel(name,mid,n,w,h,ink,white)
                label(title,mid,n,min(.135,w*.78/max(1,len(title))),white if name.startswith('shut_') or name=='banner' else ink)
                if name.startswith(('door_', 'shut_')):
                    hue=(1,.028,.052) if name.startswith('shut_') else ((.62,.038,1) if rid in ('east_b3','lift_lobby','security','west_b3') else (.01,.68,1))
                    light(mid+n*.17+Vector((0,0,h*.46)),hue,11,.14)
        if name=='window':
            light(pos+Vector((0,.5,.6)),(.15,1,.43),56,.8)
        if name.startswith('gen_'):
            light(pos+Vector((1.32,0,1.35)),(.04,1,.41) if powered else (1,.08,.04),26,.27)
        if name.startswith('bed_'):
            label('0'+str(int(name[-1])+1),Vector((pos.x,pos.y+1.119,2.035)),Vector((0,-1,0)),.36,ink)
        if name.startswith('vat_') and name.endswith('_base'):
            light(pos+Vector((0,0,h+.64)),(.13,1,.48),55,.85)
    if rid in ('corridor','east_b3','east_b4','north_b3','north_b4','west_b3'):
        # Paint lane stripes inside the longest walls.
        stripe=room.material('lane',(.73,.41,.054))
        for wall in list(sc.objects):
            if 'edge' not in wall: continue
            ax,az,nx,nz=wall['edge']
            a=Vector((ax,-az,.0006))
            along=wall.data.vertices[1].co-wall.data.vertices[0].co
            if along.length<6: continue
            inward=Vector((-nx,nz,0))
            for offset,width in [(.22,.011),(.27,.044)]:
                p=a+inward*offset+along.normalized()*.45
                q=p+along-along.normalized()*.9
                line=room.mesh_object('Lane',[p,q,q+inward*width,p+inward*width],[(0,1,2,3)],stripe)
                line.parent=wall
    sc.render.engine='CYCLES'
    sc.cycles.device='GPU'
    sc.cycles.denoiser='OPTIX'
    sc.cycles.denoising_use_gpu=True
    sc.render.use_persistent_data=True
    sc.cycles.samples=18
    sc.cycles.use_denoising=True
    sc.cycles.max_bounces=4
    sc.cycles.sample_clamp_indirect=3
    sc.render.image_settings.compression=22
    sc.view_settings.view_transform='AgX'
    sc.view_settings.look='AgX - Medium High Contrast'
    sc.view_settings.exposure=-.4 if standby else -.32


REPLACED = {
    'armory': ('racks','crates'),
    'stairwell': ('flight_1','flight_2','door_lz_north_b3'),
    'north_b3': ('door_lz_stairwell','camera'),
    'pharmacy': ('ladder','door_lz_maintenance'),
    'maintenance': ('door_lz_pharmacy',),
}


def render(rid, powered):
    if rid in ('cafeteria','kitchen'):
        import scenic
        scenic.render_food(rid,ROOT,OUT)
        return
    folder=ROOT/'assets/rooms'/('lz_'+rid)
    spec=json.loads((folder/'spec.json').read_text(encoding='utf8'))
    # These rooms use editor/client/src/room/scene.ts exports. Its round
    # meshes have 24 segments and the walls have no exterior thickness.
    room.CYL_SIDES=24
    room.build(spec)
    for o in bpy.context.scene.objects:
        if 'edge' in o:
            mesh=o.data
            vertices=[v.co.copy() for v in mesh.vertices]
            mesh.clear_geometry()
            mesh.from_pydata([vertices[i] for i in (0,1,5,4)],[],[(0,1,2,3)])
            mesh.update()
            nx,nz=o['edge'][2:]
            if mesh.polygons[0].normal.dot(Vector((nx,-nz,0)))>0:
                mesh.flip_normals()
                mesh.update()
    pref=bpy.context.preferences.addons['cycles'].preferences
    pref.compute_device_type='OPTIX'
    pref.get_devices()
    for dev in pref.devices: dev.use=dev.type=='OPTIX'
    plan=Clearance(json.loads((folder/'room.json').read_text(encoding='utf8')))
    finish(spec,powered)
    import relief
    relief.dress(spec,plan)
    if rid=='armory':
        import armory
        armory.dress(spec,light)
    if rid in ('maintenance','pharmacy'):
        import stairwell
        stairwell.ladder(spec,light)
    if rid in ('stairwell','north_b3'):
        import stairwell
        stairwell.dress(spec,powered,light)
    if rid in ('tank_room','decontamination','hall','office'):
        import intake
        intake.dress(spec,plan,light)
        bpy.context.scene.cycles.samples=36
    if rid=='medbay':
        import scenic
        scenic.medical(spec,scenic.palette())
        bpy.context.scene.cycles.samples=48
    sc=bpy.context.scene
    target=OUT/spec['id']
    target.mkdir(exist_ok=True,parents=True)
    room.paint_resolution(sc)
    for c in spec['cameras']:
        sc.camera=room.camera(c)
        path=target/('cam_'+c['id']+'_guide'+('_powered' if powered else '')+'.png')
        sc.render.filepath=str(path)
        bpy.ops.render.render(write_still=True)
        audit(folder,target,c,plan, powered=powered)
        print('DONE',path,flush=True)


if __name__=='__main__':
    for rid in sys.argv[sys.argv.index('--')+1:]:
        render(rid,False)
        if rid in ('generator','stairwell'): render(rid,True)
