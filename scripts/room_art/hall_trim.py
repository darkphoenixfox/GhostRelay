"""B4 corner service runs, in metres relative to the inside bend."""
from math import pi
from geometry import pipe, mat


def install(sc, props, part, group, steel, gun, black, white, bronze):
    yellow = mat("Insulation warning", (.83,.45,.045), .53)
    for angle, spans in [(0, [-3.44,-2.62,-1.7,-.91,-.17]),
                         (pi/2, [.165,.78,1.55,2.45,3.35])]:
        start = len(sc.objects)
        for u in spans:
            part(u,.096,2.395,.034,.066,.119,gun)
            for h in (2.412,2.515):
                pipe((u,.129,h),(u,.137,h),.011,steel)
        for j,(a,b) in enumerate(zip(spans,spans[1:])):
            for k in range(4):
                last = None
                for i in range(17):
                    t=i/16
                    sag=(.052+.022*k+.044*(j%2))*4*t*(1-t)
                    pt=(a+(b-a)*t,.101+.004*k+.029*t*(1-t),2.484-.012*k-sag)
                    if last:
                        pipe(last,pt,.008 if k!=1 else .011,black)
                    last=pt
        if angle:
            for u,h in ((.42,1.34),(.57,.84),(2.09,.86)):
                part(u,.094,h,.213,.008,.103,white)
                part(u,.1,h+.069,.213,.006,.034,bronze)
                part(u-.072,.104,h+.014,.049,.004,.046,yellow)
                for k in range(3):
                    part(u+.024,.106,h+.014+.016*k,.1,.004,.007,gun)
        group(start,3,-1.5,angle,"Hall cable harness")

    # Conduit skirts the column face, leaving its west side free for the body.
    if "pillar" in props:
        x,h,z=props["pillar"]["pos"]
        for u in (-.11,-.166):
            pipe((x+.261,z+u,h+1.55),(x+.261,z+u,h+3.16),.017,black)
            for y in (1.7,2.21,2.74):
                pipe((x+.261,z+u,h+y),(x+.261,z+u,h+y+.033),.025,steel)
        part(x+.267,z-.131,h+1.43,.054,.123,.175,gun,.012)
        for y in (.49,2.353):
            for u in (-.165,.165):
                pipe((x+.25,z+u,h+y),(x+.274,z+u,h+y),.014,black)
    if "terminal" in props:
        p=props["terminal"]
        x,h,z=p["pos"]
        h+=p["size"][1]
        for j in range(2):
            u=x+.181
            v=z-.27+j*.375
            part(u,v,h,.27,.325,.174,gun,.018)
            for k in (-1,1):
                part(u+k*.083,v,h+.006,.021,.34,.182,steel)
                part(u-.141,v+k*.091,h+.058,.023,.04,.064,bronze)
            part(u,v,h+.177,.136,.045,.02,black)

def crawl(path):
    """Lay broken parallel transfers along an XZ centreline, in order of travel."""
    from math import sin, cos
    from mathutils import Vector
    from random import Random
    from geometry import loc, make

    rng = Random(737)
    ink = [mat("Transfer %d" % i, (v,.003+.002*i,.002+.001*i),.31+.054*i)
           for i,v in enumerate((.041,.067,.095,.135))]
    verts, faces, palette = [], [], []

    def patch(points, tone):
        faces.append(tuple(range(len(verts),len(verts)+len(points))))
        y = rng.uniform(.00025,.00072)
        verts.extend(loc(v.x,v.y,y) for v in reversed(points))
        palette.append(tone)

    def daub(center, axis, w, d, tone):
        side = Vector((-axis.y,axis.x))
        patch([center+(side*(w*cos(i*.392699))+axis*(d*sin(i*.392699)))*rng.uniform(.72,1.18)
               for i in range(16)],tone)

    pts = [Vector(v) for v in path]
    curve = []
    for i,(b,c) in enumerate(zip(pts,pts[1:])):
        a,d = pts[max(0,i-1)],pts[min(len(pts)-1,i+2)]
        count = round((c-b).length*65)
        for k in range(count):
            t = k/count
            curve.append((2*b+(c-a)*t+(2*a-5*b+4*c-d)*t*t+(3*b-a-3*c+d)*t**3)*.5)
    curve.append(pts[-1])
    axes = [(b-a).normalized() for a,b in zip(curve,curve[1:])]
    # Cloth bunches and slips as weight transfers onto each palm.
    for j in range(40):
        offset = rng.uniform(-.135,.19)
        width = rng.uniform(.0015,.013)
        phase = rng.random()*6
        tone = rng.choice((0,1,1,2))
        edge = None
        for i,axis in enumerate(axes):
            q = i/len(axes)
            load = .55+.28*sin(i*.097)+.22*sin(i*.23+phase)+.105*q
            for gap in (.149,.355,.595,.816):
                load -= .49*max(0,1-abs(q-gap-.009*sin(phase))/.033)
            spread = offset*(.85+.22*sin(i*.048))+.024*sin(i*.079+phase)+.04*sin(i*.047)
            center = curve[i]+Vector((-axis.y,axis.x))*spread
            half = Vector((-axis.y,axis.x))*width*load*rng.uniform(.36,1.5)
            if load < .27+abs(offset)*1.13 or rng.random()>.95:
                edge = None
                continue
            if edge:
                patch([edge[0],center-half,center+half,edge[1]],tone)
            edge = (center-half,center+half)
    for i in range(149):
        k = rng.randrange(len(axes))
        u = rng.uniform(-.34,.32)
        v = curve[k]+Vector((-axes[k].y,axes[k].x))*u
        r = rng.uniform(.002,.016)
        daub(v,axes[k],r,r*rng.uniform(1,2.4),rng.randrange(3))
    for frac,side in ((.117,-1),(.296,1),(.473,-1),(.68,1),(.883,-1)):
        k = int(len(axes)*frac)
        axis = axes[k]
        cross = Vector((-axis.y,axis.x))*side
        palm = curve[k]+cross*rng.uniform(.275,.382)
        daub(palm,axis,.052,.075,1)
        daub(palm-cross*.054+axis*.026,axis,.014,.042,2)
        for j in range(4):
            finger = palm+cross*((j-1.5)*.026)+axis*(.098-.016*abs(j-1))
            daub(finger,axis,.009,rng.uniform(.031,.076),rng.randrange(1,3))
    ob=make("Evacuee transfer",verts,faces,ink[0],0)
    for m in ink[1:]:
        ob.data.materials.append(m)
    ob.data.polygons.foreach_set("material_index",palette)
