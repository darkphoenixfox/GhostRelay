"""Local +Z faces the room. Tailored, empty laminated suits and rinse equipment."""
from math import sin, cos, pi, tau
import bpy
from geometry import loc, make, box, pipe, mat


def garments(count, label, steel, gun, black, white, seed, atlas):
    amber = mat("Vulcanised saffron", (0.85, 0.46, 0.032), 0.45, 0, 0, 0.0007)
    orange = mat("Rescue orange", (0.85, 0.138, 0.012), 0.39, 0, 0, 0.0008)
    from materials import finish_surface
    finish_surface(amber,atlas,(0,1),1.2,(1.04,.61,.09),(.31,.52),.0025)
    finish_surface(orange,atlas,(0,1),1.1,(1.3,.28,.044),(.29,.51),.0024)
    lens = mat("Smoked shield", (0.016, 0.046, 0.052), 0.16, 0.49)
    tape = mat("Retroreflective tape", (0.56, 0.62, 0.63), 0.32, 0.35)
    span = 0.76 * count
    box(0, -0.132, 2.075, span, 0.046, 0.155, gun)
    pipe((-span/2, -0.045, 2.17), (span/2, -0.045, 2.17), 0.023, steel)
    for side in (-1, 1):
        u = side * (span/2 - 0.048)
        pipe((u,-0.146,2.17),(u,-0.018,2.17),0.032,steel)
    for index in range(count):
        x = (index - (count-1)/2) * 0.76
        n = seed + index
        suit = amber if n % 2 else orange
        lean = 0.022 * cos(n*3)
        def cloth(name, rings, material, folds=1, phase=0):
            # Each section is height, width radius, depth radius, offsets.
            verts, faces = [], []
            steps = 40
            for j, (h, w, d, a, b) in enumerate(rings):
                for i in range(steps):
                    v = tau*i/steps
                    ripple = folds * (0.057*sin(9*v+2*h+n) + 0.048*sin(5*v-3*h)
                                + 0.068*sin(22*h+phase+2*sin(3*v+h)) + 0.036*cos(43*h+v*3))
                    verts.append(loc(x+a+w*cos(v)*(1+ripple), b+d*sin(v)*(1+1.6*ripple),
                                     h+folds*0.008*sin(v*4+phase+10*h)))
                    if j:
                        k = j*steps+i
                        l = j*steps+(i+1)%steps
                        faces.append((k-steps,k,l,l-steps))
            ob = make(name, verts, faces, material, 0)
            for p in ob.data.polygons:
                p.use_smooth = True
            return ob
        def drape(name, rows, material, phase):
            sections = []
            for a,b in zip(rows, rows[1:]):
                steps = max(1, round((b[0]-a[0])*58))
                for j in range(steps):
                    sections.append(tuple(u+(v-u)*j/steps for u,v in zip(a,b)))
            cloth(name, sections+[rows[-1]], material, 1, phase)
        pipe((x,-0.046,2.17),(x,0,1.93),0.013,steel)
        drape("Sealed coverall", [(0.92,.17,.052,lean,0),(1.04,.205,.083,lean,0),
            (1.26,.175,.064,0,0),(1.46,.214,.087,0,0),(1.61,.251,.078,0,0),
            (1.68,.189,.064,0,0),(1.73,.102,.049,0,0)],suit,n)
        for side in (-1,1):
            u = side*.103
            dy = 0.048*sin(n+side)
            drape("Slack leg",[(.205+dy,.079,.053,u+lean,.004),(.32,.092,.06,u+lean,0),
                 (.54,.081,.05,u*1.14,.005),(.72,.106,.067,u,.01),
                 (.93,.109,.072,u*.91,0),(1.038,.095,.07,u*.94,0)],suit,n+side)
            cloth("Ankle seal",[(.158+dy,.067,.042,u+lean,0),(.214+dy,.076,.05,u+lean,0)],black,.55)
            cloth("Ankle tape",[(.26+dy,.088,.062,u+lean,0),(.292+dy,.09,.066,u+lean,0)],tape,.4)
            end = .92+dy*1.5
            v = side*(.224+lean)
            drape("Hanging sleeve",[(end,.056,.044,v,.054),(1.12,.071,.061,side*.26,.04),
                  (1.34,.081,.059,side*.285,.01),(1.53,.086,.061,side*.252,0),
                  (1.62,.057,.05,side*.215,0),(1.66,.018,.02,side*.194,0)],suit,n-side)
            cloth("Overglove",[(end-.13,.041,.018,v,.06),(end-.068,.051,.035,v,.054),
                   (end,.059,.046,v,.055),(end+.04,.063,.052,v,.055)],black,.45)
            for j in range(4):
                t = v + (j-1.5)*.021
                pipe((x+t,.06,end-.098),(x+t-side*.014,.041,end-.17-.016*sin(j)),.011,black)
            pipe((x+v,.06,end-.055),(x+v-side*.063,.081,end-.127),.016,black)
        # Partially collapsed hood and convex shield with a welded rubber edge.
        drape("Hood",[(1.64,.126,.085,0,0),(1.74,.146,.11,0,0),(1.91,.132,.107,lean,0),
                      (2.008,.109,.075,lean,-.013),(2.046,.01,.012,0,-.018)],suit,n)
        for r, depth, material in [(1.0,.102,black),(.91,.109,tape),(.87,.114,lens)]:
            vs = [loc(x+lean, depth+.033,1.848)]
            for k in range(1,7):
                for j in range(40):
                    a = tau*j/40
                    t = k/6
                    vs.append(loc(x+lean+.126*r*t*cos(a), depth+.033*(1-t*t),1.848+.113*r*t*sin(a)+lean*cos(a)*t))
            faces = [(0,j+1,(j+1)%40+1) for j in range(40)]
            for k in range(5):
                for j in range(40):
                    i = 1+k*40+j
                    l = 1+k*40+(j+1)%40
                    faces.append((i,i+40,l+40,l))
            ob = make("Shield",vs,faces,material,0)
            for p in ob.data.polygons:
                p.use_smooth=True
        for radius, z, m in [(.053,.102,black),(.041,.135,gun),(.032,.15,black)]:
            pipe((x,z,1.736),(x,z+.036,1.736),radius,m)
        for j in range(6):
            box(x,.188,1.716+.008*j,.042,.005,.003,steel,0)
        box(x+.086,.094,1.46,.111,.008,.072,black,.003)
        label(x+.086,.101,1.498,"B4 / 0"+str(n),.026,white)
        for side in (-1,1):
            for h in (.48, .53):
                cloth("Welded seam",[(h,.093,.062,side*.116,0),(h+.014,.093,.062,side*.116,0)],gun,.38)
            cloth("Cuff",[(1.104,.083,.073,side*.26,.04),(1.142,.083,.072,side*.26,.04)],tape,.38)
        for j in range(15):
            h = 1.04+.04*j
            pipe((x-.04,.087+.008*sin(j),h),(x-.04,.087+.008*sin(j+1),h+.04),.009,gun)


def washbay(folder, label, steel, gun, dark, black, white, yellow):
    sc = bpy.context.scene
    box(0,-.216,.91,1.64,.028,1.02,gun)
    box(0,-.193,1.74,1.59,.025,.165,dark)
    label(0,-.175,1.824,"W A S H B A Y    /    0 4",.102,white)
    box(0,-.157,1.691,1.541,.126,.05,steel)
    box(0,-.135,1.677,1.451,.071,.016,mat("Inspection tube",(.51,.81,1),.33,0,2.4))
    for u in (-.39,.39):
        before = len(sc.objects)
        bpy.ops.import_scene.gltf(filepath=folder+"/wash.glb")
        for ob in list(sc.objects)[before:]:
            if ob.type == "MESH":
                ob.location.x += u
                ob.location.y -= .044
                ob.data.materials.clear()
                ob.data.materials.append(gun if ob.name.startswith(("trap","grate")) else steel)
        pipe((u,.044,.46),(u,-.238,.46),.036,gun)
        pipe((u,-.135,.91),(u,-.135,1.343),.019,steel)
        prev = (u,-.135,1.343)
        for j in range(1,25):
            a = pi*j/24
            p = (u,-.005-.13*cos(a),1.343+.257*sin(a))
            pipe(prev,p,.017,gun if j%2 else steel)
            prev=p
        pipe(prev,(u,.125,1.19),.023,black)
        pipe((u,.125,1.19),(u,.125,1.142),.038,steel)
        for sign in (-1,1):
            x = u+sign*.118
            pipe((x,-.15,.921),(x,-.15,.995),.026,steel)
            box(x,-.15,.991,.094,.035,.021,gun)
        box(u+.24,-.15,1.203,.132,.111,.26,steel)
        box(u+.24,-.088,1.27,.09,.02,.128,black)
        box(u+.24,-.083,1.2,.1,.036,.027,white)
    box(0,0,.196,1.57,.418,.034,steel)
    for x in (-.751,.751):
        for z in (-.16,.192):
            pipe((x,z,.02),(x,z,.91),.023,steel)
            pipe((x,z,0),(x,z,.047),.03,black)
    for x in (-.57,.56):
        box(x,0,.23,.269,.25,.256,yellow,.018)
        box(x,0,.486,.282,.263,.034,gun)
        box(x,.126,.292,.205,.008,.108,black)
        label(x,.134,.346,"WASTE",.042,white)


def plumbing(cx, cz, height, steel, gun, black, yellow, label, group):
    # Twin lines terminate in spray roses above each drain.
    for sign in (-1, 1):
        x = cx + sign*.71
        pipe((x,cz-4.81,height-.154),(x,cz+4.81,height-.154),.055,gun)
        for z in (-6.85,-4.28,-2.02,.52,1.55):
            pipe((x,z-.042,height-.154),(x,z+.042,height-.154),.068,steel)
            pipe((x,z,height-.1),(x,z,height),.019,gun)
        for z in (-6.105,-2.875,.355):
            a = x-sign*.24
            pipe((x,z,height-.154),(a,z,height-.154),.032,steel)
            pipe((a,z,height-.154),(a,z,height-.327),.031,steel)
            for k,r in enumerate((.047,.062,.083)):
                pipe((a,z,height-.316-k*.023),(a,z,height-.34-k*.023),r,gun if k==1 else steel)
            pipe((a,z,height-.39),(a,z,height-.385),.072,black)
    for z in (-6.105,-2.875,.355):
        for r,y,m in ((.194,.004,steel),(.164,.006,black)):
            pipe((cx,z,0),(cx,z,y),r,m)
        for i in range(-5,6):
            a=i*.029
            length=2*(.163**2-a*a)**.5
            box(cx+a,z,.006,.014,length,.005,gun,.001)
    for x,z,angle in ((-1.23,-4.44,pi/2),(1.38,-5.58,-pi/2),(-1.23,.99,pi/2)):
        start=len(bpy.context.scene.objects)
        box(0,0,1.39,.53,.03,.334,gun)
        box(0,.019,1.408,.5,.014,.298,yellow)
        label(0,.031,1.624,"CAUTION",.076,black)
        box(0,.03,1.565,.46,.008,.012,black)
        label(0,.031,1.501,"DECONTAMINATION",.04,black)
        label(0,.031,1.452,"ZONE   /   04",.032,black)
        group(start,x,z,angle,"Washbay signage")
