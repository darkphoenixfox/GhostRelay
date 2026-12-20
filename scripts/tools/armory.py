"""Armory scenery. Leave the bench ends and the front half of the cases for live pickups."""
from math import pi
from mathutils import Vector
from scenic import Set, finish


def dress(spec, light):
    steel = finish('Titanium', (.34,.39,.39),.37,.64)
    gun = finish('Parkerized', (.061,.082,.084),.45,.42)
    ink = finish('Graphite', (.009,.015,.021))
    pale = finish('Paper', (.76,.74,.62),.74)
    red = finish('Oxide red', (.55,.038,.009))
    orange = finish('Alert', (.92,.34,.018))
    olive = finish('Ammo tin', (.103,.136,.076),.49,.33)
    led = finish('Inspection', (.42,.87,1),glow=4)
    gold = finish('Warning', (1,.26,.04),glow=2)
    props = {p['name']:p['pos'] for p in spec['props']}

    def poster(pos, angle, warning):
        s = Set(pos,angle)
        b = s.box
        b(0,0,0,1.08,.015,1.44,pale)
        b(0,-.01,.536,1.02,.009,.29,red)
        s.stamp('WEAPON SAFETY',0,-.018,.536,.096,pale)
        b(0,-.012,.025,.973,.008,.645,gun)
        # Side-view pictogram and a red prohibition stripe.
        b(-.035,-.021,.119,.69,.01,.124,pale)
        b(.153,-.021,-.039,.142,.01,.319,pale).rotation_euler.y=-.28
        for x in (-.08,.074):
            b(x,-.022,-.007,.021,.009,.142,pale)
        b(0,-.023,-.081,.167,.008,.023,pale)
        b(-.297,-.023,.197,.038,.008,.045,pale)
        if warning:
            b(0,-.032,.029,.081,.009,.824,red).rotation_euler.y=.81
        else:
            for i in range(3):
                b(-.295,-.03,-.078-i*.069,.17,.009,.026,orange)
        s.stamp('NO LIVE ROUNDS' if warning else 'CLEAR FIRST',0,-.021,-.406,.091,ink)
        s.stamp('CHECK CHAMBER' if warning else 'BEFORE RETURN',0,-.021,-.536,.074,ink)
        b(0,-.015,-.635,.973,.006,.029,red)

    def tin(x,y,z,angle):
        s = Set((x,y,z),angle)
        b = s.box
        b(0,0,.014,.442,.251,.028,olive)
        for k in (-1,1):
            b(k*.212,0,.105,.018,.25,.205,olive)
            b(0,k*.119,.105,.425,.014,.205,olive)
            b(k*.21,-.012,.11,.031,.105,.042,steel)
        b(0,0,.049,.401,.219,.026,ink)
        for i in range(7):
            b((i-3)*.056,0,.082,.008,.207,.058,gun)
        b(0,.122,.319,.446,.025,.234,olive).rotation_euler.x=-.14
        b(0,.103,.318,.389,.012,.174,gun).rotation_euler.x=-.14
        b(0,-.13,.14,.407,.009,.027,orange)
        s.stamp('AMMO    04',0,-.137,.077,.046,pale)
        b(0,.122,.445,.11,.034,.04,steel)

    # Six stripped weapons bays. Numbered doors on bent hinges, slotted
    # stocks and barrel clips still fitted to the back plates.
    x,_,y = props['racks']
    y = -y
    racks = Set((x,y,0),0)
    b = racks.box
    b(0,.175,1.01,3.6,.044,2.01,gun)
    b(0,0,.075,3.6,.39,.15,ink)
    b(0,0,2.01,3.63,.43,.107,steel)
    b(0,-.106,2.234,3.6,.094,.291,ink)
    racks.stamp('ARMORY    /    B3',0,-.16,2.232,.177,pale)
    for k in (-1,1):
        b(k*1.39,-.159,2.229,.548,.02,.036,gold)
    for i in range(7):
        b(i*.6-1.8,0,1.046,.028,.394,1.9,steel)
    for i in range(6):
        cx = i*.6-1.5
        b(cx,0,1.61,.574,.392,.034,steel)
        b(cx,0,.267,.574,.39,.055,gun)
        b(cx,-.082,1.575,.435,.047,.018,led)
        b(cx,-.209,2.01,.215,.014,.085,ink)
        racks.stamp('0'+str(i+1),cx,-.218,2.01,.073,pale)
        for j in range(4):
            px = cx+(j-1.5)*.136
            b(px,.144,.92,.076,.027,1.193,ink)
            b(px,.09,.63,.104,.082,.54,gun)
            b(px,-.024,.306,.114,.234,.034,ink)
            for k in (-1,1):
                b(px+k*.048,.055,1.232,.02,.184,.051,steel)
                b(px+k*.048,-.039,1.232,.022,.042,.058,orange)
                b(px+k*.05,-.012,.338,.016,.234,.06,steel)
        if i in (0,3,5):
            side = -1 if i==0 else 1
            door = Set((cx+side*.284,y-.206,.13),side*{0:1.04,3:.37,5:1.21}[i])
            mid = -side*.27
            door.root.rotation_euler.y=.037 if i==0 else -.016
            door.box(mid,0,.908,.539,.035,1.815,gun,.012)
            door.box(mid,-.021,.908,.469,.015,1.72,steel)
            for level in (.15,1.458):
                for j in range(5):
                    door.box(mid,-.032,level+j*.048,.337,.026,.023,ink)
            door.box(mid*1.64,-.055,.841,.081,.082,.24,ink)
            door.box(mid*1.63,-.112,.87,.037,.04,.162,orange).rotation_euler.y=.25
            door.stamp('0'+str(i+1),mid,-.037,1.23,.155,ink)
        else:
            b(cx,.017,1.759,.39,.211,.242,olive)
            b(cx,-.1,1.769,.238,.024,.044,orange)
    poster((-2.58,4.876,1.61),0,True)
    poster((2.57,4.876,1.61),0,False)
    poster((-.24,-4.875,1.61),pi,False)
    poster((-3.476,-.38,1.62),pi/2,True)
    # Stack of transport chests, leaving pickup height at 0.80 m.
    x,_,y = props['crates']
    stack = Set((x,-y,0),pi)
    for k in (-1,1):
        for j in range(2):
            z = .2+j*.4
            stack.box(.359*k,0,z,.708,1.238,.389,olive,.034)
            stack.box(.359*k,0,z+.125,.711,1.244,.065,gun)
            stack.box(.359*k,-.624,z,.316,.023,.072,ink)
            stack.stamp('ORD  /  04',.359*k,-.64,z,.049,pale)
            for a in (-1,1):
                stack.box(.359*k+a*.25,-.621,z+.068,.063,.042,.143,steel)
                stack.box(.711*k,.377*a,z,.027,.059,.37,gun)
    tin(2.31,-4.498,.8,pi-.11)
    tin(2.994,-4.479,.8,pi+.213)
    tin(-2.87,-2.61,.904,1.47)
    tin(-2.83,-3.22,.904,1.89)
    # Empty issue counter on the opposite wall, with numbered key hooks.
    shelf = Set((1.04,-4.858,1.39),pi)
    shelf.box(0,0,0,1.11,.056,1.03,gun)
    for i in range(5):
        for j in range(3):
            px,pz = (i-2)*.199,(j-1)*.285
            shelf.box(px,-.046,pz,.138,.027,.126,ink)
            shelf.rod((px,-.048,pz),(px,-.147,pz+.042),.012,steel)
            shelf.box(px,-.037,pz+.097,.085,.014,.03,orange)
    light(Vector((0,3.83,1.64)),(.44,.77,1),68,.44)
    light(Vector((.64,-3.52,2.31)),(1,.63,.4),68,.5)
    light(Vector((-2.61,-2.35,2.14)),(.53,.84,1),44,.43)
