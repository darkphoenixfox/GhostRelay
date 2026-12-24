"""B4 transfer well. Dimensions in room metres, (east, south, height)."""
from math import sin, cos, pi
from random import Random
from pathlib import Path
import bpy
from mathutils import Vector
from geometry import box, loc, mat, pipe, slab


def prints():
    # Build these with the leaves so the transition portrait carries the marks.
    m = mat("Dried transfer", (.064,.002,.001), .51)
    rng = Random(32)
    for x,h,a in ((-.23,1.42,.37),(.29,1.32,-.27),(.13,.87,.55)):
        def point(u,v):
            return (x+u*cos(a)-v*sin(a),.129,h+v*cos(a)+u*sin(a))
        for i in range(28):
            u,v = rng.uniform(-.041,.041),rng.uniform(-.032,.04)
            pipe(point(u,v),point(u,v-.04),rng.uniform(.004,.016),m)
        for i in range(5):
            u = (i-1.6)*.023
            v = .045 if i<4 else -.014
            end = .145-abs(i-2)*.018 if i<4 else .06
            pipe(point(u,v),point(u*1.65,end),.011,m)
        for i in range(6):
            p=point(rng.uniform(-.04,.04),-.042)
            pipe(p,(p[0],p[1],p[2]-rng.uniform(.03,.38)),.004,m)


def dress(props, steel, gun, black, wall, bronze, white, label, concrete):
    rng = Random(804)
    red = mat("Beacon", (1,.038,.009),.3,0,5)
    cold = mat("Inspection strip", (.61,.87,1),.3,0,4)
    rust = mat("Sheared steel",(.089,.043,.027),.64,.52,bump=.002)

    def cable(a,b,sag,r=.018):
        x,z,h=a
        last=a
        for i in range(1,17):
            t=i/16
            p=(x+(b[0]-x)*t,z+(b[1]-z)*t,h+(b[2]-h)*t-4*t*(1-t)*sag)
            pipe(last,p,r,black)
            last=p

    # Double channels, guide shoes and counterweight ropes visible above B3 lift.
    X=props['door_lz_north_b3']['pos'][0]
    box(X,3.966,2.24,1.54,.12,3.76,gun)
    for x in (X-.79,X+.84,-1.21,3.66):
        box(x,3.82,0,.27,.39,6,wall)
        for h in (.02,2.64,4.52,5.68):
            box(x,3.81,h,.293,.43,.14,gun)
            for u in (-.07,.07):
                pipe((x+u,3.6,h+.07),(x+u,3.58,h+.07),.016,steel)
    for side in (-1,1):
        x=X+side*.59
        box(x,3.802,2.34,.067,.16,3.65,gun)
        box(x,3.73,2.34,.13,.025,3.65,steel)
        for h in (2.78,3.71,4.65,5.58):
            box(x,3.82,h,.22,.21,.08,gun)
        for i in range(3):
            u=X+side*(.18+i*.052)
            pipe((u,3.8,2.4),(u,3.8,6),.013,steel)
    for h in (2.53,4.22,5.62):
        box(X,3.651,h,1.54,.063,.133,gun)
        for y in (h,h+.13):
            box(X,3.651,y,1.56,.156,.025,rust)
    box(X,3.69,2.235,1.47,.16,.3,gun)
    label(X,3.6,2.39,"SEC-04   //   LIFT-03",.137,white).rotation_euler.z=pi
    box(X,3.67,2.232,.68,.09,.024,cold)
    for x,z,h in ((2.44,3.53,2.35),(-1.21,3.53,2.45),(-2.95,-3.84,4.2)):
        box(x,z+.075,h-.174,.206,.075,.348,gun)
        pipe((x,z,h-.11),(x,z,h+.11),.063,red)["powered_lamp"]=True
        for y in (-.133,-.064,.05,.11):
            pipe((x,z,h+y),(x,z,h+y+.02),.078,gun)
        for i in range(6):
            u,v=x+.075*cos(i*pi/3),z+.075*sin(i*pi/3)
            pipe((u,v,h-.12),(u,v,h+.12),.006,black)

    # Overhead bridge crane, trailing flex, trolley and suspended hook.
    for z in (-2.32,1.28,3.51):
        box(0,z,5.44,8,.08,.51,gun)
        for h in (5.43,5.9):
            box(0,z,h,8,.32,.053,steel)
        for x in (-3.7,-2.4,-1.1,.2,1.5,2.8,3.7):
            box(x,z,5.45,.036,.28,.46,steel)
    for x in (-.61,.01):
        box(x,0,5.12,.08,7.8,.31,bronze)
        for h in (5.12,5.38):
            box(x,0,h,.21,7.8,.05,gun)
        for i in range(5):
            z=-3.6+1.42*i
            cable((x,z,5.25),(x,z+1.42,5.25),rng.uniform(.24,.71))
    box(-.3,2.82,4.91,.96,.46,.21,gun)
    for x in (-.385,-.215):
        pipe((x,2.82,4.25),(x,2.82,4.94),.016,steel)
    bpy.ops.import_scene.gltf(filepath=str(Path(__file__).parent/"library/hoist.glb"))
    for obj in bpy.context.selected_objects:
        if not obj.parent:
            obj.location += Vector(loc(-.3,2.82,4.02))
        if obj.type=="MESH":
            obj.data.materials.clear()
            obj.data.materials.append(bronze if "block" in obj.name else steel)
            obj.modifiers.new("Edge","BEVEL").width=.004

    # A maintenance gallery over the passage meets the existing switchback.
    box(-.434,3.37,3,2.27,1.18,.19,gun)
    for i in range(4):
        x=-1.52+i*.72
        pipe((x,2.81,3.18),(x,2.81,4.09),.023,steel)
        box(x,2.78,2.95,.11,.08,.24,steel)
    for h in (3.62,4.09):
        pipe((-1.54,2.81,h),(.64,2.81,h),.024,steel)
    for z in (-2.3,2.78):
        for i in range(3):
            cable((-1.5,z,3),(.55,z,3),.25+i*.12,.014)
    for x,z,h in ((-.14,2.89,2.89),(1,-2.49,2.91),(-1.96,-2.49,2.91)):
        box(x,z,h,.92,.162,.09,gun)
        box(x,z,h-.03,.81,.11,.035,cold)
    for x in (-3.83,3.83):
        for h in (4.65,4.95,5.14):
            pipe((x,-4,h),(x,4,h),.105 if h==4.65 else .07,gun)
            for z in (-3,-1,1,3):
                pipe((x,z,h),(x,z+.076,h),.13,steel)
        for z in (-.69,2.88):
            box(x,z,0,.24,.31,4.5,wall)
            for h in (.04,2.76,4.35):
                box(x,z,h,.29,.37,.14,gun)
    for x in (-2.58,2.51):
        for i in range(3):
            u=x+i*.087
            pipe((u,-3.82,0),(u,-3.82,5.7),.033,gun)
            cable((u,-2.31,5.55),(u,1.28,5.55),.68+i*.22,.025)


    # Crushed concrete under the torn flight, fine fragments feather out onto the aisle.
    x,z = (props["flight_1"]["pos"][i] for i in (0,2))
    for i in range(425):
        big=i<154
        dx=rng.uniform(-.76,.62) if big else rng.uniform(-1.35,1.04)
        dz=rng.uniform(-1.42,.86) if big else rng.uniform(-1.35,1.38)
        r=rng.uniform(.13,.33) if big else rng.uniform(.017,.113)
        pts=[(r*rng.uniform(.6,1.22)*cos(k*pi/3),r*rng.uniform(.42,.93)*sin(k*pi/3)) for k in range(6)]
        t=r*rng.uniform(.36,.86)
        piece=slab("Spall",pts,-t/2,t,rng.choice([concrete,concrete,concrete,gun]),b=.004)
        for v in piece.data.vertices:
            v.co.z += .23*t*sin(v.index*42+i)
        piece.rotation_euler=(rng.uniform(-.53,.61),rng.uniform(-.5,.5),rng.uniform(0,pi))
        piece.location=loc(x+dx,z+dz,.42*t+max(0,1.31-abs(dx)*1.04-abs(dz+.24)*.89)*(i%13)/13 if big else .48*t)
    for dx,dz,h,angle in ((.21,-.54,.56,-.58),(-.38,.19,.51,.61),(.17,.14,.32,.31)):
        for w,t,offset in ((.04,.18,0),(.17,.025,-.09),(.17,.025,.09)):
            beam=box(0,0,offset-t/2,w,1.63,t,rust)
            beam.location=loc(x+dx,z+dz,h)
            beam.rotation_euler=(angle,.32,.49)
    for i in range(13):
        u=x+rng.uniform(-.48,.5)
        cable((u,1.7,1.31),(u+rng.uniform(-.32,.37),rng.uniform(.8,1.4),rng.uniform(.3,.88)),rng.uniform(.01,.17),.011)
    # Recessed drain channels in the service aisle.
    for x in (-.88,1.96):
        box(x,0,.001,.22,6.1,.003,black,.0004)
        for u in (-.11,.11):
            box(x+u,0,.002,.023,6.12,.005,steel,.001)
        for i in range(108):
            box(x,-3+i*.056,.004,.2,.022,.005,gun,.001)

    # Inspection lights along the fracture and the underside of the gallery.
    for x,z,h in ((-1.55,1.31,4.29),(1.6,-2.16,4.68)):
        for u in (-.48,.48):
            pipe((x+u,z,h),(x+u,z,5.51),.012,black)
        box(x,z,h,1.18,.21,.062,gun)
        for v in (-.05,.05):
            pipe((x-.51,z+v,h-.024),(x+.51,z+v,h-.024),.023,cold)
    for x in (-2.32,2.47):
        for i in range(2):
            u=x+.19*i
            pipe((u,-3.87,.15),(u,-3.87,2.97),.072,gun)
            for y in (.22,.61,2.01,2.83):
                pipe((u,-3.87,y),(u,-3.87,y+.06),.091,steel)
        box(x,-3.74,1.08,.54,.24,.84,gun)
        box(x,-3.599,1.12,.46,.05,.74,steel)
        for i in range(8):
            box(x,-3.57,1.19+i*.031,.37,.02,.018,black)
    for x in (-3.82,3.8):
        for h in (.18,.36):
            pipe((x,-3.8,h),(x,3.84,h),.061,gun)
            for j in range(8):
                pipe((x,j-3.5,h),(x,j-3.42,h),.081,steel)
    # Conduits and junctions on the landing support, away from the floor route.
    for z in (-2.32,-2.16,-.48):
        pipe((-2.64,z,.06),(-2.64,z,3.04),.064,gun)
        for h in (.2,.83,2.52,2.86):
            pipe((-2.64,z,h),(-2.64,z,h+.072),.079,steel)
    for h in (.17,.37,2.59):
        pipe((-2.68,-2.36,h),(-2.68,-.16,h),.042,gun)
    for i in range(3):
        cable((-2.56,-2.34,2.92),(-2.56,-.27,2.92),.29+i*.13,.019)
    box(-2.67,-1.37,.67,.15,.74,.56,gun)
    for i in range(8):
        box(-2.58,-1.37,.73+i*.056,.056,.61,.028,black)
    # Fallen rail and stringer across the missing treads.
    for a,b in [((-1.63,.37,1.48),(-1.59,.77,1.31)),
                ((-1.59,.77,1.31),(-1.33,1.32,.53)),
                ((-1.33,1.32,.53),(-1.61,1.69,.13)),
                ((-1.59,.77,1.31),(-2.03,.96,.58)),
                ((-2.67,1.68,1.25),(-1.58,.04,.17))]:
        pipe(a,b,.032,steel)
    for i in range(218):
        k=rng.uniform(-1.72,-.33)
        v=rng.uniform(-.45,1.86)
        r=rng.uniform(.01,.13)
        chip=slab("Crushed aggregate", [(-r,0),(0,-r),(.8*r,-.4*r),(r,.62*r),(-.39*r,.78*r)],0,r*.57,concrete,b=.002)
        chip.location=loc(k,v,0)
        chip.rotation_euler=(.29,.21,rng.random()*pi)
    for i in range(5):
        cable((-1.22,3.54,5.64),(-3.74,2.21,5.46),.5+i*.14,.021)
    for x in (-1.33,2.9):
        for h in (3.17,4.52,5.34):
            box(x,3.86,h,.61,.19,.107,gun)
    # Small bolted deck plates frame the two grilles.
    for x in (-.88,1.96):
        for i in range(6):
            z=-2.56+i*1.02
            box(x,z,.007,.28,.033,.005,steel,.001)
            for u in (-.143,.143):
                box(x+u,z+.51,.001,.038,1,.005,gun,.001)
                for v in (.04,.96):
                    pipe((x+u,z+v,.006),(x+u,z+v,.009),.012,steel)
    # Continuous high-level maintenance run along south and west walls.
    for x,z,w,d in ((-1.6,3.37,4.52,1.22),(-3.28,2.42,1.21,.68)):
        box(x,z,4.27,w,d,.18,gun)
        for side in (-1,1):
            box(x,z+side*(d/2-.022),4.23,w,.06,.22,steel)
            box(x+side*(w/2-.02),z,4.23,.06,d,.22,steel)
        for i in range(round(w/.08)):
            box(x-w/2+.04+i*.08,z,4.236,.018,d,.035,black,.001)
    for x,z,u,v,count in [(.65,2.76,-2.67,2.76,5),(-2.67,2.76,-2.67,2.08,1),(-2.67,2.08,-3.9,2.08,2)]:
        for i in range(count+1):
            a,b=x+(u-x)*i/count,z+(v-z)*i/count
            pipe((a,b,4.44),(a,b,5.25),.018,steel)
        for y in (4.72,4.97,5.25):
            pipe((x,z,y),(u,v,y),.019,steel)
    for z in (2.65,2.16):
        box(-2.65,z,1.81,.12,.12,2.48,gun)
    for x in (-1.25,.66):
        box(x,2.79,3.18,.14,.15,1.09,gun)
    for x in (-.68,-.1):
        box(x,3.43,3.19,.54,.56,.58,bronze)
        for u in (-.2,.2):
            box(x+u,3.43,3.19,.045,.58,.59,gun)
    box(-2.36,3.85,4.62,.21,.17,.42,gun)
    pipe((-2.36,3.72,4.72),(-2.36,3.72,4.96),.066,red)["powered_lamp"]=True
    for z in (.19,.24,.31):
        cable((-2.64,z+2,4.25),(-2.64,z+3.36,4.25),z*1.14,.012)
    for x in (-2.87,-1.69):
        box(x,3.92,1.82,.18,.2,2.42,wall)
    for h in (1.84,2.98,4.24):
        box(-2.36,3.82,h,2.12,.2,.1,gun)
    # Torn rod ends hooked over the edge of the collapse.
    for i in range(6):
        a=-1.74+i*.052
        pipe((a,1.77,1.36),(a-.15,1.43,1.04+.09*sin(i)),.012,rust)
        pipe((a-.15,1.43,1.04+.09*sin(i)),(a-.26,1.38,.66+.16*sin(i)),.012,rust)
    for x in (2.67,3.15):
        for i in range(3):
            u=x+.073*i
            pipe((u,3.8,.15),(u,3.8,5.6),.024,gun)
    for h in (.24,.4):
        pipe((2.61,3.79,h),(3.92,3.79,h),.059,gun)

    # Cracked deck plates thrown out towards the bottom of the run.
    for i in range(28):
        x,z=rng.uniform(-1.97,-.67),rng.uniform(-.27,1.35)
        r=rng.uniform(.09,.25)
        pts=[(-r,-.15*r),(-.49*r,-r),(.58*r,-.76*r),(.77*r,.28*r),(.18*r,.52*r)]
        panel=slab("Deck skin",pts,0,.026,concrete if i%4 else steel,b=.003)
        panel.location=loc(x,z,.015+.2*max(0,-x-1.08))
        panel.rotation_euler=(rng.uniform(-.3,.3),rng.uniform(-.45,0),rng.uniform(0,pi))
    for i in range(3):
        cable((.51,2.61,4.24),(-1.15,2.59,4.24),.21+i*.09,.016)
    for x,z in ((3.66,3.55),(-1.27,2.48)):
        for i in range(35):
            r=rng.uniform(.018,.091)
            dx,dz=rng.uniform(-.3,.23),rng.uniform(-.46,.33)
            slab("Chips",[(x+dx+r*cos(t*1.257),z+dz+r*sin(t*1.257)) for t in range(5)],0,r*.58,concrete,b=.003)
