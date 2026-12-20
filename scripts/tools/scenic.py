"""Medbay scenic relief. Local front is -Y, local Z up, all units metres."""
import bpy
import math
import random
from math import sin, cos, pi
from mathutils import Vector
import build_room as room


def finish(name, rgb, rough=.42, metal=0, glow=0):
    m = room.material(name, rgb, emit=glow, rough=rough)
    nodes = m.node_tree.nodes
    wire = m.node_tree.links.new
    bs = nodes.get('Principled BSDF')
    bs.inputs['Metallic'].default_value = metal
    if glow:
        return m
    coord = nodes.new('ShaderNodeTexCoord')
    noise = nodes.new('ShaderNodeTexNoise')
    wire(coord.outputs['Object'],noise.inputs[0])
    noise.inputs['Scale'].default_value = 15
    noise.inputs['Detail'].default_value = 6
    ramp = nodes.new('ShaderNodeValToRGB')
    for el, val, pos in zip(ramp.color_ramp.elements,[.74,1.07],[.25,.62]):
        el.position=pos
        el.color=(*(v*val for v in rgb),1)
    wire(noise.outputs[0],ramp.inputs[0])
    wire(ramp.outputs[0],bs.inputs['Base Color'])
    bump=nodes.new('ShaderNodeBump')
    bump.inputs['Strength'].default_value=.17
    bump.inputs['Distance'].default_value=.002
    wire(noise.outputs[0],bump.inputs['Height'])
    wire(bump.outputs[0],bs.inputs['Normal'])
    return m


class Set:
    def __init__(self, pos, yaw):
        self.pos = Vector(pos)
        self.yaw = yaw
        self.root = bpy.data.objects.new('Assembly',None)
        bpy.context.scene.collection.objects.link(self.root)
        self.root.location = pos
        self.root.rotation_euler.z = yaw

    def mesh(self, verts, faces, mat, radius=0, name='Trim'):
        o = room.mesh_object(name,verts,faces,mat)
        o.parent=self.root
        if radius:
            mod=o.modifiers.new('Rolled edges','BEVEL')
            mod.width=radius
            mod.segments=3
            mod.harden_normals=True
            o.modifiers.new('Normals','WEIGHTED_NORMAL')
        return o

    def box(self,x,y,z,w,d,h,mat,r=.004):
        verts=[(i*w/2,j*d/2,k*h/2) for k in (-1,1) for i,j in [(-1,-1),(1,-1),(1,1),(-1,1)]]
        faces=[(3,2,1,0),(4,5,6,7)]+[(i,(i+1)%4,(i+1)%4+4,i+4) for i in range(4)]
        o=self.mesh(verts,faces,mat,r,'Panel')
        o.location=(x,y,z)
        return o

    def rod(self,a,b,r,mat,sides=12):
        axis=Vector(b)-Vector(a)
        pts=[(r*cos(t*2*pi/sides),r*sin(t*2*pi/sides),z) for z in [0,axis.length] for t in range(sides)]
        faces=[tuple(reversed(range(sides))),tuple(range(sides,sides*2))]
        for i in range(sides):
            j=(i+1)%sides
            faces.append((i,j,j+sides,i+sides))
        o=self.mesh(pts,faces,mat,0,'Tube')
        o.location=a
        o.rotation_euler=axis.to_track_quat('Z','Y').to_euler()
        for f in list(o.data.polygons)[2:]:
            f.use_smooth=True
        return o

    def stamp(self,txt,x,y,z,size,mat):
        curve=bpy.data.curves.new('Print','FONT')
        curve.body=txt
        curve.align_x=curve.align_y='CENTER'
        curve.size=size
        curve.space_character=1.15
        o=bpy.data.objects.new('Print',curve)
        bpy.context.scene.collection.objects.link(o)
        o.parent=self.root
        o.location=(x,y,z)
        o.rotation_euler.x=pi/2
        curve.materials.append(mat)

    def lamp(self,x,y,z,w,h,color,energy,angle=0):
        data=bpy.data.lights.new('Task light','AREA')
        data.shape='RECTANGLE'
        data.size=w
        data.size_y=h
        data.color=color
        data.energy=energy
        o=bpy.data.objects.new('Task light',data)
        bpy.context.scene.collection.objects.link(o)
        o.parent=self.root
        o.location=(x,y,z)
        o.rotation_euler.x=angle


def cabinet(s,m):
    rng=random.Random(44)
    box=s.box
    box(0,.176,.95,1.4,.048,1.9,m.slate,.009)
    for sign in (-1,1):
        x=sign*.665
        # Flush steel corner guards retain the projected sides of the case.
        box(sign*.691,0,.95,.018,.4,1.9,m.steel,0)
        box(x,0,.95,.07,.4,1.9,m.enamel,.012)
        box(x,-.191,.96,.043,.018,1.7,m.steel)
        box(x,0,.154,.075,.399,.085,m.teal)
        box(x,0,1.774,.075,.399,.016,m.teal)
        for z in [.26,1.67]:
            box(x,-.199,z,.05,.016,.099,m.dark)
            box(x,-.211,z,.033,.019,.082,m.steel)
        for j in range(8):
            box(sign*.7,-.04,.34+j*.024,.004,.18,.012,m.dark)
    box(0,0,.105,1.34,.38,.21,m.dark,.013)
    box(0,-.17,.142,1.28,.055,.116,m.enamel)
    box(0,0,1.806,1.35,.397,.188,m.enamel,.013)
    box(-.321,-.2,1.801,.474,.01,.111,m.slate)
    for i in range(17):
        box(-.531+i*.026,-.207,1.8,.012,.007,.08,m.dark)
    s.stamp('MED  /  04',.267,-.201,1.811,.072,m.slate)
    box(.27,-.203,1.752,.38,.012,.009,m.cyan)
    # Shelves, bottles, colour-coded packs and recessed strip lighting.
    for j in range(6):
        z=.218+j*.248
        box(0,0,z,1.272,.344,.024,m.steel)
        box(0,-.17,z,1.27,.014,.026,m.slate)
        box(-.41,-.18,z,.14,.006,.014,m.bone)
        box(0,-.125,z+.232,1.164,.018,.009,m.ice)
        s.lamp(0,-.113,z+.218,1.07,.037,(.52,.88,1),1.25)
        for back in [True,False]:
            y=.082 if back else -.064
            x=-.592
            while x<.525:
                tag=rng.choice([m.teal,m.blue,m.rust,m.slate,m.amber])
                if rng.random()<.54:
                    w=rng.uniform(.058,.123)
                    h=rng.uniform(.092,.188)
                    u=x+w/2
                    box(u,y,z+.013+h/2,w,.115,h,rng.choice([m.bone,m.enamel,m.blue]),.002)
                    box(u,y-.058,z+.013+h*.72,w*.98,.002,.025,tag,0)
                    for k in range(3):
                        box(u,y-.059,z+.048+.009*k,w*(.43+.08*k),.002,.003,m.slate,0)
                    x+=w+.009
                else:
                    r=rng.choice([.025,.032,.039])
                    h=rng.uniform(.078,.158)
                    u=x+r
                    def ring(d,l,rad,mat):
                        s.rod((u,y,z+d),(u,y,z+d+l),rad,mat)
                    ring(.014,h,r,rng.choice([m.amber,m.blue,m.bone]))
                    ring(.013+h,.026,r*.72,tag)
                    ring(.034,h*.56,r+.0007,m.bone)
                    ring(.039,.011,r+.001,tag)
                    x+=r*2+.014
                if rng.random()<.16:
                    x+=.073
    for x in [-.612,0,.612]:
        box(x,-.183,.968,.032,.034,1.524,m.dark)
        box(x,-.202,.968,.017,.007,1.512,m.steel)
    for x in [-.311,.311]:
        box(x,-.183,.96,.588,.004,1.49,m.glass,0)
    box(-.031,-.209,1.02,.157,.056,.321,m.slate,.017)
    box(-.031,-.24,1.1,.123,.009,.088,m.dark)
    box(-.031,-.246,1.107,.097,.004,.025,m.cyan)
    for j in range(4):
        for i in range(3):
            box(-.068+i*.037,-.243,.891+j*.042,.03,.008,.031,m.steel)
    for x in [.081,.582]:
        s.rod((x,-.213,.889),(x,-.213,1.176),.013,m.steel)
    box(.668,0,1.31,.074,.396,.083,m.teal)


def station(s,m):
    box=s.box
    box(0,.012,.465,2.104,.731,.93,m.dark,.015)
    box(0,-.002,1.016,2.2,.796,.068,m.steel,.003)
    box(0,-.001,1.039,2.183,.783,.021,m.bone,.009)
    box(0,-.399,.995,2.164,.004,.015,m.slate)
    for side in (-1,1):
        box(side*1.092,0,.525,.016,.8,1.05,m.slate,0)
        box(1.071*side,.0,.514,.053,.758,.932,m.enamel,.009)
        box(1.071*side,-.379,.534,.043,.021,.822,m.steel)
    for x in [-.71,.71]:
        for j in range(5):
            z=.208+j*.17
            box(x,-.357,z,.63,.057,.159,m.enamel,.009)
            box(x,-.388,z+.033,.334,.012,.045,m.slate)
            box(x,-.402,z+.05,.365,.035,.017,m.steel)
            box(x-.237,-.388,z,.086,.009,.048,m.teal if j!=3 else m.rust)
            s.stamp('%02d'%(j+1),x-.237,-.394,z,.029,m.bone)
    for side in (-1,1):
        x=side*.19
        box(x,-.363,.464,.371,.046,.68,m.enamel,.009)
        box(x,-.389,.235,.368,.007,.058,m.teal)
        for z in [.524,.734]:
            box(side*.052,-.4,z,.02,.057,.022,m.slate)
        s.rod((side*.052,-.425,.51),(side*.052,-.425,.75),.012,m.steel)
    box(0,-.357,.899,.766,.046,.139,m.slate)
    box(0,-.385,.9,.676,.012,.099,m.dark)
    s.stamp('N U R S I N G',-.099,-.396,.9,.045,m.bone)
    for j in range(4):
        box(.145+j*.044,-.395,.899,.029,.008,.052,m.cyan if j<3 else m.amber)
    box(0,-.351,.072,1.962,.02,.012,m.cyan)
    s.lamp(0,-.356,.092,1.72,.016,(.08,.72,1),2,-.7)
    # Small instrument tray and sample rack opposite the live pickup.
    box(.738,.024,1.064,.472,.331,.028,m.steel,.011)
    box(.738,.024,1.08,.438,.294,.009,m.slate)
    for y in [-.028,.05]:
        box(.747,y,1.112,.3,.052,.059,m.bone)
        for k in range(6):
            x=.627+k*.047
            s.rod((x,y,1.14),(x,y,1.206),.016,m.amber)
            s.rod((x,y,1.202),(x,y,1.224),.017,m.teal if y<0 else m.rust)
    for k in range(3):
        box(.252,.018,1.052+.003*k,.205,.285,.003,m.bone,0).rotation_euler.z=.12*k

def bedding(s, m, n):
    # Tucked sheet over a quilt and a separate, compressed pillow with a welt.
    for pillow in [False, True]:
        nx,ny=64,84
        verts=[]
        faces=[]
        for j in range(ny+1):
            v=2*j/ny-1
            for i in range(nx+1):
                u=2*i/nx-1
                if pillow:
                    x=.347*u+.026*n-.024
                    y=.694+.209*v-.028*n+.042*u*(n-1)
                    loft=max(0,(1-u**4)*(1-v**4))**.45
                    z=.676+.153*loft-.04*math.exp(-6*(u*u+v*v))
                    z+=.009*sin(25*u+6*v+n)*abs(v)**4
                else:
                    x=.408*u
                    y=-.186+.731*v+.039*sin(3*u+n)*((v+1)*.5)**8
                    folds=sin(9*u+3*sin(5*v+n))+sin(19*u+7*v+n)*.48
                    z=.627+.012*folds+.01*sin(26*v+3*sin(4*u+n))+.046*math.exp(-120*(v-.85)**2)
                    z-=.067*(abs(u)**14+max(-v,0)**15)
                    z+=.023*sin(12*v+2*u+n)*abs(u)**5
                verts.append((x,y,z))
                ix=len(verts)-1
                if i and j: faces.append((ix-nx-2,ix-nx-1,ix,ix-1))
        o=s.mesh(verts,faces,m.linen if pillow else [m.sheet,m.linen,m.sheet][n],name='Pillow' if pillow else 'Blanket')
        for p in o.data.polygons:p.use_smooth=True
        mod=o.modifiers.new('Hem','SOLIDIFY')
        mod.thickness=.025 if pillow else .008
        if pillow:
            s.box(.026*n-.024,.694-.028*n,.657,.69,.413,.074,m.linen,.037).rotation_euler.z=.113*(n-1)


def bed(s,m,n):
    box=s.box
    box(0,0,.182,.745,1.84,.354,m.slate,.056)
    box(0,0,.264,.786,1.858,.175,m.enamel,.031)
    box(0,0,.388,.884,1.985,.123,m.dark,.034)
    box(0,0,.426,.898,1.994,.053,m.steel,.02)
    box(0,0,.506,.817,1.91,.131,m.linen,.073)
    box(0,.962,.694,.77,.075,.444,m.enamel,.033)
    box(0,.917,.812,.706,.023,.16,m.teal,.011)
    # Solid padded bumper below each rail. It closes the sightline to the
    # opposite aisle while keeping the open caster recess below the chassis.
    box(0,0,.5,.822,1.98,.138,m.sheet,.026)
    for side in (-1,1):
        for end in (-1,1):
            box(side*.426,end*.975,.325,.048,.05,.65,m.slate,0)
            box(side*.426,end*.975,.387,.05,.052,.045,m.steel,.002)
            x=.361*side
            y=.88*end
            s.rod((x,y,.11),(x,y,.38),.044,m.steel)
            s.rod((x-.044,y,.088),(x+.044,y,.088),.088,m.dark,24)
            s.rod((x-.05,y,.088),(x+.05,y,.088),.049,m.steel)
        x=.42*side
        for y in [-.91,-.35,.17,.81]:
            s.rod((x,y,.42),(x,y,.636),.018,m.steel)
        for z in [.54,.632]:
            s.rod((x,-.973,z),(x,.96,z),.018,m.steel)
        box(side*.432,0,.64,.036,2,.02,m.steel,0)
        box(0,side*.987,.641,.9,.026,.018,m.enamel,0)
        box(side*.445,0,.523,.01,1.989,.203,m.slate)
        box(x,.49,.548,.047,.753,.202,m.enamel,.022)
        box(x*1.066,.49,.593,.006,.646,.058,m.teal)
    box(0,-.958,.49,.899,.084,.32,m.enamel,.009)
    box(0,-.999,.54,.69,.012,.162,m.slate,.006)
    box(-.17,-1.007,.542,.266,.012,.104,m.dark)
    for j in range(13):
        box(-.281+.018*j,-1.014,.54,.011,.003,.018+.054*sin(j*.8+n)**6,m.cyan,0)
    for j in range(3):
        box(.02+.044*j,-1.009,.544,.028,.012,.028,m.rust if j==2 else m.bone)
    s.stamp('0'+str(n+1),.247,-1.009,.54,.103,m.bone)
    box(0,-.996,.381,.782,.012,.024,m.teal)
    bedding(s,m,n)


def medical(spec,m):
    for p in spec['props']:
        tag=p['name']
        if tag not in ('station','drug_cabinet') and not tag.startswith(('bed_','curtain_')):
            continue
        bpy.data.objects[tag].hide_render=True
        s=Set(room.b(p['pos']),{'station':pi,'drug_cabinet':-pi/2}.get(tag,0))
        if tag=='station': station(s,m)
        elif tag=='drug_cabinet': cabinet(s,m)
        elif tag.startswith('bed_'):bed(s,m,int(tag[-1]))
        else:
            s.box(0,0,.182,.06,1.9,.076,m.steel)
            for i in range(16):
                y=-.86+i*.114
                s.rod((0,y,.098),(0,y,.154),.008,m.dark)
                s.box(0,y,.031+.032*cos(2*i),.024,.137,.159-.064*cos(2*i),m.sheet,.009).rotation_euler.z=.46*(-1)**i
    # Physical headwall services and strip lighting above the inaccessible gap.
    for x in [-2.2,0,2.2]:
        s=Set((x,3.456,0),0)
        s.box(0,0,1.218,1.44,.084,.257,m.slate,.018)
        s.box(0,-.046,1.243,1.398,.02,.168,m.enamel)
        for j in range(6):
            xx=-.5+j*.115
            s.rod((xx,-.05,1.24),(xx,-.08,1.24),.036,[m.dark,m.rust,m.teal][j%3])
            s.rod((xx,-.08,1.24),(xx,-.088,1.24),.019,m.steel)
        s.box(.39,-.06,1.235,.405,.023,.088,m.dark)
        s.box(.41,-.073,1.239,.32,.005,.021,m.cyan)
        s.box(0,-.015,1.087,1.24,.05,.024,m.ice)
        s.lamp(0,-.075,1.065,1.17,.063,(.46,.86,1),6,-.52)
    wall=Set((1.78,-3.455,0),pi)
    wall.box(0,0,2.12,2.29,.087,.102,m.slate)
    wall.box(0,-.011,2.059,2.13,.061,.022,m.ice)
    wall.lamp(0,-.08,2.026,2.01,.06,(.68,.87,1),23,-.21)
    wall.stamp('04    /    TRIAGE',0,-.048,2.351,.128,m.slate)
    # Service uprights behind the counter.
    for x in [-.89,.9]:
        wall.rod((x,0,1.1),(x,0,2.085),.02,m.steel)
    for y in [-.86,.86]:
        s=Set((0,y,2.954),0)
        for j in range(3):
            s.rod((-3.5,j*.074,0),(3.5,j*.074,0),.033,m.slate if j==1 else m.steel)
        for x in range(-3,4):
            s.box(x,.074,-.028,.051,.244,.029,m.dark)


def palette():
    from types import SimpleNamespace
    m=SimpleNamespace()
    m.dark=finish('Rubber',(.009,.013,.018))
    m.slate=finish('Anodised',(.052,.073,.086),.32,.47)
    m.steel=finish('Steel',(.51,.56,.58),.29,.82)
    m.bone=finish('Ivory',(.81,.784,.687))
    m.enamel=finish('Enamel',(.53,.585,.586),.32,.21)
    m.blue=finish('Cobalt',(.042,.195,.346))
    m.teal=finish('Trim',(.013,.247,.25))
    m.rust=finish('Oxide',(.67,.065,.016))
    m.amber=finish('Amber',(.32,.097,.022),.19,.25)
    m.linen=finish('Linen',(.69,.679,.604),.85)
    m.sheet=finish('Cotton',(.336,.424,.425),.88)
    m.cyan=finish('Readout',(.02,.77,1),glow=3)
    m.ice=finish('Cold lamp',(.66,.95,1),glow=4)
    m.glass=finish('Cabinet glass',(.22,.38,.45),.09,.6)
    m.glass.node_tree.nodes.get('Principled BSDF').inputs['Alpha'].default_value=.124
    return m


def disc(s,x,y,z,r,h,mat):
    s.rod((x,y,z),(x,y,z+h),r,mat,32)


def place_setting(s,m,limit,seed):
    # The envelope includes the turned tray. Only the cup reaches full height.
    rng=random.Random(seed)
    s.box(0,0,.011,.425,.322,.022,m.slate,.011)
    s.box(0,0,.022,.394,.293,.007,m.steel,.003)
    for side in (-1,1):
        s.box(0,side*.15,.028,.406,.011,.02,m.slate)
        s.box(side*.202,0,.028,.012,.3,.02,m.slate)
    disc(s,-.044,-.015,.026,.114,.015,m.bone)
    disc(s,-.044,-.015,.04,.099,.009,m.enamel)
    if seed%3!=1:
        for i in range(18):
            r=rng.uniform(.012,.065)
            x,y=r*cos(i)-.045,r*sin(i)-.014
            s.box(x,y,.053,.025,.019,.013,rng.choice([m.amber,m.rust,m.bone])).rotation_euler.z=i
    if limit>.068:
        h=min(.098,limit-.031)
        disc(s,.135,.066,.026,.041,h,m.rust if seed%2 else m.bone)
        disc(s,.135,.066,.026+h,.036,.002,m.dark)
        disc(s,.135,.066,.033,.042,.016,m.teal)
    s.box(.133,-.071,.031,.011,.129,.009,m.steel)
    disc(s,.133,-.12,.032,.018,.008,m.steel)


def mess(spec,plan,m):
    cams=spec['cameras']
    for i,pr in enumerate(spec['props'][:4]):
        x,_,z=pr['pos']
        s=Set((x,-z,0),0)
        # Keep the existing deep returns which block sightlines between legs.
        for side in (-1,1):
            s.box(0,side*.425,.681,1.891,.012,.048,m.slate)
            for k in range(5):
                s.box((k-2)*.24,side*.424,.678,.058,.018,.018,m.steel)
            s.box(.961*side,0,.677,.021,.754,.06,m.slate)
            for end in (-1,1):
                s.box(.935*side,end*.389,.102,.079,.081,.072,m.dark)
        settings=[[(-.54,.065,.23),(.31,-.084,2.96)],[(.52,.04,-.16)],
                  [(-.29,.104,.06),(.526,-.035,3.42)],[(.36,-.105,-.45)]]
        for j,(u,v,t) in enumerate(settings[i]):
            height=plan.headroom(cams,(x+u,z-v),(.05,.05),.75,.14)
            # Locate the cup itself, including its rotated offset.
            cup=(x+u+.135*cos(t)-.066*sin(t),z-v-.135*sin(t)-.066*cos(t))
            height=min(height,plan.headroom(cams,cup,(.05,.05),.75,.14))
            print('Tray',i,j,'headroom',round(height,3),flush=True)
            place_setting(Set((x+u,-z+v,.75),t),m,height,2*i+j)
    # Pass-through: stainless guard rails, stack of trays and warm food lamps.
    s=Set((-1.009,3.4,0),0)
    for u in [-1.79,-.78,.78,1.79]:
        s.rod((u,.259,1),(u,.259,1.479),.026,m.steel)
    s.box(0,.25,1.491,3.67,.224,.078,m.slate,.016)
    s.box(0,.139,1.504,3.66,.016,.026,m.steel)
    for u in [-1.18,0,1.18]:
        s.box(u,.25,1.448,1.10,.156,.016,m.ice)
        s.lamp(u,.25,1.42,1.1,.16,(1,.56,.27),7)
    for u in [-1.56,0,1.56]:
        s.box(u,-.142,1.022,1.28,.362,.044,m.steel,.018)
        for k in [-1,0,1]:
            s.box(u+k*.403,-.141,1.046,.37,.31,.021,m.dark,.01)
            s.box(u+k*.403,-.141,1.056,.34,.277,.024,m.steel,.01)
            s.box(u+k*.403,-.141,1.079,.112,.026,.034,m.slate)
    for j in range(5):
        s.box(2.055,.165,1.014+.027*j,.415,.318,.023,m.enamel if j%2 else m.slate)
    for u in [-2.34,-1.23,0,1.23,2.34]:
        s.box(u,-.403,.493,.033,.026,.966,m.steel)
    s.box(0,-.392,.968,4.933,.031,.061,m.steel,.009)
    s.box(0,-.406,.066,4.96,.012,.099,m.dark)
    # Drink dispenser bezel.
    s=Set((3.935,1.5,0),-pi/2)
    for x in [-.288,.288]: s.box(x,-.449,1.006,.037,.014,1.899,m.steel,.004)
    s.box(0,-.448,.323,.584,.024,.06,m.slate)


def kitchen(spec,plan,m):
    s=Set((.3,3.55,0),0)
    for k in range(4):
        x=(k-1.5)*.8
        s.rod((x-.312,-.44,.731),(x+.312,-.44,.731),.019,m.steel)
        for dx in [-.284,.284]:
            s.box(x+dx,-.414,.731,.03,.063,.032,m.slate)
        for j in range(4):
            xx=x+(j-1.5)*.144
            s.rod((xx,-.399,.835),(xx,-.425,.835),.039,m.dark)
            s.box(xx,-.429,.835,.011,.01,.046,m.steel)
        for xx in [-.18,.18]:
            for y in [-.185,.185]:
                disc(s,x+xx,y,.921,.146,.02,m.dark)
                disc(s,x+xx,y,.941,.116,.008,m.slate)
        for j in range(6):
            s.box(x+(j-2.5)*.115,-.456,2.24,.029,.026,.207,m.steel)
    for x,y,h in [(-1.018,.152,.212),(-.234,-.163,.118),(.66,.16,.254)]:
        disc(s,x,y,.948,.169,h,m.steel)
        disc(s,x,y,.949+h,.175,.015,m.slate)
        disc(s,x,y,.962+h,.167,.019,m.steel)
        s.box(x,y,.998+h,.103,.035,.038,m.dark)
        s.rod((x-.242,y, .935+h),(x+.242,y,.935+h),.019,m.dark)
    # Freezer doors. Front hardware is inset into the standing clearance.
    s=Set((2.58,2.42,0),-pi/2)
    for x in [-.98,0,.98]:
        for dx in [-.463,.463]:
            s.box(x+dx,-.399,1.15,.032,.009,2.26,m.steel)
        s.rod((x-.34,-.444,.76),(x-.34,-.444,1.5),.022,m.steel)
        for z in [.765,1.497]:
            s.box(x-.34,-.419,z,.063,.068,.052,m.dark)
    s=Set((-1.85,0,0),pi/2)
    for side in [-1,1]:
        s.box(0,side*.442,.883,2.95,.021,.047,m.steel)
        for j in range(6):
            u=(j-2.5)*.495
            s.box(u,side*.45,.721,.239,.015,.025,m.slate)
            s.box(u+.222,side*.45,.449,.011,.008,.743,m.dark)
    for x in [-.94,.08,.712]:
        h=plan.headroom(spec['cameras'],(-1.85,-x),(.14,.14),.92,.201)
        print('Prep island',x,'headroom',round(h,3),flush=True)
        for i in range(min(9,int(h/.019))):
            disc(s,x,.008,.921+i*.019,.136,.015,m.bone)
            disc(s,x,.008,.936+i*.019,.116,.004,m.enamel)
    s.box(-.421,.035,.941,.421,.474,.041,m.amber,.016)
    s.box(-.409,.064,.967,.067,.235,.011,m.steel)
    s.box(-.409,-.11,.974,.042,.129,.024,m.dark)


def render_food(rid,root,target):
    import json
    from clearance import Clearance,audit
    from build_room import paint_resolution
    folder=root/'assets/rooms'/('lz_'+rid)
    scene_file='Kitchen.blend' if rid=='kitchen' else 'CafeteriaNeon.blend'
    bpy.ops.wm.open_mainfile(filepath=str(root/'assets/source/rooms'/folder.name/scene_file))
    sc=bpy.context.scene
    spec=json.loads((folder/'spec.json').read_text(encoding='utf8'))
    plan=Clearance(json.loads((folder/'room.json').read_text(encoding='utf8')))
    if rid=='cafeteria':
        for ob in sc.objects:
            if ob.name.startswith('table_') and ob.active_material and ob.active_material.get('tile')==9:
                ob.hide_render=True
        mess(spec,plan,palette())
    else:
        kitchen(spec,plan,palette())
    target=target/folder.name
    target.mkdir(parents=True,exist_ok=True)
    pref=bpy.context.preferences.addons['cycles'].preferences
    pref.compute_device_type='OPTIX'
    pref.get_devices()
    for dev in pref.devices:dev.use=dev.type=='OPTIX'
    sc.cycles.denoiser='OPTIX'
    sc.cycles.denoising_use_gpu=True
    sc.render.use_persistent_data=True
    for i,c in enumerate(spec['cameras']):
        sc.frame_set(i+1)
        paint_resolution(sc)
        assert sc.camera.data.name==c['id']
        sc.render.filepath=str(target/('cam_'+c['id']+'_guide.png'))
        bpy.ops.render.render(write_still=True)
        audit(folder,target,c,plan)
