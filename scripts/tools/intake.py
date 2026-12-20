"""Scenic geometry for the Lazaret opening rooms. Positions in Set are Blender metres."""
from math import pi, sin, cos
import bpy
import build_room as room
from scenic import Set, palette, finish, disc


def swap(name, mat):
    obj = bpy.data.objects[name]
    obj.data.materials.clear()
    obj.data.materials.append(mat)


def remove(*names):
    for name in names:
        bpy.data.objects[name].hide_render = True


def opening_hatch(s, m, doors, width=1.1):
    # The opening is part of the authored shell. Match the editor zone in
    # floor coordinates so renaming a door never changes the rendered face.
    def distance(door):
        zone = door['zone']
        x, z = (sum(v[i] for v in zone) / len(zone) for i in (0, 1))
        return (x - s.pos.x)**2 + (z + s.pos.y)**2

    matches = [d for d in doors if distance(d) <= .48**2]
    if len(matches) != 1 or not matches[0].get('hatch'):
        raise ValueError(f'Expected one fitted hatch at {s.pos.x}, {-s.pos.y}')
    door = matches[0]
    hue = {'red': m.hot, 'warm': m.warm, 'pink': m.pink, 'ice': m.ice}[door['hatch']]
    hatch(s, m, door, hue, width)


def hatch(s, m, door, hue, width=1.1):
    title = door.get('sign', '')
    fit = door.get('look', {})
    latch = -1 if fit.get('hinge', 0) > 360 else 1
    # A single physical hinge line. Only the pull face exposes knuckles.
    if not fit.get('push'):
        x = -latch * (width/2 - .02)
        for z in (.24, 1.1, 1.96):
            s.box(x + latch*.042, -.03, z, .093, .032, .156, m.dark)
            s.rod((x,-.049,z-.09), (x,-.049,z+.09), .023, m.steel)
            for dz in (-.05,.05):
                s.rod((x,-.049,z+dz), (x,-.049,z+dz+.012), .026, m.dark)
    b = s.box
    b(0, .025, 1.1, width, .05, 2.2, m.dark)
    b(0, -.006, 1.09, width-.085, .022, 2.14, m.slate, .014)
    for sign in (-1, 1):
        x = sign*(width/2+.033)
        b(x, -.01, 1.14, .089, .055, 2.28, m.steel)
        b(x, -.04, 1.14, .044, .014, 2.12, m.dark)
        for z in (.27, 1.99):
            b(x, -.047, z, .044, .016, .12, m.amber)
        b(sign*.18, -.024, .67, .349, .022, .67, m.enamel, .01)
    b(0, -.022, 1.53, .69, .025, .38, m.steel)
    b(0, -.039, 1.53, .63, .024, .326, m.dark)
    b(0, -.054, 1.53, .565, .01, .256, m.blue)
    for i in range(6):
        b(0, -.062, 1.44+i*.036, .58, .01, .014, m.slate)
    b(latch*.4, -.05, 1.05, .155, .065, .285, m.dark)
    b(latch*.4, -.085, 1.13, .106, .012, .04, hue)
    b(latch*.28, -.092, 1.016, .27, .046, .044, m.steel)
    for i in range(11):
        b((i-5)*.069, -.025, .153, .037, .008, .099, m.amber).rotation_euler.y = .45
    s.stamp(title, 0, -.036, 1.218, min(.103, 1.18/max(1,len(title))), m.bone)
    b(0, -.017, 2.24, width+.24, .12, .14, m.slate)
    b(0, -.084, 2.24, width*.84, .023, .06, hue)
    s.lamp(0, -.16, 2.27, .87, .1, hue.node_tree.nodes.get('Principled BSDF').inputs['Base Color'].default_value[:3], 12)


def console(s, m, w, d, h, count, reverse=False):
    # Flush drawer fronts and a recessed plinth beneath the counter.
    b = s.box
    b(0, 0, h/2, w-.02, d-.02, h, m.dark, .009)
    b(0, 0, h-.026, w, d, .052, m.steel, .009)
    for i in range(count):
        x = (w-.02)*((i+.5)/count-.5)
        for j in range(3):
            y = (d/2-.009)*(1 if reverse else -1)
            row = (h-.15)/3
            b(x, y, .085+row*(j+.5), (w-.02)/count-.016, .018, row-.01, m.slate if j==2 else m.enamel)
            b(x, y*1.024, .085+row*(j+.72), .21, .02, .031, m.dark)
        b(x, 0, .048, w/count-.04, d-.014, .02, m.teal)


def screen(name, s, m, w, h):
    swap(name, m.holo)
    # Both sides of the translucent readout use the registered glass footprint.
    for sign in (-1,1):
        s.box(sign*(w/2-.008), 0, h/2, .016, .032, h, m.steel)
        s.box(0, 0, h*(.5+sign*.48), w, .031, .012, m.cyan)
    for i in range(24):
        v = .11+.23*(1+sin(i*.7)*cos(i*.47))
        s.box(w*(i/26-.44), -.031, h*(.18+v/2), w*.022, .003, h*v, m.cyan, 0)
    s.box(0, 0, .018, w*.8, .05, .036, m.slate)
    s.stamp('L / 04     +    SYNC', 0, -.034, .83*h, .06*w, m.ice)


def keys(s, m, x, y):
    s.box(x, y, .76, .425, .149, .02, m.dark)
    for j in range(4):
        for i in range(14):
            s.box(x+(i-6.5)*.028, y+(j-1.5)*.031, .772, .024, .025, .007,
                  m.cyan if i==13 and j==2 else m.slate, .001)


def aged(name, base, mode, metal=0):
    """Object-space wear so the same chips and cracks appear in all three views."""
    mat = room.material(name,base)
    nodes = mat.node_tree.nodes
    wire = mat.node_tree.links.new
    bs = nodes.get('Principled BSDF')
    bs.inputs['Metallic'].default_value=metal
    def node(t): return nodes.new('ShaderNode'+t)
    def feed(socket,value):
        if hasattr(value,'node'): wire(value,socket)
        else: socket.default_value=value
    def op(method,a,b=0):
        n=node('Math')
        n.operation=method
        feed(n.inputs[0],a)
        feed(n.inputs[1],b)
        return n.outputs[0]
    def blend(f,a,b):
        n=node('MixRGB')
        for s,v in zip(n.inputs,[f,a,b]): feed(s,v)
        return n.outputs[0]
    def noise(p,scale):
        n=node('TexNoise')
        wire(p,n.inputs[0])
        n.inputs['Scale'].default_value=scale
        n.inputs['Detail'].default_value=7
        n.inputs['Roughness'].default_value=.72
        return n.outputs[0]
    def ramp(v,a,b):
        return op('MINIMUM',1,op('MAXIMUM',0,op('DIVIDE',op('SUBTRACT',v,a),b-a)))
    p=node('NewGeometry').outputs['Position']
    xyz=node('SeparateXYZ')
    wire(p,xyz.inputs[0])
    x,y,z=xyz.outputs[:3]
    grain=noise(p,85)
    dirt=noise(p,1.43)
    chips=noise(p,7)
    color=(*base,1)
    relief=op('MULTIPLY',grain,.28)
    if mode=='wall':
        paint=op('LESS_THAN',z,op('ADD',1.04,op('MULTIPLY',chips,.14)))
        peel=ramp(chips,.56,.58)
        color=blend(paint,color,blend(peel,(.072,.106,.091,1),(.29,.26,.205,1)))
        color=blend(ramp(z,.08,.53),(.041,.032,.018,1),color)
        vec=node('VectorMath')
        vec.operation='MULTIPLY'
        wire(p,vec.inputs[0])
        vec.inputs[1].default_value=(12,12,.82)
        runs=noise(vec.outputs[0],1)
        color=blend(op('MULTIPLY',ramp(z,1.4,3),ramp(runs,.48,.72)),color,(.096,.076,.048,1))
        relief=op('ADD',relief,op('MULTIPLY',peel,.24))
    if mode in ('floor','ceiling'):
        size=.51 if mode=='floor' else .74
        def grout(v):
            u=op('FRACT',op('DIVIDE',v,size))
            return op('MINIMUM',u,op('SUBTRACT',1,u))
        joint=op('MINIMUM',grout(x),grout(y))
        tile=ramp(joint,.003,.012)
        color=blend(tile,(.046,.044,.036,1),color)
        relief=op('ADD',relief,op('MULTIPLY',tile,.54))
    if mode in ('wall','floor'):
        vor=node('TexVoronoi')
        vor.feature='DISTANCE_TO_EDGE'
        vor.inputs['Scale'].default_value=1.88
        wire(p,vor.inputs[0])
        line=op('LESS_THAN',vor.outputs['Distance'],.003)
        color=blend(op('MULTIPLY',line,ramp(chips,.46,.54)),color,(.029,.025,.02,1))
    wear=op('ADD',op('MULTIPLY',dirt,.52),op('MULTIPLY',chips,.48))
    color=blend(ramp(wear,.36,.53),(.027,.021,.014,1),color)
    color=blend(ramp(chips,.575,.68),color,(.13,.074,.035,1))
    wire(color,bs.inputs['Base Color'])
    wire(op('ADD',.21 if mode!='wall' else .47,op('MULTIPLY',dirt,.43)),bs.inputs['Roughness'])
    bump=node('Bump')
    bump.inputs['Strength'].default_value=.49
    bump.inputs['Distance'].default_value=.017
    wire(op('ADD',relief,op('MULTIPLY',chips,.31)),bump.inputs['Height'])
    wire(bump.outputs[0],bs.inputs['Normal'])
    return mat


def plant_room(m):
    swap('floor',aged('Porcelain',(.445,.414,.341),'floor'))
    swap('ceiling',aged('Ceiling',(.176,.162,.13),'ceiling'))
    plaster=aged('Plaster',(.364,.333,.261),'wall')
    for i in range(4):
        swap('wall'+str(i),plaster)
    m.steel=aged('Tarnished brass',(.371,.293,.177),'case',.58)
    m.slate=aged('Patina',(.105,.128,.116),'case',.45)
    m.enamel=aged('Worn enamel',(.244,.232,.186),'case',.31)
    m.teal=m.slate
    m.blue=m.slate
    m.bone=finish('Lettering',(.5,.46,.31))
    m.ice=finish('Lamp',(.96,.753,.484),glow=3)
    m.cyan=finish('Signal',(.23,.625,.74),glow=1.55)
    m.holo.node_tree.nodes.get('Principled BSDF').inputs['Emission Strength'].default_value=.68


def lab(m, lights, doors):
    plant_room(m)
    remove('equipment_back','equipment_hood')
    remove('desk','equipment_bench','phone_desk','bank_screens','pin_door','card_door')
    opening_hatch(Set((2.93, -.5, 0), -pi/2), m, doors)
    opening_hatch(Set((1.7, 5.62, 0), 0), m, doors)
    swap('pin_keypad',m.cyan)
    swap('card_reader',m.hot)
    desk = Set((-1.05,1.23,0),0)
    console(desk,m,1.8,.9,.75,3)
    keys(desk,m,-.26,-.226)
    for i in range(2):
        screen('monitor_'+str(i+1), Set((-1.45+.8*i,1.48,.75),0), m,.6,.4)
        desk.box(.46+.019*i,-.165,.755+.005*i,.23,.31,.005,m.bone).rotation_euler.z = i*.22
    bench = Set((-4.7,1.93,0),pi/2)
    console(bench,m,1.84,.8,.75,3)
    bench.box(0,.353,1.32,1.83,.08,1.14,m.slate)
    for i in range(12):
        bench.box(0,.302,.87+i*.059,1.75,.019,.019,m.steel)
    bench.stamp('EQUIPMENT    /    04',0,.3,1.71,.105,m.bone)
    bench.box(0,.25,1.9,1.81,.26,.055,m.dark)
    bench.box(0,.18,1.869,1.62,.061,.012,m.warm)
    bench.lamp(0,.14,1.84,1.6,.14,(1,.55,.26),24)
    console(Set((2.45,1.1,0),-pi/2),m,1.4,.9,.75,2)
    swap('computer_bank',m.slate)
    bank = Set((2.4,3,0),-pi/2)
    for i in range(3):
        x=(i-1)*.49
        bank.box(x,-.018,1.1,.47,.04,.39,m.dark)
        for j in range(13):
            bank.box(x-.188+j*.031,-.04,1.09,.017,.007,.13+.11*cos(j*1.4+i),m.cyan)
        for j in range(7):
            bank.box(x,-.01,.17+j*.096,.456,.025,.077,m.steel)
            bank.box(x+.15,-.026,.17+j*.096,.041,.009,.014,m.hot if j==i else m.cyan)
    bank.stamp('NEURAL   /   ARRAY',0,-.015,1.35,.094,m.bone)
    bay = Set((0,0,0),0)
    # The cutscene shows uninterrupted peeling plaster behind the working tank.
    # All three tanks, including damaged panes and fittings, are live meshes.
    for z in (2.43,2.52):
        bay.rod((-5.1,5.641,z),(.91,5.641,z),.029,m.dark)
        bay.rod((-5.04,5.64,z),(-5.04,-2,z),.029,m.dark)
    for x in (-4.84,-2.61,-.87,.81):
        bay.box(x,5.641,2.477,.072,.089,.224,m.steel)
    for x in (-4.6,-2.53,.81):
        bay.box(x,5.635,1.63,.233,.126,.324,m.slate)
        bay.box(x,5.565,1.63,.19,.021,.266,m.steel)
        bay.rod((x,5.62,1.76),(x,5.62,2.44),.019,m.dark)
        for dx in (-.052,.052):
            bay.rod((x+dx,5.62,0),(x+dx,5.62,1.48),.016,m.dark)
    # Heavy hoses snake along the wall and disappear beneath the steel bases.
    for i,x in enumerate((-3.6,-1.7,.1)):
        z=4.2 if not i else 4.7
        for sign in (-1,1):
            last=(x+sign*.36,z+.23,.031)
            for k in range(1,21):
                u=k/20
                end=(x+sign*(.36+.65*sin(u*2.7)),z+.23+(5.51-z-.23)*u,.027)
                bay.rod(last,end,.027,m.dark)
                last=end
    for x in (-4.19,-3.33,-2.27):
        for j in range(18):
            def cord(t):
                return (x+t*1.72,5.57-.19*sin(pi*t),2.49-.55*(1+.29*x/4)*sin(pi*t))
            bay.rod(cord(j/18),cord((j+1)/18),.012,m.dark)
    for x,y in [(-1.06,1.17),(1.34,4.14),(-3.62,-.09)]:
        bay.box(x,y,2.933,1.47,.348,.129,m.slate)
        for dy in (-.078,.078):
            bay.rod((x-.659,y+dy,2.853),(x+.659,y+dy,2.853),.024,m.ice)
        bay.lamp(x,y,2.81,1.22,.216,(1,.846,.585),33)
    for x in (-4.35,-3.58,-2.43,-.65,.22):
        bay.rod((x,-2,2.91),(x,5.7,2.91),.023,m.dark)
    for z in (.059,.157):
        bay.rod((-5.069,-2,z),(-5.069,5.7,z),.026,m.slate)
        bay.rod((-5.1,5.665,z),(3,5.665,z),.026,m.slate)
    bay.lamp(-3.55,3.98,2.663,1.44,.37,(.16,.592,.89),39)
    lights((-.8,4.4,.56),(1,.114,.013),33)
    south=Set((.49,-1.98,0),pi)
    for x in (-.96,.96):
        south.box(x,-.018,1.42,.09,.04,2.68,m.slate)
        for z in (.31,1.92,2.51):
            south.box(x,-.041,z,.123,.065,.063,m.steel)
    south.box(0,-.027,2.27,1.61,.045,.276,m.slate)
    south.stamp('NEURAL    /    LINK',0,-.055,2.27,.132,m.bone)
    south.lamp(0,-.49,2.61,1.7,.38,(.22,.63,1),21)
    west=Set((-5.08,.06,0),pi/2)
    west.stamp('SUIT   /   01',0,-.04,2.32,.128,m.dark)
    west.box(0,-.018,2.59,1.34,.045,.034,m.ice)


def purge(m,spec):
    doors = spec['doors']
    remove('door_to_lab','door_to_lab_2','decontamination_control_panel')
    opening_hatch(Set((0,-1.92,0),pi), m, doors)
    opening_hatch(Set((0,7.71,0),0), m, doors)
    swap('cyl1',m.slate)
    swap('box1',m.steel)
    for x,angle in [(-1.3,pi/2),(1.45,-pi/2)]:
        side=Set((x,0,0),angle)
        for z,r in ((.27,.023),(.354,.013),(2.56,.034),(2.69,.019)):
            side.rod((-7.74 if x<0 else -2,-.024,z),(2 if x<0 else 7.74,-.024,z),r,m.steel)
        for y in (.9,3.96,6.37):
            t=y*(-1 if x<0 else 1)
            side.box(t,-.024,.312,.095,.075,.19,m.slate)
            side.box(t,-.024,2.62,.105,.093,.26,m.slate)
            side.box(t,-.01,1.952,.733,.029,.422,m.slate)
            for i in range(7):
                side.box(t,-.029,1.816+i*.045,.642,.025,.02,m.steel)
            side.stamp('CAUTION    /    GAS',t,-.021,1.59,.082,m.dark)
    s=Set((-1,3.6,0),0)
    for z in (.03,.135,.82,.962):
        disc(s,0,0,z,.3,.03,m.steel)
    s.box(0,0,1.3,.66,.748,.6,m.slate,.021)
    for sign in (-1,1):
        s.box(sign*.3,0,1.3,.036,.747,.58,m.steel)
    s.box(-.11,-.379,1.39,.269,.012,.192,m.dark)
    s.stamp('PURGE',-.11,-.394,1.412,.053,m.cyan)
    s.box(-.11,-.388,1.35,.17,.008,.015,m.hot)
    for i in range(5):
        x=-.22+.108*i
        s.rod((x,-.366,1.16),(x,-.398,1.16),.035,m.steel)
        s.rod((x,-.397,1.16),(x,-.412,1.16),.025,m.warm if i==4 else m.dark)
        s.box(0,.378,1.19+i*.052,.38,.012,.03,m.dark)
    s.rod((.152,-.37,1.395),(.152,-.41,1.395),.087,m.dark)
    s.rod((.152,-.407,1.395),(.152,-.43,1.395),.063,m.hot)
    s.lamp(0,-.55,2.38,.65,.31,(.16,.65,.94),29)
    for fx in spec['emitters']:
        x,y,z=fx['pos']
        valve=Set((x,-z,y),pi/2 if x<0 else -pi/2)
        valve.box(0,-.009,0,.373,.02,.432,m.slate)
        valve.rod((0,0,0),(0,-.058,0),.122,m.steel,24)
        valve.rod((0,-.056,0),(0,-.066,0),.086,m.dark,24)
        valve.box(0,-.02,.168,.17,.012,.019,m.hot)
        for dx in (-.11,.11):
            valve.rod((dx,-.027,.2),(dx,-.027,2.86-y),.019,m.steel)
    s=Set((0,0,0),0)
    for x in (-1.12,1.25):
        s.box(x,2.86,.0004,.215,9.64,.0006,m.dark,0)
        for i in range(121):
            s.box(x,-1.91+i*.079,.0009,.196,.04,.0006,m.steel,0)
    for y in (-.58,1.97,4.87,7.08):
        s.box(.075,y,2.896,2.75,.16,.11,m.slate)
        s.box(.075,y,2.83,1.54,.08,.026,m.hot)
        for x in (-1.282,1.432):
            s.box(x,y,1.45,.034,.148,2.9,m.slate)
            s.box(x*.979,y,1.72,.026,.067,1.934,m.hot)
        s.lamp(.075,y,2.76,1.51,.12,(1,.085,.027),32)


def hall(m,lights,doors):
    remove('door','door_frame','door_2','neon_back','neon_front','vending_panel','terminal_screen')
    opening_hatch(Set((4.5,7.9,0),0), m, doors,1.2)
    opening_hatch(Set((-5.92,-.05,0),pi/2), m, doors,1.2)
    opening_hatch(Set((5.995,2.6,0),-pi/2), m, doors,1.2)
    swap('terminal',m.slate)
    term=Set((5.15,4.5,0),-pi/2)
    term.box(0,-.018,.95,.9,.03,.5,m.dark)
    term.stamp('B4   /   SERVICE',0,-.04,1.06,.08,m.cyan)
    for i in range(6):
        term.box(-.115,-.04,.775+i*.033,.488,.008,.009,m.teal,0)
    term.box(.257,-.04,.856,.143,.01,.143,m.cyan)
    lights((4.87,4.5,1.06),(.02,.85,1),14)
    remove('vending')
    swap('crate_top',bpy.data.objects['crates'].data.materials[0])
    swap('pillar',m.slate)
    s=Set((.6,.9,0),0)
    s.box(0,.341,1,1,.518,2,m.slate)
    for x in (-.45,.45):
        s.box(x,.044,1,.099,.088,2,m.slate)
    for z,h in ((.35,.7),(1.9,.2)):
        s.box(0,.044,z,.81,.088,h,m.slate)
    s.box(0,.073,1.25,.8,.034,1.1,m.dark)
    s.stamp('F U E L   /   0 4',0,-.021,1.897,.099,m.ice)
    s.box(0,-.012,.42,.613,.026,.287,m.dark)
    s.box(0,-.029,.52,.57,.012,.03,m.steel)
    for row in range(5):
        y=.73+.206*row
        s.box(0,.012,y,.78,.02,.021,m.enamel)
        for i in range(7):
            x=-.327+.109*i
            disc(s,x,.017,y+.01,.034,.151,(m.teal,m.rust,m.bone,m.blue)[(row+i//3)%4])
            disc(s,x,.017,y+.072,.035,.038,m.enamel)
    s.box(0,-.022,1.258,.798,.006,1.096,m.glass)
    s.box(.465,-.02,1.19,.051,.041,.197,m.cyan)
    s.lamp(0,-.028,1.78,.74,.07,(.14,.72,1),9)
    for x,y,w,yaw in [(-3,1.46,5,0),(4.5,-1.46,2.6,pi)]:
        rail=Set((x,y,2.45),yaw)
        rail.box(0,0,0,w,.058,.113,m.slate)
        rail.rod((-w/2,-.048,0),(w/2,-.048,0),.035,m.pink)
        for j in range(13):
            rail.box((j-6)*(w-.07)/12,-.036,0,.024,.13,.149,m.dark)
        rail.lamp(0,-.18,0,w,.123,(1,.048,.43),36*w)
    s=Set((0,0,0),0)
    remove('pipes')
    s.box(3.127,6,1.6,.151,1.598,3.2,m.dark)
    for j in range(8):
        y=5.3+j*.2
        s.rod((3.272,y,0),(3.272,y,3.2),.078,m.steel,24)
        for z in (.12,.8,2.38,3.06):
            disc(s,3.272,y,z,.082,.048,m.teal if j%2 else m.slate)
    for z in (.18,2.47):
        s.box(3.335,6,z,.032,1.6,.064,m.slate)
    for i in range(3):
        s.box(-4.72+.52*i,-1.15,.449,.508,.476,.053,m.teal,.022)
    for y in (3.52,6.94):
        s.box(4.5,y,3.083,2.98,.193,.19,m.slate)
        s.box(4.5,y,2.971,1.861,.08,.037,m.warm)
        s.lamp(4.5,y,2.93,1.74,.22,(1,.49,.21),60)
    side=Set((6,0,0),-pi/2)
    for z in (.23,.313,2.68,2.77):
        side.rod((-1.5,-.025,z),(8,-.025,z),.023,m.steel)
    for x in (-.1,1.46,3.71,5.63,7.53):
        side.box(x,-.02,2.721,.08,.08,.211,m.dark)
    for x in (1.163,4.87,6.84):
        side.box(x,-.014,1.84,.798,.036,.52,m.slate)
        for j in range(9):
            side.box(x,-.036,1.644+j*.049,.737,.027,.02,m.steel)
    side.stamp('B4',3.69,-.027,1.55,.417,m.dark)
    side.stamp('SERVICE  ACCESS',3.69,-.029,1.247,.084,m.dark)
    side.box(4.5,-.017,1.47,1.217,.04,.16,m.slate)
    side.stamp('AUX    /    TERMINAL',4.5,-.043,1.47,.087,m.ice)
    term.box(0,.39,1.202,1.165,.724,.006,m.slate)
    for j in range(10):
        term.box(0,.22+j*.039,1.207,.822,.024,.004,m.dark,0)
    for x in (-.548,.548):
        term.box(x,.364,1.208,.034,.64,.014,m.steel)
    wall=Set((1.99,1.485,0),0)
    wall.box(0,-.016,1.563,1.73,.038,.586,m.slate)
    wall.stamp('B4    >',0,-.042,1.66,.25,m.bone)
    wall.stamp('SERVICE   /   OFFICE',0,-.042,1.4,.098,m.ice)


def office(m,lights,spec,plan):
    doors = spec['doors']
    remove('door','door_frame','desk','couch','shelf','rack_leds','neon_sign')
    opening_hatch(Set((0,-2.9,0),pi), m, doors,1.2)
    # Guides for the AI painter follow the designer's furniture transforms.
    def placement(name):
        p = next(p for p in spec['props'] if p['name']==name)
        x, y, z = p['pos']
        return Set((x,-z,y),p.get('rot',0)*pi/180)
    s=placement('desk')
    console(s,m,2,.9,.75,3)
    screen('monitor',placement('monitor'),m,.9,.55)
    keys(s,m,-.089,-.19)
    for i in range(3):
        s.box(-.65,-.06,.754+i*.005,.208,.291,.004,m.bone).rotation_euler.z=i*.19
    couch=placement('couch')
    couch.box(0,0,.166,1.796,.796,.332,m.slate,.03)
    couch.box(0,.279,.473,1.8,.242,.454,m.teal,.053)
    for sign in (-1,1):
        couch.box(sign*.389,-.113,.389,.772,.563,.144,m.teal,.038)
        couch.box(sign*.388,.158,.598,.76,.18,.298,m.teal,.055)
        couch.box(sign*.828,-.061,.506,.14,.67,.356,m.slate,.033)
    shelf=Set((3.65,0,0),-pi/2)
    shelf.box(0,.246,1,2.2,.108,2,m.slate)
    for x in (-1.071,0,1.071):
        shelf.box(x,0,1,.058,.6,2,m.steel)
    for j in range(6):
        z=.032+.388*j
        shelf.box(0,0,z,2.2,.6,.05,m.slate)
        if j==5: break
        for sign in (-1,1):
            # Leave the Blodex shelf open at z=.89, on the south half.
            if j==2 and sign>0: continue
            for i in range(8):
                x=sign*(.103+i*.121)
                h=.227+.075*sin(i*2-j)
                shelf.box(x,-.048,z+.025+h/2,.107,.381,h,(m.blue,m.enamel,m.amber,m.slate)[(i//3+j)%4])
                shelf.box(x,-.241,z+.117,.076,.008,.044,m.bone)
    shelf.box(0,-.285,1.988,2.16,.031,.023,m.warm)
    shelf.lamp(0,-.46,2.23,1.99,.23,(1,.57,.32),41)
    swap('racks',m.dark)
    racks=Set((-3.3,.4,0),pi/2)
    for i in range(3):
        x=(i-1)*.78
        racks.box(x-.378,-.012,1.195,.044,.026,2.39,m.steel)
        for j in range(13):
            racks.box(x,-.006,.17+j*.174,.712,.017,.155,m.slate)
            for k in range(4):
                racks.box(x-.28+.127*k,-.017,.17+j*.174,.11,.015,.083,m.dark)
                racks.box(x-.28+.127*k,-.026,.19+j*.174,.081,.008,.009,m.steel)
            racks.box(x+.19,-.017,.17+j*.174,.021,.01,.101,m.steel)
            racks.box(x+.26,-.021,.18+j*.174,.055,.01,.015,m.hot if j==6 else m.cyan)
    lights((-3.01,.26,1.07),(.1,1,.75),23)
    sign=Set((1.6,2.96,2.375),0)
    sign.box(0,0,0,1.6,.04,.35,m.dark)
    sign.stamp('ORISON    /    B4',0,-.026,0,.147,m.pink)
    lights((1.6,2.69,2.33),(1,.072,.44),33)
    lights((0,1.07,1.3),(.06,.72,1),19)

def dress(spec, plan, lights):
    doors = spec['doors']
    m=palette()
    m.hot=finish('Alert',(1,.045,.009),glow=5)
    m.warm=finish('Task',(1,.5,.16),glow=5)
    m.pink=finish('Arc',(1,.095,.47),glow=6)
    m.holo=finish('Projection',(.025,.39,.61),glow=1.5)
    m.holo.node_tree.nodes.get('Principled BSDF').inputs['Alpha'].default_value=.48
    rid=spec['id'][3:]
    if rid=='tank_room':
        lab(m,lights,doors)
    elif rid=='hall':
        hall(m,lights,doors)
    elif rid=='office':
        office(m,lights,spec,plan)
    elif rid=='decontamination':
        purge(m,spec)
