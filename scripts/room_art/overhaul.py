"""B4 compressor overhaul. Local coordinates in metres, north at negative z."""
from math import sin, cos, pi, tau, radians
from random import Random
import bpy
from mathutils import Vector, Matrix
from geometry import loc, mat, pipe, make
from materials import incidents


def route(points, r, m):
    for a, b in zip(points, points[1:]):
        pipe(a, b, r, m)


class Bay:
    def __init__(self, sc, spec, library, part, group, image, label, material, wall, steel, gun, black, bronze, yellow):
        self.sc, self.spec, self.library = sc, spec, library
        self.p, self.group, self.label = part, group, label
        self.wallmat, self.s, self.g, self.b, self.c, self.y = wall, steel, gun, black, bronze, yellow
        self.rng = Random(773)
        self.y = material("Chipped ochre",(0,0),(.87,.46,.057),(.38,.62),.001,.64,.27,image("wall"))
        self.sheet = image("overhaul")
        self.amber = mat("Caged beacon",(1,.33,.041),.21,0,9)
        self.tube = mat("Daylight",(.79,.95,1),.23,0,5)
        self.oil = mat("Spent oil",(.014,.012,.008),.145,.25)
        self.deckmat = material("Machine bay screed",(0,0),(1.09,1.15,1.02),(.44,.67),.003,.25,.12,image("concrete"))
        incidents(self.deckmat,[
            ("spill","floor",.1,0,-1.05,1.52,1.17,8,.95),
            ("spill","floor",-1.26,0,-1.74,1.01,.67,51,.88),
            ("spray","floor",1.58,0,3.01,1.23,.83,26,.76)
        ],image("outbreak"))

    def plate(self,x,z,h,w,t,rect):
        # UV details from the director's maintenance illustration.
        m=mat("Maintenance detail",(.2,.2,.2),.49,.18)
        nt=m.node_tree
        tex=nt.nodes.new("ShaderNodeTexImage")
        tex.image=self.sheet
        bs=next(n for n in nt.nodes if n.type=="BSDF_PRINCIPLED")
        nt.links.new(tex.outputs[0],bs.inputs["Base Color"])
        ob=make("Inset",[loc(x+i*w/2,z,h+j*t/2) for i,j in [(-1,-1),(1,-1),(1,1),(-1,1)]],[(0,1,2,3)],m,0)
        layer=ob.data.uv_layers.new()
        a,b,c,d=rect
        for i,(u,v) in enumerate([(a,d),(c,d),(c,b),(a,b)]):
            layer.data[i].uv=(u/1344,1-v/756)

    def wall(self,tag,L,H):
        p,s,g,b=self.p,self.s,self.g,self.b
        p(0,-.05,0,L,.09,H,b)
        n=round(L/1.53)
        for i in range(n):
            x=(i+.5)*L/n-L/2
            p(x,-.018,0,L/n-.005,.048,H,self.wallmat)
            for h in (.28,1.09,2.4):
                pipe((x-L/n/2+.061,.007,h),(x-L/n/2+.061,.014,h),.014,g)
        p(0,.01,0,L,.04,.109,g)
        for h,r,m in [(2.78,.106,g),(3.04,.071,s),(2.6,.035,b)]:
            pipe((-L/2,.132,h),(L/2,.132,h),r,m)
            for i in range(n):
                u=(i+.31)*L/n-L/2
                pipe((u,.132,h),(u+.06,.132,h),r*1.22,s)
        for j in range(4):
            h=2.47-j*.028
            route([(-L/2+i*L/32,.039,h-.039*abs(sin(i*pi/8))) for i in range(33)],.011,b)
        if tag in ("West","East"):
            for x in (-3.29,1.32 if tag=="East" else 2.56):
                p(x,.071,0,.29,.145,H,self.wallmat)
                for side in (-1,1):
                    p(x+side*.139,.145,0,.021,.025,H,g)
                p(x,.146,1.12,.19,.099,.32,g)
                pipe((x,.086,1.43),(x,.086,2.4),.024,b)
            x=.65 if tag=="West" else 1.32
            p(x,.166,2.25,.148,.06,.212,b)
            pipe((x,.21,2.27),(x,.21,2.42),.061,self.amber)
            for h in (2.26,2.32,2.38,2.42):
                pipe((x,.21,h),(x,.21,h+.012),.069,g)
        if tag=="North":
            self.label(-1.25,.02,1.65,"SERVICE   /   04",.173,g)
            for u in (-2.26,-2.05,-1.84):
                pipe((u,.099,0),(u,.099,2.81),.067,s)
                for h in (.27,1.84):
                    pipe((u,.099,h),(u,.099,h+.045),.092,g)

    def deck(self,cx,cz,X,Z,H):
        p,b,g,s=self.p,self.b,self.g,self.s
        p(cx,cz,-.09,2*X,2*Z,.09,self.deckmat)
        p(cx,cz,H,2*X,2*Z,.1,self.wallmat)
        engine = next((p for p in self.spec["props"] if p["name"]=="compressor"),None)
        if engine:
            first=len(self.sc.objects)
            self.markings()
            self.group(first,engine["pos"][0],engine["pos"][2],radians(engine.get("rot",0)),"Service markings")
        self.overhead(cx,cz,X,Z,H)
        for u in (-2.681,2.681):
            for z in (-3.29,1.32 if u>0 else 2.56):
                pipe((u,z,0),(u,z,2.95),.086,g)
                for h in (.18,.39,1.21,2.11,2.63):
                    pipe((u,z,h),(u,z,h+.062),.106,s)
                for i in range(3):
                    pipe((u+.092,z+.04*i,1.1),(u+.092,z+.04*i,2.79),.012,b)
        route([(1.97+.54*sin(i*.157),1.27-i*.114,.015) for i in range(37)],.014,b)
        route([(-2.31+.346*sin(i*.3),-2.67+i*.087,.016) for i in range(29)],.014,b)
        for j in range(4):
            x=-1.52+.22*j
            p(x,-4.41,0,.162,.29,.444,s)
            p(x,-4.41,.443,.117,.263,.051,g)
            p(x,-4.41,.49,.032,.066,.072,self.y)

    def markings(self):
        for x in (-.95,.95):
            for i in range(38):
                if self.rng.random()>.09:
                    self.p(x,-1.94+.104*i,.0003,self.rng.uniform(.041,.056),self.rng.uniform(.088,.106),.001,self.y,0)

    def overhead(self,cx,cz,X,Z,H):
        p,b,g,s=self.p,self.b,self.g,self.s
        for u in (-2.14,-1.88,1.88,2.13,2.38):
            pipe((u,-Z,H-.23),(u,Z,H-.23),.092,g)
            for v in range(-4,5,2):
                pipe((u,v,H-.23),(u,v+.067,H-.23),.109,s)
        for z in (-3.18,-.34,2.65):
            p(0,z,H-.174,X*2,.18,.174,g)
        for l in self.spec["lights"]:
            x,h,z=l["pos"]
            if h<2.8:
                continue
            p(x,z,h+.096,1.14,.242,.085,g)
            for d in (-.056,.056):
                pipe((x-.51,z+d,h+.078),(x+.51,z+d,h+.078),.031,self.tube)
            for u in (-.417,.417):
                pipe((x+u,z,h+.151),(x+u,z,H),.011,b)
        for x,z in [(.12,-1.21),(.91,-1.12)]:
            p(x,z,.004,.53,.392,.026,g)
            p(x,z,.031,.519,.38,.012,self.oil)
            for sign in (-1,1):
                p(x+.26*sign,z,.024,.016,.39,.069,s)
                p(x,z+.19*sign,.024,.53,.016,.069,s)
        for j in range(26):
            x,z=self.rng.choice([(1.6,2.45),(-1.52,-2.1),(.41,3.82)])
            x+=self.rng.uniform(-.51,.51)
            z+=self.rng.uniform(-.44,.44)
            pipe((x,z,.011),(x+.096,z+.064,.011),.009,s)
            pipe((x,z,.002),(x,z,.02),.023,g)

    def model(self,name,x,z,h):
        bpy.ops.import_scene.gltf(filepath=self.library+"/"+name+".glb")
        for ob in bpy.context.selected_objects:
            if not ob.parent:
                ob.location+=Vector(loc(x,z,h))
            if ob.type=="MESH":
                ob.data.materials.clear()
                ob.data.materials.append(self.y if "block" in ob.name else self.s)
                ob.modifiers.new("Edge","BEVEL").width=.006

    def engine(self,w,t,d):
        p,b,g,s,c=self.p,self.b,self.g,self.s,self.c
        for x in (-.42,.42):
            p(x,0,0,.17,d,.126,c)
            p(x,0,.126,.203,d,.156,g)
            for h in (.132,.262):
                p(x,0,h,.226,d,.021,s)
        p(0,0,.281,1.02,d,.078,g)
        p(0,0,.364,.63,2.19,.47,b,.054)
        for sign in (-1,1):
            self.model("carrier",0,sign*1.035,.787)
            for f,r,th,m in [(1.07,.382,.068,g),(1.14,.337,.021,s),(1.16,.301,.033,b),(1.2,.229,.05,g),(1.25,.186,.025,s),(1.28,.116,.048,g),(1.33,.081,.008,b)]:
                pipe((0,sign*f,.711),(0,sign*(f+th),.711),r,m)
            for i in range(16):
                a=tau*i/16
                for r,f in [(.273,1.195),(.15,1.31)]:
                    x,h=r*cos(a),.711+r*sin(a)
                    pipe((x,sign*(f-.04),h),(x,sign*(f+.01),h),.016,s)
            for x in (-.211,.211):
                for f,r,m in [(1.09,.113,g),(1.12,.089,s),(1.15,.065,b)]:
                    pipe((x,sign*(f-.035),1.09),(x,sign*f,1.09),r,m)
            for j in range(6):
                z=-.793+j*.316
                x=.23*sign
                pipe((x,z,.62),(x*1.27,z,1.15),.146,g)
                for i in range(6):
                    h=.795+i*.047
                    pipe((x*1.17,z,h),(x*1.17,z,h+.016),.153,s if i%3==0 else b)
                p(x,z,1.115,.388,.292,.112,s,.032)
                pipe((x,z,1.22),(x,z,1.255),.081,g)
                pipe((x,z,1.253),(x,z,1.257),.062,b)
                for k in (-1,1):
                    pipe((x+.123*k,z,1.22),(x+.123*k,z,1.248),.019,b)
                route([(sign*.43,z,.89),(sign*.492,z,.954),(sign*.47,z,1.208),(sign*.25,z,1.251)],.014,c)
            for j in range(3):
                x,h=sign*(.419+j*.033),.51+j*.089
                route([(x,-.96,h+.17),(x,-.85,h),(x,.75,h),(x,.84,h+.1),(x,.84,1.168)],.028,c if j==1 else s)
                for z in (-.68,.52):
                    pipe((x,z,h),(x,z+.039,h),.042,b)
            for z in (-.56,.551):
                panel=p(sign*.56,z,.055,.06,.499,.55,s,.012)
                panel.data.transform(Matrix.Translation(loc(-sign*.56,-z,-.055)))
                panel.location=loc(sign*.64,z,.055)
                panel.rotation_euler.y=-sign*.19
                for dz in (-.19,.19):
                    pipe((sign*.54,z+dz,.51),(sign*.60,z+dz,.51),.019,g)
        # Hanging manifold on a two-leg chain sling.
        for j in range(5):
            route([(.53+.036*sin(i*.37+j),-.83+i*.087,.89+.12*sin(i*.46+j*.7)) for i in range(20)],.009,c if j==0 else b)
        for j in range(3):
            u=.42+j*.061
            route([(u,-1.02,1.09),(u,-1.09,1.1),(u,-1.14,.73),(u,-1.14,.39)],.012,b)
        for sign in (-1,1):
            p(0,sign*1.14,3.19,.176,.09,.26,g)
        p(0,0,3.045,.111,d+.45,.207,self.y)
        for h in (3.04,3.23):
            p(0,0,h,.244,d+.45,.028,self.y)
        sling=len(self.sc.objects)
        self.model("hoist",0,0,2.335)
        for sign in (-1,1):
            for i in range(13):
                k=i/12
                bpy.ops.mesh.primitive_torus_add(major_radius=.022,minor_radius=.005,major_segments=12,minor_segments=5,location=loc(0,sign*k*.492,2.116-.436*k))
                ob=bpy.context.object
                ob.rotation_euler=(.73*sign,0,0) if i%2 else (pi/2,.84*sign,pi/2)
                ob.scale.y=1.84
                ob.data.materials.append(g)
            pipe((0,sign*.061,2.58),(0,sign*.061,3.07),.016,g)
        pipe((0,-.66,1.633),(0,.66,1.633),.082,s)
        pipe((0,-.679,1.633),(0,-.66,1.633),.111,g)
        pipe((0,-.681,1.633),(0,-.68,1.633),.067,b)
        for j in range(6):
            z=-.504+j*.2
            route([(.14*sin(i*pi/12),z,1.49+.14*cos(i*pi/12)) for i in range(7)],.064,s)
            pipe((.14,z,1.45),(.14,z,1.496),.066,s)
            pipe((.14,z,1.438),(.14,z,1.464),.091,g)

        self.group(sling,0,-.325,0,"Sling")

    def trolley(self,w,t,d):
        p,b,g,s=self.p,self.b,self.g,self.s
        for sign in (-1,1):
            for side in (-1,1):
                x,z=sign*(w/2-.064),side*(d/2-.048)
                p(x,z,.101,.034,.034,t-.112,s)
                pipe((x,z-.033,.078),(x,z+.033,.078),.078,b)
                pipe((x,z-.037,.078),(x,z+.037,.078),.034,s)
        for h in (.155,t-.079):
            p(0,0,h,w,d,.039,g)
            for sign in (-1,1):
                p(0,sign*d/2,h,w,.023,.082,s)
                p(sign*w/2,0,h,.024,d,.082,s)
        for j in range(3):
            x=(j-1)*.321
            p(x,0,.197,.297,.391,.181,b,.019)
            p(x,0,.36,.304,.413,.041,g)
            p(x,-.207,.318,.08,.019,.053,self.c)
        for j in range(2):
            x=-.318+j*.336
            p(x,.04,t-.032,.307,.33,.041,b)
            p(x,.208,t,.314,.03,.151,g)
            for i in range(5):
                for k in range(4):
                    u,v=x-.12+i*.059,-.079+k*.062
                    pipe((u,v,t),(u,v,t+.027+k*.008),.018,s)
                    pipe((u,v,t+.027+k*.008),(u,v,t+.029+k*.008),.012,b)
        for side in (-1,1):
            route([(side*.48,-.235,t-.04),(side*.63,-.235,t+.06),(side*.63,.235,t+.06),(side*.48,.235,t-.04)],.017,s)
        for j in range(3):
            a=.21+j*.038
            route([(a,-.12,t+.03),(a,-.31,t+.014),(a-.029,-.355,t-.24),(a,-.35,t-.37)],.009,b)
        p(.303,0,t-.03,.144,.123,.233,self.y)
        p(.303,-.064,t+.051,.119,.012,.12,b)
        p(.303,-.072,t+.106,.107,.005,.046,s)
        rag=mat("Oil rag",(.174,.138,.087),.83,0,0,.002)
        verts,faces=[],[]
        for j in range(21):
            for i in range(13):
                k=len(verts)
                u=-.27+i*.015
                v=-.095-min(j,9)*.022+.009*sin(i*1.6)
                h=t+.089-max(j-9,0)*.023+.015*sin(i*1.51+j*.17)
                verts.append(loc(u,v,h))
                if i and j:
                    faces.append((k-14,k-13,k,k-1))
        make("Grease cloth",verts,faces,rag,0).modifiers.new("Hem","SOLIDIFY").thickness=.004
        for j in range(3):
            route([(.492+j*.019,-.046+.142*cos(i*pi/12),t-.22+.225*sin(i*pi/12)) for i in range(25)],.011,b)

    def bench(self,w,t,d):
        p,b,g,s=self.p,self.b,self.g,self.s
        for x in (-1.916,1.916):
            p(x,0,.046,.908,d-.04,1.77,g,.018)
            self.plate(x,d/2,1.05,.86,1.48,(57,285,175,507) if x<0 else (357,289,428,455))
            for u in (-.442,.442):
                p(x+u,d/2,.067,.028,.032,1.78,s)
            for j in range(3):
                p(x,0,1.82+j*.066,.65,.436,.06,b)
        p(0,0,.864,2.98,d,.076,s)
        p(0,-.282,.94,2.91,.094,.891,g)
        self.plate(0,-.23,1.39,2.86,.846,(174,304,352,393))
        for x in (-1.101,1.101):
            p(x,0,0,.651,d-.024,.86,g)
            for i in range(5):
                h=.076+i*.151
                f=.345+(.15 if i==3 and x<0 else 0)
                p(x,f-.134,h,.612,.278,.141,s)
                p(x,f+.019,h+.093,.482,.034,.018,b)
        for j in range(7):
            x=-.82+j*.17
            pipe((x,-.16,1.23),(x,-.16,1.54),.013,s)
            pipe((x,-.176,1.51),(x,-.14,1.51),.04,g)
            pipe((x,-.182,1.51),(x,-.177,1.51),.023,b)
        for j in range(9):
            x=self.rng.uniform(-1.3,1.3)
            pipe((x,.056,.941),(x,.056,1.1),.044,g if j%2 else self.c)
            pipe((x,.056,1.1),(x,.056,1.132),.026,b)

    def equipment(self,w,t,d):
        p,b,g,s=self.p,self.b,self.g,self.s
        for sign in (-1,1):
            x=sign*w*.245
            p(x,0,.048,w*.482,d,t-.05,g,.02)
            self.plate(x,d/2+.002,t*.5,w*.45,t*.842,(62,323,167,503))
            for j in range(6):
                p(x,d/2+.015,.136+t*j*.134,w*.39,.026,.015,s)
            p(x,0,t,w*.368,.29,.12,b)
            p(x,.15,t+.04,w*.21,.014,.02,self.y)

    def jack(self,w,t,d):
        p,b,g,s=self.p,self.b,self.g,self.s
        # Floor jack left beside the repair lane.
        for u in (-.09,.09):
            p(u,.13,.04,.031,.61,.087,g)
            for z in (-.12,.35):
                pipe((u-.03,z,.046),(u+.03,z,.046),.045,b)
        p(0,.15,.083,.167,.41,.067,s)
        pipe((0,-.1,.11),(.06,-.33,.83),.016,g)
        pipe((.06,-.33,.83),(.077,-.39,1.02),.023,b)

    def furnish(self,prop):
        name=prop["name"]
        fn={"jack":self.jack,"compressor":self.engine,"cart":self.trolley,"racks":self.bench,
            "welder":self.equipment,"gauges":self.equipment}.get(name)
        if not fn:
            return False
        x,h,z=prop["pos"]
        w,t,d=prop["size"]
        angle=radians(prop.get("rot",0))
        if name in ("welder","gauges"):
            w,d=d,w
            angle=pi/2 if x<0 else -pi/2
        if name=="racks":
            angle=pi
        start=len(self.sc.objects)
        fn(w,t,d)
        self.group(start,x,z,angle,name)
        for ob in list(self.sc.objects)[start:]:
            ob.location.z+=h
        return True

