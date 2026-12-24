"""Lowtide camera bake. Run from project root with Blender -b -P scripts/tools/lowtide.py -- market ..."""
import bpy,sys,json,math
from pathlib import Path
sys.path.insert(0,str(Path(__file__).parent))
import build_room as br
from mathutils import Vector

src=Path('assets/source/lowtide').resolve()
styles=dict(subway=(1,1),station_road=(2,2),market=(0,0),noodle_bar=(4,4),clinic=(6,7),pawnshop=(5,5),
 alley=(2,0),catwalk=(2,3),arcade=(7,4),rooftops=(15,3),tram_depot=(12,3),depot_office=(11,5),
 canal=(3,0),sluice=(13,3),culvert=(13,3),conduit=(12,3),quay=(3,0),pier=(15,3),infirmary=(6,7),
 ward=(6,4),church=(8,6),crypt=(9,6),drain=(13,3),orison_post=(14,2),apartments=(10,5),
 server_cafe=(7,4),cable_yard=(12,3),causeway=(15,2),bridge_gate=(14,2),bridge=(15,2))

def paint(ob,kind,index,glow=.22,flip=False):
    cols,rows={'wall':(1,4),'floor':(2,2),'door':(4,1),'detail':(3,3),'sky':(1,1)}[kind]
    page,i=divmod(index,cols*rows)
    file=kind+('' if kind in ('detail','sky') else str(page))
    mat=br.material(file,(1,1,1),rough=.34 if kind=='floor' else .53)
    tree=mat.node_tree
    tex=tree.nodes.new('ShaderNodeTexImage')
    tex.image=bpy.data.images.load(str(src/(file+'.png')),check_existing=True)
    bs=next(n for n in tree.nodes if n.type=='BSDF_PRINCIPLED')
    for key in ['Base Color','Emission Color']:tree.links.new(tex.outputs[0],bs.inputs[key])
    bs.inputs['Emission Strength'].default_value=glow
    me=ob.data
    me.materials.clear()
    me.materials.append(mat)
    uv=me.uv_layers.new()
    for poly in me.polygons:
        normal=poly.normal
        axis=max(range(3),key=lambda j:abs(normal[j]))
        x,y=[j for j in range(3) if j!=axis]
        pts=[me.vertices[v].co for v in poly.vertices]
        l,b=min(p[x] for p in pts),min(p[y] for p in pts)
        w,h=max(.00001,max(p[x] for p in pts)-l),max(.00001,max(p[y] for p in pts)-b)
        for k,p in zip(poly.loop_indices,pts):
            u,v=(p[x]-l)/w,(p[y]-b)/h
            if (axis==0 and normal.x<0 or axis==1 and normal.y>0)!=flip:u=1-u
            uv.data[k].uv=((i%cols+.012+.976*u)/cols,1-(i//cols+.988-.976*v)/rows)
    return ob

def part(x,y,z,w,h,d,m=0,shape='box'):
    ob=br.prop('trim',dict(pos=[x,y,z],size=[w,h,d],shape=shape),steel)
    if isinstance(m,int):paint(ob,'detail',m)
    else:ob.data.materials[0]=m
    return ob

def setpiece(p):
    name=p['name']
    ob=bpy.data.objects.get(name)
    if not ob:return
    x,y,z=p['pos'];w,h,d=p['size']
    def block(u,v,t,a,b,c,m=0,shape='box'):
        return part(x+u*w,y+v*h,z+t*d,w*a,h*b,d*c,m,shape)
    if name=='cross':
        bpy.data.objects.remove(ob,do_unlink=True)
        block(0,0,0,.1,1,1,neon)
        block(0,.64,0,1,.06,1,neon)
    elif name=='booth_glow':
        paint(ob,'wall',7,.98)
    elif name=='mast_view':
        paint(ob,'wall',19,.88)
    elif name=='neon_sign' and room=='market':
        # The market's three surviving lamps give the breaker positions.
        ob.data.materials[0]=steel
        for i in range(3):
            direction=-1 if i==1 else 1
            q=z+.47*(i-1)
            part(x-.055,y+.24,q,.04,.5,.045,neon)
            for sign in (-1,1):
                line=part(x-.055,y+.5+direction*.17-.025,q+sign*.075,.04,.05,.22,neon)
                for vertex in line.data.vertices:
                    vertex.co.z+=direction*sign*(vertex.co.y+q+sign*.075)
    elif name=='chair' and room=='clinic':
        bpy.data.objects.remove(ob,do_unlink=True)
        block(0,0,0,.68,.44,.68,steel)
        block(0,.44,0,1,.21,1,7)
        block(0,.65,-.32,.93,.3,.34,7)
        for side in (-1,1):
            block(.5*side,.62,0,.07,.17,.48,steel)
        block(0,.94,-.35,.69,.08,.23,7)
    elif name=='pots':
        bpy.data.objects.remove(ob,do_unlink=True)
        for i in range(3):
            block((i-1)*.32,.02,0,.23,.71,.22,steel,'cylinder')
            block((i-1)*.32,.73,0,.25,.06,.22,4,'cylinder')
            block((i-1)*.32,.79,0,.06,.12,.06,steel,'cylinder')
    elif name=='lift':
        paint(ob,'door',7,.6)
    elif name=='relay_shrine':
        paint(ob,'detail',6,.58)
    elif name.startswith('door_'):
        dest=name[8:]
        pair={room,dest}
        k=next((i for i,n in enumerate(['noodle_bar','clinic infirmary ward','subway','pawnshop arcade','canal alley','tram_depot depot_office','crypt church','bridge bridge_gate']) if pair.intersection(n.split())),5)
        paint(ob,'door',k,.94,room>dest)
        side=p.get('rot',0)==90
        for sign in (-1,1):
            part(x+(0 if side else sign*.62),0,z+(sign*.62 if side else 0),.14,2.24,.14,steel)
        part(x,2.22,z,.17 if side else 1.4,.09,1.4 if side else .17,neon)
        return
    elif name.startswith(('car','stall','bed','spool','barrel','tank','pew','booth_1','booth_2','kiosk','tram','train','sandbag')):
        bpy.data.objects.remove(ob,do_unlink=True)
        if name.startswith('car'):
            block(0,.15,0,.98,.44,1,3)
            block(0,.58,.035,.87,.36,.56,glass)
            block(0,.94,.035,.91,.06,.57,0)
            for s in (-1,1):
                for t in (-1,1):
                    block(s*.42,.58,.035+t*.27,.045,.36,.035,steel)
                    block(s*.36,.36,t*.5,.23,.09,.015,red if t>0 else neon)
                    bpy.ops.mesh.primitive_cylinder_add(vertices=24,radius=.32,depth=.24,location=(x+s*w*.45,-z+t*d*.31,.32),rotation=(0,math.pi/2,0))
                    bpy.context.object.data.materials.append(steel)
        elif name.startswith(('stall','booth','kiosk')):
            block(0,0,0,1,.4,1,4)
            block(0,.4,0,1,.04,1,steel)
            for s in (-1,1):
                for t in (-1,1):block(.46*s,.44,.46*t,.04,.5,.04,steel)
            paint(block(0,.44,0,.92,.44,.1,steel),'wall',0 if room in ('quay','market') else 14,.7)
            block(0,.88,0,1,.12,1,2)
            for t in (-1,1):
                block(0,.85,t*.45,.94,.025,.02,red)
                for j in range(6):block(j*.145-.36,.44,t*.29,.09,.07+.025*(j%3),.09,4,'cylinder')
        elif name.startswith('bed'):
            block(0,0,0,.91,.64,.92,3)
            block(0,.64,0,1,.29,1,7)
            block(0,.93,-.33,.75,.14,.23,7)
            block(0,.93,.21,1,.07,.58,2)
        elif name.startswith('pew'):
            block(0,0,0,.96,.43,1,4)
            block(0,.43,.42,1,.57,.15,4)
        elif name.startswith('sandbag'):
            for j in range(4):block(0,j/4,0,1,.24,1,1)
        elif name.startswith(('tram','train')):
            block(0,0,0,1,.42,1,3)
            block(0,.42,0,.96,.39,.95,glass)
            for j in range(9):block((j-4)*.12,.42,0,.02,.4,1,steel)
            block(0,.81,0,1,.19,1,0)
            block(0,.4,0,1,.025,1,red)
        else:
            block(0,.05,0,.88,.9,.88,5,'cylinder')
            for j in (0,.92):block(0,j,0,1,.08,1,4,'cylinder')
    elif name.startswith('billboard'):
        paint(ob,'wall',[0,7,5][int(name[-1])],1.9 if variant else .04)
    elif name in ['fronts_n','far_wall','windows','mast_view','shelves','cage','menu','booths','route_map','price_board','sign','neon_sign','notice','hymn_board','banners','bridge_lights']:
        paint(ob,'wall',wall,.85)
    elif name in ('water','floodwater','pit','puddles','flood') and h<=.3:
        if variant:paint(ob,'detail',5,.02)
        else:ob.data.materials[0]=glass
    elif name.startswith(('desk','counter','kitchen','altar','tables','tomb')):
        paint(ob,'detail',3 if room!='church' else 4)
        block(0,.95,0,1,.05,1,4)
        for j in range(4):block(.27-.13*j,1,-.28,.08,.08+.04*j,.09,steel,'cylinder')
        block(-.32,1,0,.23,.06,.37,6)
    elif not p.get('emit'):
        paint(ob,'detail',8 if name.startswith(('block','barrier','rail')) else 6 if name in ('gear','gauge','breaker_plate','vending','screen','key_cabinet') else 7 if name=='chair' else 5 if name in ('cables','wires','pipe') else 0)
        if p.get('block') and min(w,d)>.5:
            block(0,.93,0,1.01,.04,1.01,steel)
            block(0,.08,0,1.01,.04,1.01,steel)

def setup(s):
    br.build(s)
    sc=bpy.context.scene
    global steel,glass,red,neon
    steel=br.material('iron',(.043,.056,.073),rough=.35)
    glass=br.material('smoked',(.015,.057,.085),rough=.13)
    neon=br.material('tube',(.01,.72,1),3)
    red=br.material('lamp',(1,.045,.012),4)
    paint(bpy.data.objects['floor'],'floor',floor,.24)
    w,d=map(abs,s['floor'][0])
    out=s.get('outdoor')
    for j in range(4):
        ob=bpy.data.objects['wall'+str(j)]
        if out:
            paint(ob,'detail',8 if room in ('bridge','causeway','bridge_gate') else 0,.15)
        else:paint(ob,'wall',wall if j%2==0 else {4:10,6:11,7:5,8:9,1:12}.get(wall,wall),.62)
    for p in s['props']:setpiece(p)
    if out:
        for j in range(4):
            side=j%2
            sign=1 if j<2 else -1
            if room in ('bridge','rooftops','causeway','pier','catwalk') or (room in ('quay','canal','cable_yard') and not side):
                continue
            x,z=(sign*(w+.46),0) if side else (0,sign*(d+.46))
            facade=part(x,0,z,.5 if side else 2*w,4.6,2*d if side else .5,steel)
            paint(facade,'wall',wall,.85)
            for i in range(-2,3):
                u=i*w*.44 if not side else x
                t=i*d*.44 if side else z
                part(u,0,t,.68 if side else .15,5.2,.15 if side else .68,steel)
                part(u,3.8,t,.73 if side else .17,.5,.17 if side else .73,red if i%2 else neon)
        vista={'quay':17,'pier':16,'causeway':18,'canal':16,'bridge':19}.get(room)
        if vista:
            paint(part(0,-2,-d-1.6,max(24,w*5),8,.1,steel),'wall',vista,.92)
            if room in ('causeway','pier','bridge'):
                for sign in (-1,1):
                    paint(part(sign*(w+1.6),-2,0,.1,8,36,steel),'wall',18 if room=='causeway' else 16,.78)
        for sign in (-1,1):
            paint(part(0,-12,sign*(d+8),58,27,.1,steel),'sky',0,.87)
            paint(part(sign*(w+6),-12,0,.1,27,54,steel),'sky',0,.8)
        part(0,-1.2,0,60,.1,60,glass)
    else:
        part(0,-.3,0,60,.1,60,steel)
    for ob in sc.objects:
        if ob.type=='LIGHT':ob.data.energy*=.58
    sc.render.engine='CYCLES'
    prefs=bpy.context.preferences.addons['cycles'].preferences
    prefs.compute_device_type='OPTIX'
    prefs.get_devices()
    for device in prefs.devices:device.use=device.type=='OPTIX'
    sc.cycles.device='GPU'
    sc.cycles.samples=6
    sc.cycles.max_bounces=2
    sc.cycles.use_denoising=True
    sc.render.resolution_percentage=100
    sc.view_settings.view_transform='AgX'
    sc.view_settings.look='AgX - Medium High Contrast'
    sc.render.image_settings.compression=15
    return sc

args=sys.argv[sys.argv.index('--')+1:]
guides='--guides' in args
if guides:args.remove('--guides')
only={a[1:] for a in args if a.startswith('+')}
for room in [a for a in args if not a.startswith('+')] or styles:
    folder=Path('assets/rooms/lt_'+room).resolve()
    s=json.loads((folder/'spec.json').read_text())
    wall,floor=styles[room]
    for variant in (['','_lit'] if room=='rooftops' else ['','_drained'] if room in ('canal','sluice') else ['']):
        if variant and guides:continue
        sc=setup(s)
        if guides:
            sc.cycles.samples=1
            sc.cycles.max_bounces=0
            sc.cycles.use_denoising=False
            sc.render.engine='BLENDER_WORKBENCH'
            sc.display.shading.light='STUDIO'
            sc.display.shading.color_type='RANDOM'
            sc.display.shading.show_cavity=True
            sc.display.render_aa='FXAA'
        w,d=map(abs,s['floor'][0])
        for c in s['cameras']:
            if only and c['id'] not in only:continue
            cam=br.camera(c)
            sc.camera=cam
            cx,cy,cz=c['pos']
            for ob in sc.objects:
                if ob.type!='MESH' or 'edge' in ob:continue
                center=sum((Vector(b) for b in ob.bound_box),Vector())/8
                x,t,y=ob.matrix_world@center
                ob.hide_render=ob.name=='ceiling' or (y>0 and ((abs(x)>w-.32 and x*cx>0 and abs(cx)>w) or (abs(t)>d-.32 and t*cz<0 and abs(cz)>d)))
            base=str(folder/('cam_'+c['id']))
            if guides:
                sc.render.resolution_x,sc.render.resolution_y=1920,1080
                sc.render.filepath=base+'.png'
                bpy.ops.render.render(write_still=True)
                br.import_file(sc.render.filepath,str(folder))
                continue
            path=base+'_paint'+variant+'.png'
            sc.render.resolution_x,sc.render.resolution_y=2560,1440
            sc.render.filepath=path
            bpy.ops.render.render(write_still=True)
            br.import_file(path,str(folder))
            if not variant:
                bpy.context.view_layer.update()
                br.depth_png(cam,br.tree()[0],base+'_depth.png')
                br.import_file(base+'_depth.png',str(folder))
