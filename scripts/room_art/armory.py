"""SEC-04. Local +z faces the aisle, heights measured from floor."""
import bpy
from math import pi, sin, cos
from geometry import box, make, pipe, loc, mat, lamp


def battered_coat(library, name, tint):
    """Chip exposed edges, with long drag scratches on the broad panels."""
    m = mat(name, tint, .66, .32)
    tree = m.node_tree
    node, link = tree.nodes.new, tree.links.new
    shader = next(n for n in tree.nodes if n.type == "BSDF_PRINCIPLED").inputs

    def feed(socket, value):
        if isinstance(value, (tuple, float, int)):
            socket.default_value = value
        else:
            link(value, socket)

    def op(mode, x, y):
        n = node("ShaderNodeMath")
        n.operation = mode
        feed(n.inputs[0], x)
        feed(n.inputs[1], y)
        return n.outputs[0]

    def ramp(x, low, high):
        n = node("ShaderNodeMapRange")
        link(x, n.inputs[0])
        n.inputs[1].default_value = low
        n.inputs[2].default_value = high
        return n.outputs[0]

    def mix(mask, a, b):
        n = node("ShaderNodeMixRGB")
        for socket, val in zip(n.inputs, (mask, a, b)):
            feed(socket, val)
        return n.outputs[0]

    def noise(coords, scale):
        n = node("ShaderNodeTexNoise")
        link(coords, n.inputs[0])
        n.inputs["Scale"].default_value = scale
        n.inputs["Detail"].default_value = 5
        return n.outputs[0]

    coords = node("ShaderNodeTexCoord")
    pos = node("ShaderNodeNewGeometry").outputs["Position"]
    axes = node("ShaderNodeSeparateXYZ")
    link(coords.outputs["Generated"], axes.inputs[0])
    # On a box one coordinate is already at a boundary. The second nearest
    # boundary measures distance to a rim, including around the corner caps.
    a,b,c = [op("MINIMUM", v, op("SUBTRACT", 1, v)) for v in axes.outputs]
    edge = op("MAXIMUM", op("MINIMUM", a, b), op("MINIMUM", c, op("MAXIMUM", a,b)))
    grain = noise(pos, 53)
    patch = noise(pos, 4.2)
    wear = node("ShaderNodeTexImage")
    wear.image = bpy.data.images.load(library + "/wear.png", check_existing=True)
    wear.image.pack()
    wear.projection = "BOX"
    wear.projection_blend = .22
    link(pos, wear.inputs[0])
    base = mix(ramp(patch, .26, .72), tuple(v*.51 for v in tint)+(1,), tuple(v*1.27 for v in tint)+(1,))
    base = mix(.21, base, wear.outputs[0])
    stress = op("ADD", grain, op("MULTIPLY", .38, ramp(edge, .068, .002)))
    stress = op("ADD", stress, op("MULTIPLY", .24, patch))
    drag = node("ShaderNodeMapping")
    link(pos, drag.inputs[0])
    drag.inputs["Rotation"].default_value = (.17,.23,.27)
    drag.inputs["Scale"].default_value = (1,19,24)
    scratches = op("MULTIPLY", ramp(noise(drag.outputs[0], 5), .64,.72), ramp(patch,.45,.61))
    chips = op("MAXIMUM", scratches, ramp(stress, .974, 1.03))
    paint = mix(ramp(stress, .88, .97), base, (.044,.031,.019,1))
    metal = mix(ramp(grain,.39,.69), (.18,.14,.1,1), (.59,.54,.43,1))
    link(mix(chips, paint, metal), shader["Base Color"])
    link(mix(chips, (.69,.69,.69,1), (.38,.38,.38,1)), shader["Roughness"])
    link(op("ADD", .28, op("MULTIPLY", .49, chips)), shader["Metallic"])
    bump = node("ShaderNodeBump")
    bump.inputs["Distance"].default_value = .002
    bump.inputs["Strength"].default_value = .45
    link(op("SUBTRACT", grain, chips), bump.inputs["Height"])
    link(bump.outputs[0], shader["Normal"])
    return m


def dress(s, props, library, steel, gun, black, wall, white, label, inset, group, fascia):
    sc = bpy.context.scene
    olive = mat("Enamel", (.14,.155,.095), .58, .38, bump=.006)
    shell = battered_coat(library, "Worn field enamel", (.134,.139,.092))
    band = battered_coat(library, "Blackened case hardware", (.046,.042,.034))
    rubber = mat("Grip", (.024,.022,.019), .78)
    amber = battered_coat(library, "Worn hazard paint", (.59,.30,.043))
    ink = battered_coat(library, "Faded stencil", (.56,.52,.39))
    strip = mat("Inspection", (.86,.96,.93), .26, 0, 4)
    led = mat("Interlock", (.06,.98,.59), .19, 0, 2)
    red = mat("Alarm", (1,.042,.012), .23, 0, 6)
    first = len(sc.objects)
    bpy.ops.import_scene.gltf(filepath=library + "/cage.glb")
    ob = list(sc.objects)[first]
    rim = ob.data.copy()
    rim.transform(ob.matrix_basis)
    rim.materials.clear()
    rim.materials.append(steel)
    bpy.data.objects.remove(ob, do_unlink=True)

    def decal(x,z,h,w,t,points,lit=.45):
        inset("ordnance",x,z,h,w,t,[(u/4.2,v/4.2) for u,v in points],lit=lit)

    def case(x,z,h,w,d,t):
        box(x,z,h,w,d,t*.78,shell,.034)
        box(x,z,h+t*.78,w,d,.016,black)
        box(x,z,h+t*.78+.016,w,d,t*.22-.016,shell,.026)
        # Raised lid and edge reinforcement around the recessed data plate.
        box(x,z,h+t-.027,w*.56,d*.77,.027,band)
        box(x,z,h+t-.019,w*.54,d*.74,.019,shell)
        # Stack runners protect the lid. Keep the centre clear for magazines.
        for edge in (-1,1):
            box(x,z+edge*d*.323,h+t-.007,w*.485,.054,.018,band)
            box(x,z+edge*d*.323,h+t+.009,w*.415,.033,.004,steel)
            box(x,z+edge*d*.5,h+.015,w*.96,.029,.056,band)
            for sign in (-1,1):
                u=x+sign*(w/2-.048)
                v=z+edge*(d/2-.048)
                box(u,v,h+.004,.109,.11,.142,band,.016)
                box(u,v,h+.13,.088,.104,t*.72-.13,shell,.012)
                for level in (.076,t-.044):
                    pipe((u,v+edge*.047,h+level),(u,v+edge*.061,h+level),.012,steel)
        for side in (-1,1):
            box(x,z+d*.412*side,h+t-.006,w*.5,.035,.01,steel)
            for sign in (-1,1):
                u=x+side*(w*.5-.044)
                v=z+sign*(d*.5-.046)
                box(u,v,h+t-.068,.09,.093,.069,band,.012)
                pipe((u,v,h+t),(u,v,h+t+.004),.015,steel)
            u=x+side*w*.345
            box(u,z,h+t-.016,.087,d,.029,band)
            for k in (-1,1):
                box(u,z+k*d*.403,h+t+.012,.066,.094,.009,steel)
                pipe((u,z+k*d*.403,h+t+.02),(u,z+k*d*.403,h+t+.026),.012,black)
            for direction in (-1,1):
                f=z+direction*d/2
                box(u,f,h+.06,.09,.028,t-.077,band)
                for y in (.092,t*.58,t*.941):
                    pipe((u,f,h+y),(u,f+direction*.019,h+y),.012,steel)
                pipe((u-.053,f+direction*.046,h+t*.87),(u+.053,f+direction*.046,h+t*.87),.012,steel)
                box(u,f+direction*.019,h+t*.65,.084,.027,t*.25,steel)
                box(u,f+direction*.035,h+t*.72,.049,.022,t*.133,black)
                box(u,f+direction*.046,h+t*.77,.037,.019,.018,steel)
            for k in (-1,1):
                box(x+side*w/2,z+k*d*.338,h+.028,.03,.066,t-.057,band)
                for i in range(3):
                    box(x+side*(w/2+.018),z+k*d*.338,h+t*.49+i*.043,.008,.057,.024,amber)
            box(x+side*w/2,z,h+t*.37,.024,d*.48,.142,black)
            pipe((x+side*(w/2+.019),z-d*.19,h+t*.54),(x+side*(w/2+.019),z+d*.19,h+t*.54),.019,steel)
        for angle in (0,pi):
            start=len(sc.objects)
            box(0,d/2,h+t*.245,w*.49,.02,t*.37,band)
            label(0,d/2+.012,h+t*.471,"SEC-04  //  ARMORY",min(.049,w*.048),ink)
            label(0,d/2+.012,h+t*.364,"TRANSIT   /   %04d" % int(abs(314*x+157*z+81*h)),min(.032,w*.031),ink)
            for q in (-1,1):
                for y in (.303,.558):
                    pipe((q*w*.212,d/2,h+t*y),(q*w*.212,d/2+.016,h+t*y),.008,steel)
            for side in (-1,1):
                for i in range(4):
                    box(w*side*.264,d/2+.007,h+t*.3+i*.039,.028,.012,.018,amber)
            group(start,x,z,angle,"Case marking")

    for key,p in props.items():
        x,h,z=p["pos"]
        w,t,d=p["size"]
        if key.startswith("case_") or key=="crates":
            count=2 if key=="case_supply" else 1
            for j in range(count):
                case(x,z,j*t/count,w,d,t/count)
    # Share a single welded wire mesh between all sixteen apertures.
    first=len(sc.objects)
    for slope in (-1,1):
        for i in range(-13,14):
            b=i*.058
            lo,hi=max(-.326,-.441-b),min(.326,.441-b)
            if hi>lo:
                pipe((lo,0,slope*(lo+b)),(hi,0,slope*(hi+b)),.0048,gun)
    vertices,faces=[],[]
    for ob in list(sc.objects)[first:]:
        offset=len(vertices)
        vertices.extend(v.co.copy() for v in ob.data.vertices)
        faces.extend([i+offset for i in p.vertices] for p in ob.data.polygons)
        bpy.data.objects.remove(ob,do_unlink=True)
    grille=make("Diamond mesh",vertices,faces,steel,0)
    mesh=grille.data
    bpy.data.objects.remove(grille,do_unlink=True)
    for j,key in enumerate(("racks","cage_2","cage_3","cage_4")):
        x,h,z=props[key]["pos"]
        f=z+.36
        box(x,z-.36,.09,1.55,.06,2.13,gun)
        for y in (.075,1.118,2.15):
            box(x,z,y,1.55,.8,.07,steel)
        for side in (-1,1):
            u=x+side*.38
            box(x+side*.754,z,.05,.045,.78,2.16,steel)
            box(u,z,.005,.54,.63,.089,black)
            box(u,z+.16,2.044,.62,.06,.038,strip)
            lamp(u,z+.018,1.99,(.82,.94,.91),4.8,.22,(u,z-.34,1.49))
            box(u,z-.32,1.18,.72,.025,.902,steel)
            for y in (.644,1.645):
                for data in (rim,mesh):
                    obj=bpy.data.objects.new("Locked panel",data)
                    sc.collection.objects.link(obj)
                    obj.location=loc(u,f,y)
                box(x+side*.723,f+.041,y,.048,.039,.159,gun)
                for k in (-1,1):
                    box(x+side*.723,f+.064,y+.05*k,.04,.019,.019,steel)
            # Stored upright in individual barrel clips, entirely behind the screen.
            box(u,z+.058,1.74,.705,.064,.05,black)
            for k in range(3 if j!=2 else 2):
                v=u-.232+k*.222
                box(v,z+.12,1.19,.079,.185,.217,rubber)
                box(v,z+.12,1.39,.068,.094,.327,black)
                box(v,z+.12,1.685,.065,.114,.21,gun)
                pipe((v,z+.12,1.88),(v,z+.12,2.072),.015,steel)
                box(v,z+.12,2.024,.048,.071,.029,black)
                box(v,z+.206,1.52,.052,.1,.151,black)
            case(u,z,.15,.57,.48,.355)
        box(x,f+.045,1.014,.266,.072,.272,gun,.024)
        box(x,f+.084,1.042,.206,.041,.217,steel,.016)
        box(x+.047,f+.109,1.074,.082,.021,.143,black)
        box(x+.047,f+.123,1.116,.038,.009,.052,led)
        label(x-.05,f+.107,1.15,"0"+str(j+1),.063,black)
        if j!=2:
            case(x+(.32 if j==1 else -.25),z,2.22,.84,.52,.314)


    # Bench, with the front half reserved for live items.
    x,h,z=props["bench"]["pos"]
    start=len(sc.objects)
    box(0,0,.842,2.38,1.09,.058,steel)
    for side in (-1,1):
        for v in (-.44,.44):
            box(side*1.1,v,0,.076,.076,.85,gun)
        box(side*.845,0,.084,.443,.925,.749,gun)
        for i in range(4):
            box(side*.845,.468,.096+i*.18,.41,.035,.167,steel)
            box(side*.845,.493,.19+i*.18,.25,.034,.028,black)
    box(0,-.394,.90,.117,.091,.37,black)
    box(0,-.36,1.067,.65,.088,.427,gun,.024)
    decal(0,-.314,1.28,.594,.36,[(216,379),(295,383),(296,434),(216,431)],2.3)
    box(0,-.131,.9,.477,.167,.02,black)
    for k in range(14):
        for j in range(4):
            box(.031*k-.201,-.18+j*.033,.92,.026,.027,.008,gun,.001)
    for k in range(5):
        u=-.98+k*.097
        pipe((u,-.28,.9),(u,-.28,1.05+k%3*.045),.039,olive if k%2 else steel)
        pipe((u,-.28,1.05+k%3*.045),(u,-.28,1.086+k%3*.045),.022,black)
    for k in range(4):
        v=-.36+k*.093
        pipe((.51,v,.915),(.84,v,.915),.009,steel)
        pipe((.84,v,.915),(.995,v,.915),.025,amber if k==1 else gun)
    for u,y,w,t,points in [
        (-.19,1.972,.59,.831,[(179,204),(274,208),(277,342),(186,343)]),
        (-1.04,1.79,.488,.35,[(342,236),(418,239),(419,289),(343,289)]),
        (-1.04,2.236,.572,.248,[(342,179),(420,185),(419,218),(342,214)])]:
        box(u,-.495,y-t/2,w+.044,.063,t+.044,black)
        decal(u,-.461,y,w,t,points,.76)
    group(start,x,z,pi/2,"Armorer")
    # Maintenance conduit, shutoff boxes and looped leads.
    for j in range(3):
        pipe((-3.34,-3.78,.2+.072*j),(-3.34,4.78,.2+.072*j),.032,steel)
        pipe((3.34,-3.78,.2+.072*j),(3.34,2.17,.2+.072*j),.032,gun)
    for sign,v in [(-1,-1.59),(-1,2.48),(1,-2.36),(1,1.65)]:
        for i in (-1,1):
            pipe((sign*3.342,v+i*.058,.21),(sign*3.342,v+i*.058,2.86),.022,gun)
        box(sign*3.33,v,1.26,.158,.36,.52,gun)
        box(sign*3.248,v,1.28,.043,.312,.48,steel)
        for j in range(5):
            box(sign*3.222,v,1.337+.028*j,.014,.187,.014,black)
    # Trench and cable drops.
    for u in (-1.96,1.99):
        box(u,0,.001,.197,9.43,.004,black,0)
        for k in range(147):
            box(u,k*.064-4.67,.005,.187,.021,.004,steel,0)
    for side in (-1,1):
        for k in range(3):
            u=side*(2.68+.21*k)
            pipe((u,-4.76,2.73),(u,4.76,2.73),.087,gun)
            for i in range(6):
                v=i*1.65-4.21
                pipe((u,v,2.73),(u,v+.061,2.73),.1,steel)
        for j in range(3):
            def cord(i):
                return (side*(1.31+j*.094),-4.8+i*.2,2.93-(.325-.055*j)*abs(sin(pi*i/12)))
            for i in range(48):
                pipe(cord(i),cord(i+1),.012,rubber)
    for light in s["lights"]:
        x,h,z=light["pos"]
        if light["name"] in ("alarm","west"):
            box(x,z,h+.24,.237,.237,3-h-.24,gun)
            pipe((x,z,h+.031),(x,z,h+.24),.081,red)
            for y in (.026,.153,.233):
                pipe((x,z,h+y),(x,z,h+y+.012),.096,gun)
            for k in range(8):
                u,v=x+.093*sin(k*pi/4),z+.093*cos(k*pi/4)
                pipe((u,v,h+.03),(u,v,h+.24),.005,gun)
        elif light["name"] not in ("east","cages"):
            box(x,z,2.762,1.23,.234,.109,gun)
            for side in (-1,1):
                pipe((x-.54,z+side*.045,2.721),(x+.54,z+side*.045,2.721),.035,strip)
                pipe((x+side*.426,z,2.86),(x+side*.426,z,3),.02,steel)
            for k in range(13):
                u=x+k*.09-.54
                pipe((u,z-.11,2.68),(u,z+.11,2.68),.006,black)

