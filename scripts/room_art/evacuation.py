"""Failed evacuation on B3. Room coordinates are (x, z, height)."""
from math import sin, cos, pi, tau, radians
from random import Random
import bpy
from geometry import box, pipe, loc, mat, slab, make


def dress(spec, props, steel, gun, black, concrete, yellow, label, group):
    sc = bpy.context.scene
    rng = Random(934)
    rust = mat("Broken reinforcement", (.17,.074,.032), .66, .52, bump=.003)
    red = mat("Emergency battery", (1,.024,.009), .3, 0, 5)
    cold = mat("Shorted ballast", (.55,.78,1), .21, 0, 4)
    phosphor = mat("Escape strip", (.53,.92,.78), .42, 0, .86)
    for m in (red,cold,phosphor):
        m["keep_power"] = True

    def cable(a,b,sag,r=.013,m=black):
        prev=a
        for i in range(1,17):
            t=i/16
            u,v,h=[x+(y-x)*t for x,y in zip(a,b)]
            p=(u,v,h-sag*4*t*(1-t))
            pipe(prev,p,r,m)
            prev=p

    for light in spec["lights"]:
        if light["name"] not in ("checkpoint","offices","fault"):
            continue
        x,h,z=light["pos"]
        if light["name"]=="fault":
            pipe((x,z,h),(x+.19,z,h+.036),.022,cold)
            cable((x,z,h),(x-.19,z-.58,2.95),.12)
            continue
        start=len(sc.objects)
        box(0,0,h-.063,.247,.091,.249,gun)
        pipe((0,.085,h-.02),(0,.085,h+.131),.077,red)
        for k in range(8):
            u,v=.086*sin(k*pi/4),.085+.086*cos(k*pi/4)
            pipe((u,v,h-.037),(u,v,h+.142),.005,steel)
        for k in range(3):
            y=h-.04+.09*k
            pipe((0,.085,y),(0,.085,y+.014),.095,gun)
        group(start,1.411 if x else 0,z if x else -16.89,-pi/2 if x else 0,"Emergency circuit")

    # Mark the escape direction even when the wall readers are down.
    for side,z,title in [(-1,-15.58,"MUSTER   /   03"),(1,-10.51,"CHECKPOINT"),(-1,-4.27,"EVACUATION"),(1,2.11,"EVACUATION")]:
        start=len(sc.objects)
        box(0,0,1.51,1.224,.043,.294,gun)
        box(0,.026,1.53,1.18,.012,.254,black)
        label(side*.129,.038,1.658,title,.108,phosphor)
        u=-side*.475
        for dh in (-.08,.08):
            pipe((u,.04,1.66),(u+side*.088,.04,1.66+dh),.012,phosphor)
        pipe((u,.04,1.66),(u+side*.193,.04,1.66),.012,phosphor)
        group(start,side*1.436,z,-side*pi/2,"Evacuation route")

    # Loose straps droop outside the empty stretcher.
    p=props["evac_gurney"]
    start=len(sc.objects)
    for v in (-.45,.31):
        box(.064,v,.911,.54,.057,.01,black)
        box(-.184,v,.919,.062,.066,.013,steel)
        for k in range(5):
            cable((-.34,v+k*.009,.92),(-.406,v+.067+k*.009,.531),.045,.006)
    for side in (-1,1):
        for v in (-.66,.68):
            pipe((side*.325,v,.754),(side*.325,v,1.078),.016,steel)
        pipe((side*.325,-.66,1.078),(side*.325,.68,1.078),.018,steel)
    group(start,p["pos"][0],p["pos"][2],radians(p.get("rot",0)),"Stretcher restraints")

    # Open cable trays with a loose cover at each failure.
    for x,z,drop in [(.6,-8.13,.63),(-.62,-2.62,.77),(.45,5.17,1.18)]:
        box(x,z,2.914,.767,1.78,.086,black)
        for side in (-1,1):
            box(x+.394*side,z,2.861,.043,1.89,.131,steel)
        for i in range(5):
            u=x-.302+i*.144
            cable((u,z-.867,2.93),(u+.067,z+.84,2.94),drop*(.52+i*.121),.013+(i%2)*.007,gun if i%2 else rust)
        start=len(sc.objects)
        box(0,0,-.024,.768,.95,.038,gun)
        for i in range(9):
            box(0,i*.083-.36,-.043,.645,.047,.015,black)
        for ob in list(sc.objects)[start:]:
            ob.location=loc(x,z+.546,2.59)
            ob.rotation_euler=(.76,.08,.046)

    p=props["south_collapse"]
    front=p["pos"][2]-p["size"][2]*.5
    box(0,front+1.86,0,3.2,.25,3,black)
    # Fracture each chunk independently. Tilt the sheared faces toward the lane.
    def fragment(x,z,y,r,t,m):
        n=rng.randrange(5,9)
        angles=[(i+rng.uniform(-.22,.22))*tau/n for i in range(n)]
        ring=[(r*cos(a)*rng.uniform(.73,1),r*sin(a)*rng.uniform(.59,1.04)) for a in angles]
        vs=[(a,b,-t*.47) for a,b in ring]+[(a*.82,b*.82,t*rng.uniform(.31,.77)) for a,b in ring]
        fs=[list(reversed(range(n))),list(range(n,n*2))]
        fs.extend((i,(i+1)%n,n+(i+1)%n,n+i) for i in range(n))
        ob=make("Spalled slab",vs,fs,m,min(.007,r*.047))
        ob.location=loc(x,z,y)
        ob.rotation_euler=(rng.uniform(-.63,.65),rng.uniform(-.7,.67),rng.uniform(-pi,pi))
    for j in range(8):
        for i in range(9):
            x=-1.52+i*.384+rng.uniform(-.11,.12)
            z=front+.33+j*.18+rng.uniform(-.12,.12)
            fragment(x,z,.083+j*.32,rng.uniform(.38,.72),rng.uniform(.24,.57),concrete if i%4 else gun)
    for i in range(114):
        x=rng.uniform(-1.48,1.48)
        r=rng.uniform(.024,.158)
        z=front-rng.random()**2*1.27
        if z<front-.38:r*=.41
        fragment(x,z,r*.21,r,r*.49,concrete if i%6 else steel)
    for side in (-1,1):
        for i in range(6):
            a=side*(1.36-i*.102)
            b=(a,front+.38,1.12+i*.116)
            c=(a-side*.136,front+.07,1.034+i*.119)
            pipe(b,c,.016,rust)
            pipe(c,(a-side*.33,front-.16,1.24+i*.102),.016,rust)
    for u,h,angle in [(-.32,1.07,-.63),(.78,.74,.92)]:
        start=len(sc.objects)
        box(0,0,-.12,2.95,.058,.24,gun)
        for side in (-1,1):
            box(0,0,.112*side,2.95,.242,.029,steel)
        for i in range(13):
            pipe((i*.21-1.26,-.033,0),(i*.21-1.26,-.05,0),.018,steel)
        for obj in list(sc.objects)[start:]:
            obj.location=loc(u,front+.118,h)
            obj.rotation_euler=(.08,angle,.115)
    for i in range(5):
        cable((-1.37+i*.08,front-.57,2.92),(.96,front+.475,2.52),.69+.118*i,.013,black)

    tube=mat("Aquamarine service lamp",(.52,.96,.93),.23,0,9)
    tube["keep_power"]=True
    for light in spec["lights"]:
        if light["name"] not in ("north","feed","south"):
            continue
        x,h,z=light["pos"]
        box(x,z,2.788,1.3,.32,.184,gun)
        for k in (-1,1):
            pipe((x-.564,z+k*.064,2.77),(x+.564,z+k*.064,2.77),.036,tube)
            box(x+k*.58,z,2.718,.068,.3,.103,steel)
        for j in range(-5,6):
            pipe((x+j*.1,z-.15,2.72),(x+j*.1,z+.15,2.72),.005,gun)

    coolant_return(spec,steel,gun,black,rust,rng)


def coolant_return(spec,steel,gun,black,rust,rng):
    """Keep the break, wet mask and particle origin on the same editor anchor."""
    leak=next((e for e in spec.get("emitters",[]) if e.get("id")=="rupture"),None)
    if not leak:
        return
    x,h,z=leak["pos"]
    enamel=mat("Chilled return",(.028,.22,.21),.32,.48,bump=.001)
    pipe((x,z-5,2.54),(x,z,2.54),.089,enamel)
    pipe((x,z-5,2.54),(1.6,z-5,2.54),.089,enamel)
    for k in range(6):
        v=z-k*.93
        pipe((x,v-.048,2.54),(x,v+.048,2.54),.116,steel)
        pipe((x,v,2.54),(x,v,2.96),.028,gun)
    pipe((x,z,2.54),(x,z,h),.085,enamel)
    for y in (h,h+.101):
        pipe((x,z,y),(x,z,y+.04),.123,steel)
    pipe((x,z,h-.006),(x,z,h),.072,black)
    for i in range(8):
        a=tau*i/8
        u,v=x+.101*cos(a),z+.101*sin(a)
        pipe((u,v,h-.017),(u,v,h+.05),.013,rust)
    wet=mat("Cold runoff",(.042,.083,.087),.067,.65,bump=.00072)
    def pool(u,v,w,d,y):
        vs=[loc(u,v,y)]
        for i in range(160):
            a=tau*i/160
            r=1+.088*sin(5*a+u)+.062*cos(9*a)+.038*sin(17*a)+.028*cos(27*a)
            vs.append(loc(u+w*cos(a)*r,v-d*sin(a)*r,y))
        ob=make("Runoff",vs,[(0,i+1,(i+1)%160+1) for i in range(160)],wet,0)
        ob["reflection_mask"]="runoff"
    pool(.21,z+.19,1.164,1.85,.012)
    pool(x,z,.51,.84,.013)
    for i in range(22):
        a=tau*i/22
        pool(.23+1.12*cos(a),z+.2+1.89*sin(a),rng.uniform(.028,.144),rng.uniform(.04,.21),.009+i*.00008)
    for radius in (.081,.162,.29):
        bpy.ops.mesh.primitive_torus_add(major_radius=radius,minor_radius=.004,location=loc(x,z,.013))
        bpy.context.object.data.materials.append(wet)
