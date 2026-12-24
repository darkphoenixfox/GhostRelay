"""Crew quarters. Local +z faces the aisle. Dimensions in metres."""
import bpy
from math import sin, cos, pi, radians
from geometry import box, pipe, loc, make, mat


def dress(s, props, library, steel, gun, black, wall, white, label, inset, group, fascia):
    sc = bpy.context.scene
    first = len(sc.objects)
    bpy.ops.import_scene.gltf(filepath=library + "/berth.glb")
    trim = []
    for ob in list(sc.objects)[first:]:
        mesh = ob.data.copy()
        mesh.transform(ob.matrix_basis)
        mesh.materials.clear()
        mesh.materials.append(steel if ob.name.startswith("frame") else black)
        trim.append(mesh)
        bpy.data.objects.remove(ob, do_unlink=True)

    linen = mat("Cotton", (.45,.41,.337), .91, bump=.005)
    canvas = mat("Field pack", (.073,.084,.057), .88, bump=.008)
    wool = [mat("Blanket", c, .86, bump=.009) for c in
            [(.19,.178,.13),(.23,.245,.21),(.086,.112,.14),(.32,.276,.202)]]
    lamp = mat("Reading lamp", (1,.81,.56), .21, 0, 3.2)
    tube = mat("Work tube", (.85,.942,.92), .23, 0, 5)
    red = mat("Night beacon", (1,.055,.014), .24, 0, 6)


    # Modulate the wool with the folds of the reference's near blanket.
    source = bpy.data.images.load(library+"/inset_berths.png",check_existing=True)
    source.pack()
    for m in wool+[linen,canvas]:
        nt=m.node_tree
        base=next(q for q in nt.nodes if q.type=="BSDF_PRINCIPLED").inputs["Base Color"]
        tex=nt.nodes.new("ShaderNodeTexImage")
        tex.image=source
        mix=nt.nodes.new("ShaderNodeMixRGB")
        mix.blend_type="MULTIPLY"
        mix.inputs[0].default_value=.9
        mix.inputs[1].default_value=tuple(2.1*v for v in base.default_value[:3])+(1,)
        if m in (linen,canvas):
            coord=nt.nodes.new("ShaderNodeTexCoord")
            mapping=nt.nodes.new("ShaderNodeMapping")
            mapping.inputs["Location"].default_value=(.42,.29,0)
            mapping.inputs["Scale"].default_value=(.106,.033,1)
            nt.links.new(coord.outputs["Generated"],mapping.inputs[0])
            nt.links.new(mapping.outputs[0],tex.inputs[0])
        nt.links.new(tex.outputs[0],mix.inputs[2])
        nt.links.new(mix.outputs[0],base)

    def cloth(x,z,h,w,d,m,seed,drop=0):
        # Nonuniform folds across the top and a curved overhang at the aisle.
        verts, faces = [], []
        for j in range(25):
            v = j/24
            for i in range(41):
                u = i/40
                a = sin(17*u+v*6+seed)+.5*sin(29*v+u*12+seed)
                f = (.024 if drop else .008)*a+.009*sin(u*49+v*13+a)+.006*sin(v*61+seed+u*7)
                drape = max(0,(v-.84)/.16)
                verts.append(loc(x+w*(u-.5)+.013*sin(v*11+seed),
                                 z+d*(v-.5-.116*drape*drape)+.019*a,
                                 h+f+.026*bool(drop)*sin(v*23+u*5+seed)-drop*drape*drape*(.85+.28*sin(u*8+seed))))
                k = len(verts)-1
                if i*j:
                    faces.append((k-42,k-1,k,k-41))
        sheet = make("Folded linen",verts,faces,m,0)
        uv=sheet.data.uv_layers.new()
        for loop in sheet.data.loops:
            j,i=divmod(loop.vertex_index,41)
            u=i/40 if seed%2 else 1-i/40
            uv.data[loop.index].uv=((563+161*u)/1344,1-(514+28*j/24)/756)
        for f in sheet.data.polygons:
            f.use_smooth = True
        sheet.modifiers.new("Hem","SOLIDIFY").thickness=.016

    def bed(h,n,depth=.84):
        box(0,0,h-.19,1.98,depth,.054,gun)
        box(0,0,h-.143,1.94,depth,.145,linen,.059)
        cloth(0,0,h+.014,1.92,depth,linen,n)
        pillow=box(0,0,0,.456,.62,.139,linen,.068)
        pillow.location=loc(-.702,0,h+.013)
        pillow.rotation_euler.z=.12*sin(n*3.8)
        pillow.rotation_euler.y=.078*cos(n)

        cloth(.263,.074,h+.089,1.12+n%3*.084,depth+.364,wool[n%4],n,.20+.07*(n%3))

        # Rolled edge where a blanket has been turned back.
        if n%3:
            cloth(-.228,.06,h+.126,.159,depth+.274,wool[n%4],n,.186)
        if n in (4,9,13):
            cloth(.56,.223,h+.139,.32,.676,wool[(n+1)%4],n+1,.245)

    def arch(x,z,h,w,r):
        for side in (-1,1):
            u=x+side*w/2
            pipe((u,z,.025),(u,z,h-.11),r,gun)
            pipe((u,z,.023),(u,z,.077),r+.009,black)
            for i in range(6):
                def pt(j):
                    return (u-side*.11*(1-cos(j*pi/12)),z,h-.11+.11*sin(j*pi/12))
                pipe(pt(i),pt(i+1),r,gun)
        pipe((x-w/2+.11,z,h),(x+w/2-.11,z,h),r,gun)

    def pack(x,z,h):
        box(x,z,h,.528,.318,.261,canvas,.077)
        for side in (-1,1):
            box(x+.259*side,z,h+.056,.053,.224,.141,canvas,.025)
            box(x+.284*side,z,h+.154,.017,.19,.018,black)
            box(x+.154*side,z-.155,h+.033,.037,.021,.185,black)
        box(x,z+.136,h+.048,.386,.088,.137,canvas,.032)
        for sign in (-1,1):
            u=x+.154*sign
            box(u,z,h+.247,.037,.296,.018,black)
            box(u,z+.18,h+.034,.037,.012,.174,black)
            box(u,z+.19,h+.116,.048,.018,.039,steel)
            pipe((x,z,h+.316),(u,z,h+.248),.014,black)

    def pod(n):
        box(0,-.52,0,2.2,.106,2.42,gun)
        for sign in (-1,1):
            box(sign*1.059,0,0,.087,1.123,2.44,gun)
        box(0,0,2.407,2.22,1.14,.074,gun)
        box(0,0,.016,2.2,1.149,.148,black)
        for k in range(2):
            h=.147+k*1.144
            for mesh in trim:
                ob=bpy.data.objects.new("Bunk surround",mesh)
                sc.collection.objects.link(ob)
                ob.location=loc(0,.565,h+.572)
            bed(h+.304,n+k)
            fascia(-.52,-.458,h+.69,.807,.432,black,steel)
            box(-.52,-.408,h+.55,.633,.015,.236,gun)
            for i in range(5):
                box(-.81+i*.054,-.394,h+.595,.034,.012,.016,red if not i else steel)
            box(0,.054,h+1.018,2.08,1.036,.1,gun)
            box(-.52,.244,h+.981,.654,.133,.045,black)
            box(-.52,.244,h+.97,.59,.083,.012,lamp if (n+k)%3==1 else steel)
            label(-.74,.627,h+.059,"B3    /    %02d"%(n*2+k+1),.057,white)
            for u in (-1.064,1.064):
                for v in (.18,.55,.88):
                    pipe((u,.617,h+v),(u,.63,h+v),.014,black)
        arch(.574,.738,1.72,.38,.023)
        for i in range(6):
            pipe((.384,.738,.21+i*.25),(.764,.738,.21+i*.25),.018,steel)

    def locker(w,d,count,opened,clue=False):
        box(0,0,.018,w,d-.084,1.931,gun,.024)
        for side in (-1,1):
            for i in range(3):
                box(side*w*.498,0,.05+i*.88,.014,d-.03,.041,steel)
        for j in range(count):
            u=w*((j+.5)/count-.5)
            width=w/count-.012
            f=d/2-.03
            box(u,f,.09,width,.026,1.82,black)
            if opened and j==0:
                # The open compartment and hanging uniform, from the supplied reference.
                inset("berths",u,f+.015,1,width-.018,1.774,
                      [(x/4.2,y/4.2) for x,y in [(87,272),(135,273),(139,603),(85,620)]],.20)
                box(u+width*.52,f+.087,.087,.033,.174,1.799,steel)
                if clue:
                    box(u+width*.53,f+.18,1.27,.169,.015,.224,linen)
                    label(u+width*.53,f+.193,1.39,"PELL",.047,black)
                continue
            box(u,f+.025,.096,width-.015,.04,1.802,steel,.012)
            inset("berths",u,f+.046,1,width-.031,1.754,
                  [(x/4.2,y/4.2) for x,y in [(14,270),(76,267),(75,628),(13,652)]],.063)
            for i in range(4):
                box(u,f+.052,1.53+i*.046,width*.57,.031,.018,gun)
            box(u-.072,f+.057,.824,.054,.03,.146,black)
            pipe((u-.072,f+.079,.84),(u-.072,f+.079,.955),.012,steel)
        if opened or count>2:
            pack(0,.03,1.949)

    n=0
    for name,p in props.items():
        start=len(sc.objects)
        x,_,z=p["pos"]
        w,_,d=p["size"]
        angle=radians(p.get("rot",0))
        if "_pod_" in name:
            pod(n)
            n+=1
        elif "_kit_" in name:
            locker(w,d,round(w/.397),name in ("north_kit_1","south_kit_3"))
        elif name=="lockers":
            locker(d,w,5,True,True)
            angle=pi/2
        elif name.startswith("field_cot_") or name in ("bunk_e0","bunk_w2","photo_bunk"):
            middle=name.startswith("field_cot_")
            h=.51 if middle else .692
            bed(h,n,.84 if middle else .775)
            for sign in (-1,1):
                pipe((-.99,.407*sign,h-.16),(.99,.407*sign,h-.16),.026,gun)
                rail=len(sc.objects)
                arch(0,0,h+.232,.837,.024)
                pipe((-.418,0,h-.021),(.418,0,h-.021),.016,steel)
                group(rail,sign*.984,0,pi/2,"Cot ends")
            if not middle:
                angle=pi/2 if x<0 else -pi/2
            if name=="photo_bunk":
                box(-.754,.43,h-.18,.274,.007,.172,linen)
                inset("first_day",-.754,.435,h-.085,.252,.14,
                      [(0,0),(320,0),(320,180),(0,180)],.24)
                box(-.754,.437,h-.028,.089,.002,.033,white)
            n+=1
        else:
            continue
        group(start,x,z,angle,name)

    for name,p in props.items():
        if name.startswith("duffel_"):
            x,h,z=p["pos"]
            pack(x,z,h+.014)
    for sign in (-1,1):
        start=len(sc.objects)
        for i in range(2):
            u=(-.55 if i==0 else 1.64) if sign>0 else -1.25
            if sign<0 and i==1:
                continue
            fascia(u,.035,1.487,1.947,1.113,gun,steel)
            fascia(u-.42,.073,1.524,.86,.493,black,steel)
            for k in range(8):
                box(u-.415,.12,1.339+k*.051,.706,.031,.023,gun)
            box(u+.44,.126,1.426,.698,.182,.033,black)
            for j in range(4):
                x=u+.274+.089*j
                pipe((x,.157,1.46),(x,.157,1.59+.035*(j%3)),.038,wool[j])
                pipe((x,.157,1.59+.035*(j%3)),(x,.157,1.624+.035*(j%3)),.021,steel)
            label(u+.431,.099,1.821,"CREW    /    B3    -    0"+str(i+1),.084,linen)
            box(u,.146,2.033,1.32,.204,.077,black)
            box(u,.2,2.01,1.17,.094,.035,lamp if i==1 or sign<0 else steel)
            for k in range(3):
                pipe((u-.92,.072,2.483+.087*k),(u+.92,.072,2.483+.087*k),.034,gun)
        group(start,sign*7.45,0,-sign*pi/2,"Crew services")
    # Discarded uniform and a pair of field boots at the open locker.
    for i,(x,z) in enumerate([(-3.36,-2.974),(6.03,3.012),(-6.19,-1.92),(4.72,-2.945)]):
        cloth(x,z,.063,.583,.417,wool[(i+2)%4],i)
        cloth(x-.06,z,.091,.491,.435,wool[(i+2)%4],i+4)
        for k in range(2):
            u=x+.474+k*.153
            box(u,z,.01,.126,.284,.094,black,.038)
            box(u,z-.069,.043,.125,.129,.19,gun,.024)
            box(u,z-.069,.225,.094,.099,.009,black)
    for name,p in props.items():
        if not name.startswith("footlocker_"):
            continue
        x,_,z=p["pos"]
        box(x,z,.023,.638,.397,.291,canvas,.026)
        box(x,z,.314,.655,.414,.061,gun,.014)
        for side in (-1,1):
            box(x+.206*side,z,.038,.03,.419,.34,black)
            for face in (-1,1):
                box(x+.206*side,z+.219*face,.244,.057,.024,.082,steel)
                box(x,z+.202*face,.161,.192,.021,.057,black)
    for side in (-1,1):
        z=side*1.72
        box(0,z,.001,14.45,.406,.008,steel)
        box(0,z,.009,14.4,.36,.004,black)
        for j in range(7):
            box(0,z+.049*(j-3),.013,14.4,.014,.006,gun)
        for j in range(201):
            box(-7.19+.0719*j,z,.013,.012,.357,.008,steel)
        for j in range(4):
            u=side*(2.62+.184*j)
            pipe((-7.48,u,2.706),(7.48,u,2.706),.123 if j==0 else .058,gun if j%2 else steel)
            for x in range(-7,8,2):
                pipe((x,u,2.706),(x+.063,u,2.706),.138 if not j else .069,black)
        for i in range(4):
            z=side*(.42+.103*i)
            pipe((-7.49,z,2.823),(7.49,z,2.823),.046,gun)
        for j in range(5):
            for i in range(3):
                def point(k):
                    return (-7.35+2.94*(j+k/12),side*(2.262+i*.069),2.886-(.22+i*.087)*sin(k*pi/12))
                for k in range(12):
                    pipe(point(k),point(k+1),.012,black)
    for x in range(-7,8,2):
        box(x,0,2.89,.155,9.82,.11,gun)
    for x in (-5.82,-2.48,1.37,4.84):
        for side in (-1,1):
            box(x,side*.978,2.92,1.31,.501,.068,black)
            for i in range(16):
                box(x-.587+i*.078,side*.978,2.91,.042,.46,.017,gun)
    box(0,4.76,2.291,1.29,.109,.203,gun)
    label(0,4.69,2.39,"SHOWERS    /    SEALED",.092,white).rotation_euler.z=pi
    for light in s["lights"]:
        x,h,z=light["pos"]
        if light["name"].startswith("cage"):
            box(x,z,2.82,1.48,.346,.17,black,.023)
            for sign in (-1,1):
                pipe((x-.608,z+.064*sign,2.774),(x+.608,z+.064*sign,2.774),.046,tube)
            for j in range(15):
                box(x-.615+j*.088,z,2.715,.014,.304,.019,gun)
        else:
            z=0 if not z else (3.306 if z>0 else -3.306)
            y=2.57 if not z else 2.118
            pipe((x,z,y+.174),(x,z,2.988 if not z else y+.293),.098,gun)
            pipe((x,z,y),(x,z,y+.177),.071,red)
            for i in range(6):
                u,v=x+.08*sin(i*pi/3),z+.08*cos(i*pi/3)
                pipe((u,v,y),(u,v,y+.177),.006,black)
            pipe((x,z,y-.01),(x,z,y),.082,gun)
