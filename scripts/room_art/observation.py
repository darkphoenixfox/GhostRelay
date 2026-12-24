"""Observation control room. Screen UVs in the director's 1344 x 756 artwork."""
import bpy
from math import pi, sin, cos, tau, radians
from geometry import box, mat, pipe, slab

FEEDS = [
    [(180,216),(390,224),(390,319),(183,321)],
    [(405,228),(559,234),(559,315),(405,317)],
    [(570,235),(698,242),(697,315),(570,315)],
    [(294,146),(392,154),(385,209),(290,202)],
    [(413,145),(572,163),(560,222),(406,212)],
    [(77,129),(147,139),(143,187),(75,182)],
    [(199,144),(264,151),(263,196),(197,191)],
    [(839,346),(913,344),(912,406),(840,412)],
    [(924,344),(1007,344),(1006,401),(924,400)],
    [(968,169),(1045,158),(1053,213),(978,219)],
    [(80,303),(149,302),(150,350),(81,354)],
    [(1062,156),(1155,141),(1164,202),(1071,211)],
]


def dress(props, steel, gun, black, wall, white, label, inset, group, fascia):
    sc = bpy.context.scene
    amber = mat("Record", (1,.39,.066), .28, 0, 3)
    ice = mat("Link", (.28,.88,.94), .25, 0, 2)
    red = mat("Fault", (1,.024,.009), .23, 0, 6)
    paper = mat("Stationery", (.63,.58,.47), .78)
    stain = mat("Dried blood", (.13,.007,.004), .42)

    def wire(a,b,sag,r=.012):
        last = a
        for i in range(1,13):
            t = i/12
            x,z,h = [u+(v-u)*t for u,v in zip(a,b)]
            p = (x,z,h-4*t*(1-t)*sag)
            pipe(last,p,r,black)
            last = p

    def display(x,z,h,w,t,index):
        box(x,z-.047,h-t/2,w,.09,t,black,.014)
        box(x,z-.093,h-t*.4,w*.78,.042,t*.8,gun,.012)
        inset("surveillance", x,z+.001,h+.006,w-.036,t-.05,
              [(u/4.2,v/4.2) for u,v in FEEDS[index]], 0.86, True)
        glass = sc.objects[-1].active_material
        shader = next(n for n in glass.node_tree.nodes if n.type=="BSDF_PRINCIPLED")
        shader.inputs["Specular IOR Level"].default_value=.18
        shader.inputs["Coat Weight"].default_value=.11
        box(x+w*.39,z+.002,h-t/2+.011,.014,.005,.006,amber if index==6 else ice)
        for i in range(4):
            box(x-w*.4+i*.023,z+.002,h-t/2+.009,.016,.005,.008,steel)

    def keys(x,z,h,w):
        box(x,z,h,w,.137,.018,black)
        for j in range(4):
            for i in range(14):
                box(x+(i-6.5)*w/15,z+(j-1.5)*.029,h+.017,w/18,.024,.009,
                    amber if i==13 and j==1 else gun,.002)

    def bank(width,rows,y):
        box(0,0,y,width,.13,len(rows)*.51+.04,gun,.023)
        for j,row in enumerate(rows):
            unit = (width-.05)/sum(k for k,_ in row)
            u = .025-width/2
            for k,idx in row:
                display(u+unit*k/2,.189,y+.277+j*.51,unit*k-.012,.498,idx)
                u += unit*k

    start = len(sc.objects)
    if "monitor_wall" in props:
        p = props["monitor_wall"]
        bank(p["size"][0], [[(1,5),(2,8),(2,11),(2,7),(1,10)],
                           [(1,9),(3,0),(2.6,1),(2.4,2),(1,5)],
                           [(1,6),(2,3),(3,4),(2,11),(1,9)]], .99)
        group(start,p["pos"][0],p["pos"][2]-.05,0,"Surveillance array")
    for x in (-1.84,.85,-.44):
        keys(x,-1.975,.91,.39)

    if "control_island" in props:
        p = props["control_island"]
        start = len(sc.objects)
        w,t,d = p["size"]
        a,b = w/2,d/2
        from materials import incidents
        top = steel.copy()
        incidents(top, [["spray","floor",-.6,0,.81,.82,.39,11,.95],
                        ["pool","floor",-.67,0,.87,.49,.21,-18,.9]], bpy.data.images["outbreak.png"])
        for h,thick,m in [(t-.08,.055,gun),(t-.025,.025,top)]:
            slab("Chamfered worktop", [(-a+.17,-b),(a-.17,-b),(a,-b+.17),(a,b-.17),
                 (a-.17,b),(-a+.17,b),(-a,b-.17),(-a,-b+.17)],h,thick,m)
        box(0,0,0,w-.32,.45,.67,black,.035)
        for x in (-.96,0,.96):
            box(x,0,.035,.28,.8,.64,gun,.023)
            box(x,0,0,.3,.81,.062,black)
            for side in (-1,1):
                box(x,.405*side,.1,.23,.015,.51,steel)
                for i in range(9):
                    box(x,.417*side,.137+i*.021,.19,.012,.011,black)
                box(x,.42*side,.524,.175,.027,.039,black)
                box(x+.062,.435*side,.535,.017,.007,.009,amber)
        for side in (0,pi):
            sub = len(sc.objects)
            for i,x in enumerate((-.78,-.26,.26,.78)):
                local = len(sc.objects)
                box(0,0,t,.227,.146,.016,black)
                box(0,-.026,t+.01,.065,.037,.19,gun)
                display(0,.044,t+.274,.493,.314,([3,6,7,8] if not side else [9,11,2,4])[i])
                wire((0,-.05,t+.24),(.173,-.052,t+.01),.044,.006)
                group(local,x,.1+abs(x)*.088,radians((1.5-i)*8),"Tilt stand")
                box(x,.27,t,.486,.133,.056,gun,.012)
                for j in range(10):
                    u=x+(j-4.5)*.044
                    box(u,.27,t+.056,.037,.091,.005,black)
                    for k in range(3):
                        m = [ice,amber,steel,steel,gun,gun,gun,black][(i+j*3+k)%8]
                        box(u,.24+k*.03,t+.061,.024,.017,.01,m,.002)
            keys(.52,.433,t,.36)
            if side:
                keys(-.51,.433,t,.36)
            group(sub,0,0,side,"Operator stations")
        for i in range(4):
            start_sheet=len(sc.objects)
            box(0,0,t+i*.002,.203,.21,.002,paper)
            group(start_sheet,.044,.412,.09*i,"Orders")
        for i in range(6):
            box(.059,.375+i*.016,t+.009,.129,.004,.001,black)
        for x in (-.86,):
            pipe((x,-.434,t),(x,-.434,t+.096),.045,paper)
            pipe((x,-.434,t+.096),(x,-.434,t+.097),.039,black)
        for i in range(4):
            start_sheet=len(sc.objects)
            box(0,0,t+.003*i,.18,.208,.003,paper)
            group(start_sheet,.849,-.414,.082*i,"Printouts")
        for i in range(7):
            box(.835,-.459+i*.013,t+.013,.109,.004,.001,gun)
        for i in range(2):
            wire((-.885,-.32+i*.014,t+.04),(-.34,-.404+i*.024,t+.03),.023,.004)
        # Discarded headset, coiled lead and the station's two floor feeds.
        for x in (-.301,-.161):
            for radius,offset,finish in [(.052,0,black),(.042,.015,steel),(.039,.022,gun)]:
                pipe((x,.411,t+.047+offset),(x,.458,t+.047+offset),radius,finish)
        for i in range(15):
            def band(q):
                return (-.231+.093*cos(q),.444+.09*sin(q),t+.048)
            pipe(band(i*pi/15),band((i+1)*pi/15),.011,black)
        wire((-.299,.46,t+.035),(-.27,.576,t+.02),0,.005)
        wire((-.27,.576,t+.02),(-.014,.576,t-.033),.207,.005)
        for i in range(3):
            wire((-1.096,-.13+i*.04,.41),(-1.096,.18+i*.06,.53),.31+i*.041)
        for i in range(5):
            x=-.74+i*.037
            h=[.13,.061,.32,.23,.08][i]
            box(x,b+.002,t-h,.017,.006,h,stain)

        group(start,p["pos"][0],p["pos"][2],radians(p.get("rot",0)),"Control island")

    start=len(sc.objects)
    if "equipment_rack" in props:
        p=props["equipment_rack"]
        for x in (-.28,.28):
            box(x,0,.04,.555,.42,2.14,black,.017)
            for j in range(10):
                h=.1+j*.201
                box(x,.213,h,.495,.046,.183,gun)
                for k in range(8):
                    box(x-.074,.239,h+.026+.018*k,.28,.011,.011,black)
                if j in (3,8):
                    display(x+.06,.274,h+.088,.31,.173,7 if j==3 else 8)
                else:
                    for k in range(4):
                        box(x+.102+.027*k,.24,h+.116,.014,.009,.009,
                            amber if (k+j)%3 else ice)
        group(start,p["pos"][0],p["pos"][2],pi,"South")
    start=len(sc.objects)
    bank(2.46,[[(1,10),(2,2),(2,0)],[(2,4),(2,1),(1,6)]],1.16)
    box(0,0,.74,2.49,.18,.38,black)
    label(0,.102,.946,"V A T   C O N T R O L    /    SEC   03",.089,white)
    group(start,-.54,2.565,pi,"South")
    for side in (-1,1):
        for j in range(3):
            start=len(sc.objects)
            fascia(0,0,1.37,.79,1.73,gun,steel)
            for i in range(8):
                box(0,.043,.68+i*.036,.56,.02,.021,black)
            group(start,side*2.445,-1.33+j*.86 if side<0 else -1.84+j*.79,
                  -side*pi/2,"Shielding")
    for side in (-1,1):
        p=props.get("east_telemetry" if side>0 else "west_telemetry")
        if not p:
            continue
        start=len(sc.objects)
        if side>0:
            bank(1.81, [[(2,7),(2,8),(1,5)],[(1,9),(2,11),(2,0)]],1.27)
        else:
            box(0,.044,1.23,1.81,.152,1.09,black,.023)
            for i in range(3):
                u=(i-1)*.6
                fascia(u,.127,1.765,.574,1.02,gun,steel)
                for k in range(9):
                    box(u,.17,1.93+k*.023,.392,.014,.013,black)
                label(u,.169,1.819,"UPS   /   0"+str(i+1),.063,white)
                box(u,.17,1.44,.36,.038,.232,black)
                for j in range(6):
                    x=u+.052*(j-2.5)
                    box(x,.204,1.48,.041,.039,.127,steel)
                    box(x,.227,1.51 if j else 1.56,.037,.023,.038,black)
                    box(x,.204,1.628,.019,.012,.014,amber if j else red)
                wire((u-.17,.177,2.21),(u+.214,.172,2.83),.278)
        for i in range(3):
            u=(i-1)*.605
            box(u,.08,.105,.596,.219,1.13,gun,.024)
            for k in range(5):
                box(u,.194,.17+k*.197,.55,.033,.18,black)
                for j in range(6):
                    box(u-.1,.214,.19+k*.197+j*.022,.285,.008,.01,gun)
                for j in range(4):
                    box(u+.106+j*.033,.215,.29+k*.197,.018,.009,.009,
                        amber if (k+j+i)%3 else ice)
        group(start,p["pos"][0]+side*.026,p["pos"][2],-radians(p["rot"]),"Telemetry")
    if "feed_trunk" in props:
        p=props["feed_trunk"]
        start=len(sc.objects)
        box(0,0,.03,.146,1.35,2.37,black)
        for i in range(12):
            z=(i-5.5)*.103
            pipe((.087,z,.04),(.087,z,2.76),.027,steel if i%5==1 else gun)
        for h in (.18,1.1,2.18):
            box(.105,0,h,.04,1.344,.062,steel)
        group(start,p["pos"][0],p["pos"][2],0,"Feed trunk")
    for i in range(5):
        wire((-2.32,-1.59+i*.09,2.85),(.69,-1.94+i*.09,2.86),.27+.055*i)
        wire((.26,.12+i*.07,2.92),(2.43,.97+i*.09,2.83),.19+.047*i)
    for j in range(3):
        wire((-1.95,.49+.07*j,2.89),(.34,.24+.06*j,2.92),.29+.062*j,.009)
    x,z=1.28,.08
    pipe((x,z,2.72),(x,z,3),.119,gun)
    pipe((x,z,2.525),(x,z,2.72),.073,red)
    for j in range(8):
        u,v=x+.084*cos(j*tau/8),z+.084*sin(j*tau/8)
        pipe((u,v,2.51),(u,v,2.723),.006,black)
    pipe((x,z,2.5),(x,z,2.518),.09,black)
    for i,(u,v,angle) in enumerate([(-1.03,1.85,.33),(-1.21,1.94,-.49),
                                   (1.19,-.52,.68),(.62,2.22,.21),(-1.84,-1,-.77)]):
        start=len(sc.objects)
        box(0,0,.002+i*.001,.21,.286,.001,paper)
        for j in range(9):
            box(0,.01*j,.0032+i*.001,.144,.003,.001,gun)
        box(-.033,-.079,.0032+i*.001,.092,.032,.001,black)
        group(start,u,v,angle,"Shift records")
    for x in (-1.58,1.58):
        box(x,0,.001,.319,2.64,.005,steel)
        box(x,0,.006,.285,2.61,.004,black)
        for i in range(58):
            box(x,-1.28+.045*i,.01,.284,.018,.006,gun)

