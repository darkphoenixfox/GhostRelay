"""Security. The moving gate and chairs belong to Godot."""
from math import pi, sin, cos
import bpy
from geometry import box, pipe, mat

# UV corners of the eight independent feeds in the supplied custody illustration.
FEEDS = [
    [(163,164),(309,181),(308,263),(164,258)],
    [(326,182),(444,193),(443,268),(326,263)],
    [(456,199),(547,204),(545,270),(452,266)],
    [(562,208),(639,214),(637,272),(558,271)],
    [(164,272),(311,277),(311,357),(164,363)],
    [(325,278),(442,279),(442,351),(324,356)],
    [(454,279),(546,281),(544,344),(454,349)],
    [(556,282),(637,281),(635,340),(555,344)],
]


def dress(s, props, library, steel, gun, black, wall, white, label, inset, group):
    sc = bpy.context.scene
    red = mat("Alarm lens", (1,.062,.025), .25, 0, 5)
    tube = mat("Guarded tube", (.94,1,.95), .26, 0, 4)
    paper = mat("Carbon paper", (.742,.648,.454), .81)
    canvas = mat("Ticking", (.285,.31,.257), .89, bump=.008)
    blue = mat("Channel", (.13,.67,.91), .31, 0, 1.65)

    def art(x,z,y,w,t,pts,gain=.46):
        inset("custody",x,z,y,w,t,[(u/4.2,v/4.2) for u,v in pts],lit=gain,glazed=gain>1)

    # Offset the fixed grilles behind the sliding leaf so it can park on the left.
    def grille(x,z,w,h,t,n):
        for u in (-w/2+.028,w/2-.028):
            box(x+u,z,h,.056,.075,t,gun)
        for i in range(1,n):
            u=x+w*(i/n-.5)
            pipe((u,z,h),(u,z,h+t),.016,steel)
        for y in ([.04,.38,.99,1.63,t-.04] if t>1 else [.03,t-.03]):
            box(x,z,h+y-.021,w,.046,.042,gun)

    for name in ("booking_wall","bars_l","bars_r"):
        x,y,z=props[name]["pos"]
        w,t,d=props[name]["size"]
        grille(x,z,w,y,t,round(w/.14))
    side = props["cell"]
    x,_,z = side["pos"]
    length = side["size"][2]
    start = len(sc.objects)
    for k in (-1,1):
        u=k*length/4
        grille(u,0,length/2,0,2.26,10)
        grille(u,0,length/2,2.26,.74,10)
    group(start,x,z,pi/2,"Armory side grille")
    grille(-.75,-2.685,1.24,2.26,.74,9)
    for name in ("pier",):
        p=props[name]
        x,h,z=p["pos"]
        w,t,d=p["size"]
        box(x,z,h,w,d,t,wall,.009)
        box(x,z,0,w+.022,d+.023,.104,gun)
        for y in (.16,2.77):
            box(x,z,y,w+.014,d+.013,.033,steel)
    grille(1.28,-2.685,2.82,2.26,.74,20)
    box(1.28,-2.586,2.21,2.92,.201,.105,gun)
    box(1.28,-2.476,2.228,2.9,.027,.063,steel)
    box(1.28,-2.61,.002,2.82,.198,.011,gun)
    for i in range(14):
        pipe((i*.21-.072,-2.49,2.262),(i*.21-.072,-2.455,2.262),.011,black)
    box(1.53,-2.435,2.33,.823,.048,.161,black)
    label(1.53,-2.405,2.41,"HOLDING   /   04",.086,white)
    for name in ("cot","seat"):
        p=props[name]
        x,h,z=p["pos"]
        w,t,d=p["size"]
        box(x,z,.026,w-.127,d-.112,t-.144,black)
        box(x,z,t-.119,w,d,.065,steel,.016)
        if name=="cot":
            box(x,z,t-.06,w-.025,d-.018,.064,canvas,.026)
            box(x,z-.734,t,.54,.332,.097,paper,.047)
            for i in range(4):
                box(x,z+.45+.041*i,t,.74,.056,.019,gun)
        else:
            box(x,z,t-.056,w,d,.056,gun)
    x,h,z=props["custody_note"]["pos"]
    box(x,z,h,.232,.287,.012,paper,.001)
    for i in range(11):
        box(x-.012,z-.11+.019*i,h+.012,.164-.017*(i%3),.005,.001,gun,0)
    box(x+.071,z+.098,h+.012,.054,.03,.002,red,0)

    # The lift-key safe stays a working editor keypad.
    x,h,z=props["safe"]["pos"]
    box(x,z,h,.664,.195,.76,gun,.027)
    box(x,z+.097,h+.038,.586,.038,.684,black,.012)
    box(x,z+.121,h+.053,.561,.034,.652,steel,.011)
    f=z+.143
    for y in (.137,.56):
        pipe((x+.274,f,h+y),(x+.274,f,h+y+.109),.027,gun)
    for i,r in enumerate((.113,.09,.067,.041)):
        pipe((x-.077,f+i*.021,h+.512),(x-.077,f+.021+i*.021,h+.512),r,black if i%2 else steel)
    box(x+.129,f,h+.175,.144,.062,.236,gun)
    for i in range(12):
        box(x+.084+i%3*.045,f+.035,h+.198+i//3*.044,.03,.012,.027,blue if i==10 else steel)
    for i in range(3):
        a=i*2*pi/3
        pipe((x-.11,f+.042,h+.232),(x-.11+.117*sin(a),f+.042,h+.232+.117*cos(a)),.015,steel)
    label(x,-2.517,1.859,"SEC-04",.128,white)
    label(x,-2.517,1.744,"ACCESS   SAFE",.063,white)


    def desk(name,angle):
        x,h,z=props[name]["pos"]
        w,t,d=props[name]["size"]
        if angle==pi/2:
            w,d=d,w
        start=len(sc.objects)
        box(0,0,t-.071,w,d,.065,gun,.013)
        box(0,0,t-.024,w,d,.024,steel,.008)
        box(0,-d*.42,.09,w-.102,.063,.639,gun)
        for u in (-w/2+.24,0,w/2-.24):
            box(u,0,.03,.387,d-.122,.701,gun)
            box(u,0,0,.346,d-.17,.04,black)
            for i in range(4):
                box(u,d/2-.061,.084+i*.16,.351,.04,.144,steel)
                box(u,d/2-.03,.165+i*.16,.147,.033,.021,black)
        for u in (-w*.222,w*.222):
            box(u,-.19,t,.226,.194,.024,black)
            box(u,-.196,t,.08,.048,.213,steel)
            box(u,-.173,t+.102,.587,.072,.385,black,.012)
            art(u,-.134,t+.292,.542,.333,[(269,396),(374,387),(378,445),(274,451)],1.86)
            box(u,.17,t,.467,.168,.017,black)
            for j in range(4):
                for i in range(14):
                    box(u+(i-6.5)*.032,.121+j*.033,t+.016,.027,.026,.008,gun,.001)
            for i in range(6):
                a=i*pi/6
                b=(i+1)*pi/6
                pipe((u+.32*i/6,-.26,t+.16*(1-i/6)+.012+.042*sin(a)),
                     (u+.32*(i+1)/6,-.26,t+.16*(1-(i+1)/6)+.012+.042*sin(b)),.006,black)
        for j in range(2):
            box(0,-.076,t+j*.127,.36,.33,.125,gun)
            art(0,.093,t+.061+j*.127,.333,.104,[(165,448),(237,441),(242,462),(164,471)],.64)
        for i in range(5):
            u=w*.5-.083-i*.061
            box(u,-.17,t,.055,.254,.293+i%2*.043,gun if i%2 else black)
            box(u,-.039,t+.154,.043,.012,.109,paper)
        if name=="desk":
            for j in range(8):
                u=(j%4-1.5)*.986
                y=2.286-j//4*.562
                box(u,-.334,y-.274,.976,.149,.551,black,.013)
                art(u,-.254,y,.927,.502,FEEDS[j],2.14)
                box(u+.424,-.252,y-.264,.027,.008,.008,blue)
            for u in (-.41,.4):
                box(u,-.343,1.228,.196,.027,.229,paper)
                for k in range(7):
                    box(u,-.326,1.265+.022*k,.14,.006,.005,gun,0)
            box(.425,.194,t,.198,.174,.008,paper)
            for j in range(5):
                box(.42,.133+j*.022,t+.009,.135,.006,.001,gun,0)
        else:
            for i in range(4):
                box(.384+i*.007,.164,t+i*.004,.23,.294,.004,paper)
            box(.347,.162,t+.017,.01,.217,.01,black)
        group(start,x,z,angle,name)

    desk("desk",pi/2)
    desk("return_desk",pi)
    # Booking notices on the return beside the armory.
    for u,w,t,points in [
        (-.65,.384,.716,[(641,247),(687,253),(688,343),(641,343)]),
        (-1.119,.419,.336,[(721,264),(769,264),(769,310),(721,309)])]:
        box(u,-2.681,1.53-t/2,w+.022,.066,t+.022,black)
        art(u,-2.643,1.53,w,t,points,.68)
    # Outward-facing placards with riveted back plates visible through the cell.
    for u in (-1.12,-.65):
        for v in (-.143,.143):
            pipe((u+v,-2.728,1.649),(u+v,-2.634,1.649),.011,steel)
    box(-1.46,-2.681,0,.112,.12,3,steel)
    # Lockable property drawers face the seating area.
    start=len(sc.objects)
    for i in range(6):
        u=(i-2.5)*.59
        box(u,0,.025,.59,.63,2.03,gun)
        for j in range(4):
            h=.085+j*.487
            box(u,.32,h,.562,.037,.465,steel)
            box(u,.347,h+.214,.231,.021,.092,black)
            label(u,.362,h+.261,"E - %02d" % (1+i+j*6),.046,paper)
            pipe((u+.204,.345,h+.19),(u+.204,.376,h+.19),.021,black)
            for k in range(3):
                box(u,.346,h+.347+k*.022,.338,.01,.009,black)
    group(start,props["evidence"]["pos"][0],props["evidence"]["pos"][2],pi,"Property lockers")
    # Intake seating, evidence archive and numbered transfer placards.
    x,h,z=props["intake"]["pos"]
    for k in (-1,0,1):
        v=z+k*.872
        box(x,v,.386,.468,.843,.084,gun,.024)
        box(x+.178,v,.466,.087,.838,.492,steel,.025)
        for side in (-1,1):
            box(x,v+side*.343,.004,.279,.067,.391,black)
        for j in range(6):
            box(x+.133,v,.657+j*.036,.015,.422,.014,black)
    start=len(sc.objects)
    box(0,0,1.364,1.96,.07,.45,gun)
    label(0,.039,1.65,"INTAKE    /    04",.176,white)
    label(0,.039,1.469,"REMAIN SEATED UNTIL CALLED",.074,paper)
    group(start,3.42,z,-pi/2,"Intake")
    start=len(sc.objects)
    label(0,.12,2.296,"E V I D E N C E      /      S E C - 0 4",.131,white)
    for i in range(4):
        u=-2.56+i*.054
        pipe((u,.15,0),(u,.15,2.94),.023,steel)
    box(-2.51,.18,.61,.629,.192,1.21,gun)
    for i in range(11):
        box(-2.51,.284,.724+i*.037,.534,.029,.015,black)
    art(-2.51,.281,1.451,.508,.305,[(723,265),(768,264),(768,311),(722,311)])
    group(start,-1.54,5.5,pi,"Evidence")
    # Service trunk and vent high on the holding wall.
    for u in (-2.67,1.64):
        box(u,-5.326,1.286,1.32,.104,.611,gun)
        for k in range(13):
            box(u,-5.26,1.32+k*.043,1.209,.057,.024,black)
        for k in (-1,1):
            pipe((u+.734*k,-5.277,0),(u+.734*k,-5.277,2.94),.022,steel)
    for side in (-1,1):
        for k in range(3):
            u=side*(2.477+.202*k)
            pipe((u,-5.4,2.786),(u,5.4,2.786),.086,gun)
            for j in range(7):
                v=j*1.564-4.9
                pipe((u,v,2.786),(u,v+.061,2.786),.094,steel)
        for k in range(3):
            def cord(i):
                return (side*(1.015+k*.111),-5.3+i*.2,2.952-(.364-.051*k)*abs(sin(pi*i/13)))
            for i in range(53):
                pipe(cord(i),cord(i+1),.012,black)
    for l in s["lights"]:
        x,h,z=l["pos"]
        if l["name"]=="alarm":
            pipe((x,z,h+.211),(x,z,3),.086,gun)
            pipe((x,z,h+.05),(x,z,h+.242),.091,red)
            for j in range(4):
                pipe((x,z,h+.034+j*.065),(x,z,h+.046+j*.065),.108,gun)
            for j in range(8):
                u,v=x+.104*sin(j*pi/4),z+.104*cos(j*pi/4)
                pipe((u,v,h+.04),(u,v,h+.25),.005,gun)
        elif l["name"]!="cctv":
            box(x,z,2.804,1.044,.189,.148,gun)
            for k in (-1,1):
                pipe((x-.492,z+k*.042,2.764),(x+.492,z+k*.042,2.764),.033,tube)
                pipe((x-.496,z+k*.065,2.718),(x+.496,z+k*.065,2.718),.005,gun)
            for k in range(12):
                u=x+k*.086-.471
                pipe((u,z-.094,2.718),(u,z+.094,2.718),.005,black)

