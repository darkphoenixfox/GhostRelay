"""Lazaret commissary fittings. Positions use editor metres and table anchors."""
from math import pi, cos, sin, tau
import random
from geometry import pipe, mat, slab, make, loc


def dress(sc, props, part, group, label, inset, steel, gun, dark, black, wall, white, warm, cyan):
    rng = random.Random(48)
    stain = mat("Oxblood", (.091,.002,.001), .34)
    china = mat("Glazed ivory", (.49,.46,.39), .31)
    amber = mat("Amber glass", (.12,.032,.009), .23,.22)
    fault = mat("Thermal lockout", (.95,.022,.003), .23,0,2.1)

    def shelf(x,z,h,w):
        part(x,z,h,w,.29,.042,steel)
        part(x,z+.146,h,w,.015,.022,gun)
        for side in (-1,1):
            u=x+side*w*.39
            pipe((u,z-.12,h-.18),(u,z+.115,h),.014,gun)
            part(u,z-.12,h-.19,.041,.028,.19,gun)

    def bottle(x,z,h,n):
        r=.034+.007*(n%3)
        body=amber if n%4 else steel
        for y,dy,width,m in [(0,.154,r,body),(.034,.064,r+.001,china),
                             (.155,.032,r*.53,body),(.185,.018,r*.68,gun)]:
            pipe((x,z,h+y),(x,z,h+y+dy),width,m)

    def rack(x,z,h):
        for v in (-.11,.11):
            pipe((x-.29,z+v,h+.012),(x+.29,z+v,h+.012),.009,gun)
        for i in range(8):
            u=x-.245+i*.07
            for v in (-.11,.11):
                pipe((u,z+v,h),(u+.009,z+v,h+.133),.006,steel)
            if i in (3,6):
                continue
            pipe((u,z,h+.126),(u+.023,z,h+.126),.121,china)
            pipe((u+.024,z,h+.126),(u+.026,z,h+.126),.094,wall)

    def tap(x,z,h):
        pipe((x,z,h),(x,z,h+.32),.018,steel)
        for i in range(10):
            a,b=i*pi/10,(i+1)*pi/10
            pipe((x,z+.105*(1-cos(a)),h+.32+.105*sin(a)),
                 (x,z+.105*(1-cos(b)),h+.32+.105*sin(b)),.018,steel)
        pipe((x,z+.21,h+.32),(x,z+.21,h+.216),.024,steel)
        for side in (-1,1):
            pipe((x+side*.12,z,h),(x+side*.12,z,h+.064),.031,gun)
            part(x+side*.14,z,h+.061,.094,.028,.019,cyan if side==1 else fault)

    def splash(x,z,h,w,d):
        pts=[]
        for i in range(42):
            a=tau*i/42
            r=.77+.13*sin(3*a)+.11*sin(5*a)+rng.uniform(-.041,.041)
            pts.append((x+w*r*cos(a),z+d*r*sin(a)))
        slab("Prep stain",pts,h+.001,.001,stain,b=.0002)

    # Rectify selected appliance faces from the director's 1344 x 756 reference.
    def face(x,z,y,w,h,uv,power=.46):
        inset("commissary",x,z,y,w,h,[(a/4.2,b/4.2) for a,b in uv],lit=power,glazed=True)

    # Work in local +Z, then reverse the wash station to face into the room.
    if "wash_station" in props:
        p=props["wash_station"]
        x,_,z=p["pos"]
        h=p["size"][1]
        start=len(sc.objects)
        for u in (-.71,.08):
            part(u,.021,h,.76,.53,.019,steel,.008)
            part(u,.021,h+.018,.683,.46,.005,black)
            part(u,.021,h+.022,.61,.391,.003,gun)
            pipe((u,.04,h+.024),(u,.04,h+.027),.046,steel)
            tap(u,-.237,h)
        rack(1.05,.05,h)
        for i in range(4):
            bottle(-1.59+i*.119,-.09,h,i)
        for u in (-1.35,1.35):
            part(u,-.32,1.59,.88,.08,.83,gun,.016)
            for k in (-1,1):
                part(u+k*.415,-.035,1.6,.044,.04,.8,steel)
            for j in range(3):
                y=1.61+j*.246
                part(u,-.187,y,.81,.31,.024,steel)
                for k in range(5-j%2):
                    bottle(u-.315+k*.122,-.099,y+.024,k+j)
            part(u+.267,-.006,1.6,.31,.031,.8,wall,.012)
            part(u+.16,.017,1.85,.022,.033,.31,gun)
            part(u,-.007,2.365,.77,.033,.014,cyan)
        part(0,-.165,2.216,1.74,.34,.094,gun)
        part(0,.01,2.227,1.56,.024,.044,warm)
        part(0,-.17,2.194,1.56,.156,.02,warm)
        part(0,-.28,1.757,1.66,.08,.352,dark)
        label(0,-.23,1.92,"04   /   STERILIZE",.137,white)
        part(0,-.226,1.794,1.39,.012,.014,cyan)
        # Magnetic tool rail and six different blades.
        part(1.19,-.294,1.366,1.02,.051,.056,gun)
        for i in range(6):
            u=.79+i*.15
            length=.15+.031*(i%3)
            part(u,-.251,1.359-length,.06+.017*(i%2),.013,length,steel)
            part(u,-.25,1.353,.038,.033,.139,black,.01)
            for y in (1.38,1.46):
                pipe((u,-.236,y),(u,-.229,y),.006,steel)
        face(1.62,.015,2.0,.243,.39,[(1172,258),(1254,251),(1257,340),(1172,342)],.13)
        part(-1.43,.04,2.348,1.1,.089,.581,black,.027)
        face(-1.43,.088,2.644,1.02,.504,[(1176,145),(1296,121),(1308,198),(1184,213)],.93)
        group(start,x,z,pi,"Commissary wash line")

    if "hobs" in props:
        p=props["hobs"]
        x,_,z=p["pos"]
        h=p["size"][1]
        part(x,z+.415,h-.184,3.14,.051,.171,gun)
        for i in range(12):
            u=x-1.42+i*.255
            pipe((u,z+.44,h-.1),(u,z+.49,h-.1),.049,steel)
            pipe((u,z+.49,h-.1),(u,z+.507,h-.1),.035,black)
            part(u,z+.508,h-.099,.006,.003,.026,white)
            part(u+.077,z+.443,h-.089,.025,.008,.015,fault if i in (5,6) else dark)
        for u in (x-.83,x+.83):
            pipe((u,z,2.67),(u,z,3.0),.21,gun)
            for y in (2.73,2.93):
                pipe((u,z,y),(u,z,y+.041),.225,steel)
        part(x,z+.46,2.374,1.26,.048,.22,dark)
        label(x,z+.489,2.484,"EXTRACT    /    FAULT",.086,fault)
        shelf(-2.14,-3.78,1.8,1.36)
        for i in range(8):
            u=-2.69+i*.154
            bottle(u,-3.73,1.842,i)
            if i%3:
                pipe((u,-3.664,1.8),(u,-3.664,1.42),.012,steel)
                pipe((u,-3.686,1.393),(u,-3.623,1.393),.062,steel)

    if "freezer" in props:
        x,_,z=props["freezer"]["pos"]
        for i in range(3):
            v=z+(i-1)*.97
            start=len(sc.objects)
            fronts=[[(821,330),(879,326),(879,472),(821,468)],
                    [(662,326),(700,326),(700,452),(662,449)],
                    [(895,325),(949,324),(949,478),(895,473)]]
            face(0,.404,1.19,.88,1.79,fronts[i],.79)
            group(start,x,v,-pi/2,"Cold storage")
            part(x-.412,v,2.094,.046,.908,.143,gun)
            part(x-.438,v,2.12,.016,.716,.025,cyan)
            part(x-.441,v+.35,.71,.043,.027,.69,steel)
            for y in (.71,1.38):
                part(x-.407,v+.35,y,.1,.041,.039,black)
            for j in range(5):
                part(x-.41,v,.078+j*.033,.032,.83,.019,gun)
            part(x-.414,v-.425,.31,.013,.012,1.73,cyan)
        part(x,z+1.482,1.07,.59,.041,.143,black)
        label(x,z+1.512,1.14,"-18 C   /   HOLD",.062,cyan)

    if "prep_1" in props:
        p=props["prep_1"]
        x,_,z=p["pos"]
        h=p["size"][1]
        splash(x+.208,z-.76,h,.27,.325)
        # Rest beside the utensil tray, rolling over the exposed worktop lip.
        linen=mat("Laundered towelling",(.57,.53,.42),.84,0,0,.001)
        stripe=mat("Woven teal stripe",(.042,.153,.143),.79)
        verts,faces=[],[]
        for j in range(49):
            for i in range(25):
                u=i/24
                v=j/48
                fold=.014*sin(21*u+v*3)+.008*cos(36*u-v*5)
                a=min(pi/2,max(0,(j-25)*pi/10))
                dx=min(j,25)*.017+.034*sin(a)+fold*sin(a)
                dy=.034*(cos(a)-1)+.009-max(0,j-30)*(.012+.003*sin(u*6))+.22*fold*cos(a)
                verts.append(loc(x+.04+dx,z+.825+.204*u+.027*sin(v*6),h+dy))
                n=len(verts)-1
                if i and j:
                    faces.append((n-26,n-25,n,n-1))
        cloth=make("Prep towel",verts,faces,linen,0)
        cloth.data.materials.append(stripe)
        for f in cloth.data.polygons:
            f.use_smooth=True
            f.material_index=int(f.index//24 in (41,42,45))
        cloth.modifiers.new("Woven edge","SOLIDIFY").thickness=.004
        for i in range(19):
            v=z-.78+rng.uniform(-.135,.135)
            part(x+.45,v,h-.037,.012,.012,.04,stain)
            length=rng.uniform(.042,.318)
            part(x+.452,v,h-length,.005,rng.uniform(.005,.021),length,stain)
        for i in range(17):
            v=z-.74+rng.uniform(-.42,.34)
            splash(x+rng.uniform(.06,.39),v,h,.018,.012)
        part(x+.01,z+.597,h,.52,.339,.019,steel)
        part(x+.01,z+.597,h+.019,.47,.29,.006,gun)
        for i in range(5):
            v=z+.51+i*.044
            pipe((x-.176,v,h+.036),(x+.13,v+.018,h+.036),.008,steel)
            pipe((x+.13,v+.018,h+.036),(x+.184,v+.018,h+.036),.016,black)
        for i in range(3):
            bottle(x-.303,z+.59+i*.13,h,i)
        start=len(sc.objects)
        part(0,.44,.038,.897,.052,.78,gun,.014)
        face(0,.47,.441,.82,.728,[(581,508),(690,498),(692,634),(581,647)],.225)
        for u in (-.439,-.176,.434):
            part(u,.477,.05,.024,.036,.767,steel)
        for i in range(4):
            part(.128,.483,.064+i*.181,.582,.068,.018,steel)
        group(start,x,z,pi/2,"Ration processor")
        for i in (-1,1):
            part(x,z+1.505*i,.71,.67,.029,.083,gun)
            part(x,z+1.521*i,.739,.575,.009,.023,cyan)
        for i in range(3):
            part(x+.46,z+i*.86-.86,.713,.029,.484,.038,gun)
            part(x+.476,z+i*.86-.86,.724,.006,.39,.008,cyan)

    # Split the blank east bulkhead into a tagged power bay and exposed feed.
    start=len(sc.objects)
    part(0,.08,1.28,1.45,.14,.66,gun,.022)
    part(0,.163,1.34,1.36,.034,.53,wall)
    label(0,.186,1.664,"COMMISSARY",.159,black)
    label(0,.186,1.485,"LAZARET   /   STAFF ONLY",.071,black)
    for i in range(10):
        part(-.63+.14*i,.179,1.264,.079,.014,.043,amber)
    part(0,.12,2.043,1.41,.2,.08,dark)
    part(0,.227,2.062,1.23,.018,.036,warm)
    for u in (-.88,-1.01):
        pipe((u,.085,.12),(u,.085,2.79),.039,gun)
        for h in (.18,.82,1.68,2.21,2.69):
            pipe((u,.085,h),(u,.085,h+.06),.052,steel)
    group(start,2.99,2.16,-pi/2,"Commissary bulkhead")

    for u,r in [(-2.39,.082),(-2.16,.06),(1.54,.075)]:
        pipe((u,-3.99,2.81),(u,3.99,2.81),r,gun)
        for j in range(6):
            v=-3.43+1.34*j
            pipe((u,v,2.81),(u,v+.061,2.81),r+.018,steel)
            part(u,v+.03,2.81,.043,.041,.19,steel)
    for k in range(3):
        for j in range(4):
            def pt(i):
                t=i/14
                return (1.42-.036*k,-3.45+1.72*(j+t),2.85-(.17+.031*k)*sin(pi*t))
            for i in range(14):
                pipe(pt(i),pt(i+1),.012,black if k else amber)

    # Flush gratings on the wet side. No change to the walking surface.
    for name,offset,length in [("prep_1",.81,2.81),("wash_station",-.68,3.21),
                               ("hobs",.73,2.98)]:
        if name not in props:
            continue
        x,_,z=props[name]["pos"]
        start=len(sc.objects)
        part(0,offset,.0003,length,.137,.002,steel,.0004)
        part(0,offset,.0024,length-.032,.106,.001,black,.0002)
        n=int(length/.044)
        for i in range(1,n):
            part((i/n-.5)*length,offset,.0035,.017,.114,.002,gun,.0003)
        group(start,x,z,pi/2 if name=="prep_1" else 0,"Trench drain")
    for z in (-2.32,2.19):
        part(0,z,2.895,5.96,.144,.103,gun)
        for x in (-1.84,.39):
            part(x,z+.364,2.966,1.1,.486,.03,black)
            for i in range(23):
                part(x+(i-11)*.047,z+.364,2.953,.018,.455,.023,steel)
    # Duct elbow above the range.
    pipe((-2.94,-3.52,2.778),(-.49,-3.52,2.778),.136,steel)
    for i in range(7):
        x=-2.83+i*.353
        pipe((x,-3.52,2.778),(x+.027,-3.52,2.778),.145,gun)
    if "hobs" in props:
        x,_,z=props["hobs"]["pos"]
        part(x+.74,z-.322,1.351,.762,.084,.469,black,.022)
        face(x+.74,z-.273,1.586,.703,.421,[(476,350),(531,350),(531,387),(476,390)],.81)
        part(x-.905,z-.296,1.132,.272,.124,.572,gun)
        for i in range(4):
            part(x-.905,z-.226,1.25+i*.098,.162,.024,.044,cyan if i==3 else black)
