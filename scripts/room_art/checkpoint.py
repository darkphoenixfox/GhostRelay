"""Orison B3 visitor inspection hall. Model coordinates (x, z, height), metres."""
from math import pi, tau, sin, cos, radians
from random import Random

import bpy
from mathutils import Matrix
from geometry import loc, pipe, mat, make, slab
from materials import incidents
from orison import insignia, strokes
from overhaul import Bay, route


class Checkpoint(Bay):
    def __init__(self, sc, spec, library, part, group, image, label, material, wall, steel, gun, black, bronze, yellow):
        self.sc, self.spec, self.p, self.group, self.label = sc, spec, part, group, label
        self.s,self.g,self.b,self.c,self.y = steel,gun,black,bronze,yellow
        self.rng = Random(186)
        self.sheet = image("checkpoint")
        stock = image("concrete")
        self.cast = material("Board cast",(0,0),(.635,.635,.582),(.58,.8),.005,.33,.06,stock)
        self.deckmat = material("Worn screed",(0,0),(1.09,1.09,.94),(.35,.61),.003,.24,.14,stock)
        self.olive = material("Field cases",(0,0),(.29,.309,.18),(.39,.66),.002,.86,.27,image("wall"))
        self.pale = material("Enamel",(0,0),(.92,.98,1),(.35,.55),.001,.56,.27,image("wall"))
        self.blood = mat("Congealed",(.038,.002,.001),.31,.1)
        self.red = mat("Lockdown",(1,.036,.012),.22,0,8)
        self.cyan = mat("Scan",(.19,.89,1),.2,0,3.2)
        self.tube = mat("Halide",(.84,.966,1),.23,0,6)
        self.ink = mat("Marking",(.52,.51,.423),.68)
        self.edge = mat("Glass fissure",(.45,.58,.61),.35,.2,.17)
        self.glass = mat("Ballistic laminate",(.075,.134,.138),.17,.23)
        nt=self.glass.node_tree
        out=next(n for n in nt.nodes if n.type=="OUTPUT_MATERIAL")
        mix=nt.nodes.new("ShaderNodeMixShader")
        mix.inputs[0].default_value=.105
        nt.links.new(nt.nodes.new("ShaderNodeBsdfTransparent").outputs[0],mix.inputs[1])
        nt.links.new(out.inputs[0].links[0].from_socket,mix.inputs[2])
        nt.links.new(mix.outputs[0],out.inputs[0])
        incidents(self.deckmat,[
            ("pool","floor",1.82,0,-2.94,1.45,.9,5,.95),
            ("spray","floor",1.19,0,-2.65,1.3,.73,22,.86),
            ("pool","floor",-1.27,0,3.24,1.25,1.13,0,.92),
            ("spill","floor",.95,0,1.69,2.38,1.68,27,1),
            ("spill","floor",-2.39,0,-.52,.88,1.47,20,.77)
        ],image("outbreak"))

    def plate(self,x,z,h,w,t,rect):
        super().plate(x,z,h,w,t,rect)
        nt=list(self.sc.objects)[-1].active_material.node_tree
        bs=next(n for n in nt.nodes if n.type=="BSDF_PRINCIPLED")
        nt.links.new(bs.inputs["Base Color"].links[0].from_socket,bs.inputs["Emission Color"])
        bs.inputs["Emission Strength"].default_value=1.35

    def wall(self,tag,L,H):
        p,g,b=self.p,self.g,self.b
        p(0,-.065,0,L,.104,H,b)
        n=round(L/1.49)
        for i in range(n):
            x=(i+.5)*L/n-L/2
            for y in (0,H/2):
                p(x,-.027,y,L/n-.006,.064,H/2-.006,self.cast)
                for u in (-.58,.58):
                    for h in (.28,2.8):
                        pipe((x+u,0,h+y),(x+u,.008,h+y),.012,g)
        p(0,.031,0,L,.062,.157,g)
        if tag in ("East","West"):
            for x in (-3.75,-1.25,1.25,3.75):
                p(x,.027,3.42,2.41,.039,2.28,g)
                p(x,.056,3.67,2.29,.032,1.91,b)
                p(x,.081,3.71,2.23,.019,1.83,self.glass)
                for dx in (-.59,0,.59):
                    p(x+dx,.094,3.69,.035,.038,1.89,self.s)
                for j in range(5):
                    p(x,.102,5.08+j*.092,2.24,.068,.035,g)
        if tag=="North":
            for x in (-2.32,3.83):
                p(x,.038,0,.82,.086,H,g)
                for h in (1.1,2.2,3.3,4.4,5.5):
                    p(x,.085,h,.804,.025,.02,b)
        if tag=="East":
            for u in (-3.82,-.28,3.84):
                p(u,.042,.86,.53,.098,.92,g)
                p(u,.095,.913,.46,.028,.816,self.s)
                for j in range(7):
                    p(u,.119,1.442+j*.032,.312,.023,.013,b)
                for k in range(3):
                    pipe((u-.086+.086*k,.078,1.775),(u-.086+.086*k,.078,3),.019,b)
            for j in range(5):
                pipe((-5.46,.126,.213+j*.044),(5.46,.126,.213+j*.044),.019,g)
        if tag=="South":
            p(-1.09,.048,1.41,2.76,.096,.89,g)
            p(-1.09,.109,1.445,2.66,.039,.81,b)
            self.label(-1.09,.139,1.973,"VISITOR    /    ENTRY",.19,self.ink)
            self.label(-1.09,.139,1.767,"SECURITY  SCREENING     > > >",.087,self.ink)
            for i in range(13):
                p(-2.3+i*.199,.136,1.516,.127,.013,.046,self.y)
            for x in (-3.82,-3.55,3.43,3.61):
                pipe((x,.081,0),(x,.081,H),.074,g)
                for j in range(6):
                    pipe((x,.081,j+.35),(x,.081,j+.394),.089,self.s)
            for x in (-1.88,1.77):
                p(x,.077,3.58,2.98,.12,.57,b)
                for j in range(7):
                    p(x,.142,3.61+j*.078,2.89,.058,.032,g)
        for j in range(4):
            h=6.1+.125*j
            pipe((-L/2,.12,h),(L/2,.12,h),.054,g)
        for j in range(4):
            x=self.rng.uniform(-L*.43,L*.43)
            self.hits(x,.009,self.rng.uniform(1,2.6),6)

    def hits(self,x,z,h,n):
        for i in range(n):
            u=x+self.rng.uniform(-.31,.31)
            y=h+self.rng.uniform(-.28,.28)
            r=self.rng.uniform(.012,.036)
            pipe((u,z,y),(u,z+.005,y),r*1.6,self.g)
            pipe((u,z+.005,y),(u,z+.008,y),r,self.b)

    def crack(self,x,z,h,r):
        rng=self.rng
        pipe((x,z,h),(x,z+.007,h),.03,self.b)
        for i in range(11):
            a=i*tau/11+rng.uniform(-.1,.1)
            pts=[(x,z,h)]
            for j in range(1,6):
                d=r*(j/5)**1.6*rng.uniform(.85,1.05)
                a+=rng.uniform(-.18,.18)
                pts.append((x+d*cos(a),z,h+d*sin(a)))
            route(pts,.0024,self.edge)
            u,v,y=pts[3]
            pipe((u,v,y),(u+.06*cos(a+.7),v,y+.06*sin(a+.7)),.0016,self.edge)

    def lamp(self,x,z,h,w):
        self.p(x,z,h,w,.37,.075,self.b)
        for i in (-1,1):
            self.p(x,z+i*.072,h-.018,w-.08,.093,.019,self.tube)
        for i in range(-4,5):
            self.p(x+i*w*.103,z,h-.031,.013,.342,.019,self.g)

    def gallery(self,w,t,d,sign):
        p,g,b,s=self.p,self.g,self.b,self.s
        p(0,0,0,w,d,t,self.cast)
        x=sign*(w/2-.045)
        p(x,0,-.112,.139,d,.226,g)
        for h in (-.12,.071,t+.017,t+.93):
            p(x,0,h,.167 if h<.2 else .072,d,.045,s)
        for i in range(9):
            z=d*((i+.5)/9-.5)
            p(x,z,t,.015,d/9-.02,.93,self.glass)
            p(x,z-d/18,t,.049,.043,.95,g)
            for y in (t+.16,t+.79):
                pipe((x-.05,z-d/18,y),(x+.05,z-d/18,y),.027,s)
            p(0,z,-.107,w,.077,.106,b)
            if i in (1,4,7):
                self.lamp(0,z,-.133,w*.77)
            if i in (2,6):
                start=len(self.sc.objects)
                self.crack(0,.016,0,.34)
                self.group(start,x,z,sign*pi/2,"Gallery fracture")
                for ob in list(self.sc.objects)[start:]:
                    ob.location.z+=t+.47
        for i in range(6):
            p(w*(i/6-.43),0,-.05,.072,d,.048,g)

    def pier(self,w,t,d,x):
        p,g,b=self.p,self.g,self.b
        p(0,0,0,w,d,t,self.cast)
        for k in (-1,1):
            p(k*(w/2-.016),0,0,.032,d+.024,t,g)
            p(0,k*(d/2+.011),0,w,.034,.23,g)
        for h in (0,2.96,6.53):
            p(0,0,h,w+.09,d+.08,.16,g)
        self.hits(.0,d/2+.001,1.55,13)
        side=1 if x<0 else -1
        u=side*w/2
        pipe((u,0,2.69),(u,0,t),.019,b)
        p(u,0,2.51,.13,.245,.31,g)
        pipe((u,0,2.66),(u+side*.13,0,2.66),.078,self.red)
        for k in (-1,1):
            v=k*(d/2+.033)
            p(0,v,2.49,.241,.077,.338,b,.021)
            p(0,v+k*.047,2.531,.191,.047,.237,g,.022)
            pipe((0,v,2.655),(0,v+k*.096,2.655),.081,self.red)
            for dx in (-.078,.078):
                pipe((dx,v+k*.091,2.54),(dx,v+k*.091,2.77),.006,self.s)
            for j in range(3):
                p(0,v+k*.097,2.592+j*.069,.17,.011,.008,g)
            pipe((0,v,2.813),(0,v,t),.013,g)
        start=len(self.sc.objects)
        p(0,0,-.19,.51,.15,.38,g)
        p(0,.081,-.15,.458,.026,.29,self.tube)
        for k in range(-4,5):
            p(k*.05,.101,-.15,.009,.014,.29,b)
        for ob in list(self.sc.objects)[start:]:
            ob.matrix_world=Matrix.Translation(loc(u*1.5,0,4.13)) @ Matrix.Rotation(side*1.11,4,'Z') @ Matrix.Rotation(.64,4,'X') @ ob.matrix_basis

    def deck(self,cx,cz,X,Z,H):
        p,g,b,s=self.p,self.g,self.b,self.s
        # Continue the slab beneath the west cutaway for low camera rays.
        p(-1,0,-.1,X*2+2,Z*2,.1,self.deckmat)
        for i in range(4):
            p(-X-.08-i*.114,0,.001,.071,Z*2,.01,g)
        p(0,0,H,X*2,Z*2,.1,self.cast)
        for x in (-2.69,0,3.84):
            p(x,0,H-.34,.28,2*Z,.34,g)
            p(x,0,H-.35,.41,2*Z,.056,b)
        for i in range(-2,3):
            z=i*2.15
            p(0,z,H-.28,X*2,.133,.28,g)
            p(0,z,H-.29,X*2,.26,.04,b)
            p(.65,z,H-.84,.93,2.15,.512,s)
            p(.65,z+.99,H-.87,.99,.064,.58,g)
            self.lamp(-3.51,z,H-.45,1.25)
            if i%2==0:
                self.lamp(2.56,z,H-.48,1.05)
        for x in (-1.78,1.78,3.14):
            for j in range(4):
                u=x+.101*j
                pipe((u,-Z,H-.514),(u,Z,H-.514),.045,s if j%2 else g)
            for j in range(58):
                p(x+.15,j*.194-Z,H-.586,.49,.038,.034,g)
            for dx in (-.072,.372):
                p(x+dx,0,H-.59,.028,Z*2,.151,g)
        for i in range(-3,4):
            p(0,i*1.44,.0001,X*2,.007,.001,b)
            p(i*1.44,0,.0001,.007,Z*2,.001,b)
        for x in (-1.85,2.21):
            for i in range(58):
                if self.rng.random()<.93:
                    p(x,5.45-.143*i,.0013,.087,.142,.001,self.ink)
        for i in range(19):
            p(-1.78+i*.215,2.98,.0015,.127,.073,.001,self.ink)
        for x,z,string in [(0,3.22,"R E S T R I C T E D    A R E A"),(0,3.46,"AUTHORIZED ONLY"),(-2.87,3.04,"VISITORS")]:
            ob=self.label(x,z,.004,string,.144,self.ink)
            ob.rotation_euler.x=0
        self.strewn()
        for i in range(171):
            x,z=self.rng.gauss(1.31,.77),self.rng.gauss(2.2,.72)
            a=self.rng.random()*tau
            pipe((x,z,.014),(x+.061*cos(a),z+.061*sin(a),.014),.012,self.c)
        for i in range(55):
            x,z=self.rng.choice([(2.61,-2.84),(-3.21,2.51),(3.48,2.75),(-.17,-2.87),(-2.87,4.14),(1.81,3.54)])
            ob=p(x+self.rng.uniform(-.73,.73),z+self.rng.uniform(-.64,.64),.003+i*.00025,.182,.239,.002,self.ink if i%4 else g)
            ob.rotation_euler.z=self.rng.random()*pi
        for i in range(26):
            route([(1.83-i*.012-.065*j+.34*sin(j*.316)+self.rng.uniform(-.022,.022),-3.1+j*.078,.002) for j in range(self.rng.randint(9,24))],self.rng.uniform(.002,.009),self.blood)

    def logo(self,w,t):
        # Raised black letters over an opal acrylic light box.
        p=self.p
        # Bake the sign's wall spill from the headband vector paths. This
        # preserves fine outlines even with a low Cycles sample count.
        import numpy as np
        panel=self.cast.copy()
        backing=p(0,-.038,-.85,w+.028,.08,t+1.81,panel)
        nt=panel.node_tree
        bs=next(n for n in nt.nodes if n.type=="BSDF_PRINCIPLED")
        uv=nt.nodes.new("ShaderNodeTexCoord")
        sep=nt.nodes.new("ShaderNodeSeparateXYZ")
        combine=nt.nodes.new("ShaderNodeCombineXYZ")
        nt.links.new(uv.outputs["Generated"],sep.inputs[0])
        for i,k in enumerate((0,2)):
            nt.links.new(sep.outputs[k],combine.inputs[i])
        glow=nt.nodes.new("ShaderNodeTexImage")
        res=384
        field=np.zeros((res,res,4),dtype=np.float32)
        yy,xx=np.mgrid[0:res,0:res]/(res-1)
        u=(xx-.5)*(w+.028)
        v=yy*(t+1.81)-.85
        dist=np.full(u.shape,100.)
        for _,path in strokes():
            for dx,dy in path:
                np.minimum(dist,(u-w*.701*dx)**2+(v-t*.68-w*.701*dy)**2,out=dist)
        radiance=3.8*np.exp(-dist/.018)+.66*np.exp(-dist/.127)
        radiance+=1.46*np.exp(-((v-t*.205)/.234)**2-(u/1.53)**12)
        field[:,:,:3]=radiance[:,:,None]*[.63,.88,1.]
        field[:,:,3]=1
        im=bpy.data.images.new("Reverse channel falloff",res,res,float_buffer=True)
        im.pixels.foreach_set(field.ravel())
        im.pack()
        glow.image=im
        nt.links.new(combine.outputs[0],glow.inputs[0])
        nt.links.new(glow.outputs[0],bs.inputs["Emission Color"])
        bs.inputs["Emission Strength"].default_value=1.0
        for side in (-1,1):
            self.hits(side*1.84,.005,1.29,11)
        face=mat("Powder coat",(.006,.009,.011),.82)
        insignia(0,.103,t*.68,w*.701,face)
        word=self.label(0,.103,t*.205,"ORISON",.728,face)
        word.scale.x=1.15
        word.data.extrude=.016
        word.data.offset=.006
        word.data.bevel_depth=.006

    def desk(self,w,t,d):
        p,s,g,b=self.p,self.s,self.g,self.b
        a,v=w/2,d/2
        # The side windows return along clipped corners. The middle sill drops
        # to counter height so bags can pass beneath the ballistic screen.
        def rim(inset):
            u=a-inset
            f=v-inset
            return [(-u,-f),(u,-f),(u,f-.59),(u-.64,f),(-u+.64,f),(-u,f-.59)]
        for y,th,m,e in [(0,.12,b,.094),(.105,t-.131,g,.041),(t-.087,.047,b,-.012),(t-.039,.041,s,-.048)]:
            slab("Reception",rim(e),y,th,m,b=.012)
        for k in (-1,1):
            x=k*(a-.106)
            u=k*(a-.708)
            p(k*(a-.982)/2+k*.47,v-.035,.137,a-.982,.031,t-.264,self.cast)
            p(k*.476,v-.002,.094,.036,.044,t-.122,b)
            outline=[(k*.45,v-.11),(k*.61,v-.11),(u,v-.11),(x,v-.71),(x,-v+.09)]
            for j,((x0,z0),(x1,z1)) in enumerate(zip(outline,outline[1:])):
                dy=.206 if j==0 else 0
                pts=[(x0,z0,t+.21-dy),(x1,z1,t+.21),(x1,z1,2.38),(x0,z0,2.38)]
                make("Safety screen",[loc(*pt) for pt in pts],[(0,1,2,3)],self.glass,0)
                for edge,rad,m in [(0,.045,s),(2,.024,b),(1,.023,g)]:
                    pipe(pts[edge],pts[(edge+1)%4],rad,m)
                if j:
                    pipe((x0,z0,t+.09),(x1,z1,t+.09),.12,g)
                    pipe((x0,z0,t+.192),(x1,z1,t+.192),.051,s)
                else:
                    pipe(pts[0],pts[3],.019,s)
                    pipe((x1,z1,t),(x1,z1,t+.21),.029,g)
            p(k*.226,v-.113,2.338,.452,.052,.059,b)
            p(k*(a-.09),-.28,t+.19,.033,.074,1.14,b)

        p(0,v-.109,t+.39,.902,.012,.934,self.glass)
        p(0,v-.112,t+.367,.937,.041,.045,g)
        p(0,v-.002,t,.945,.292,.034,s)
        p(0,v+.02,t+.031,.791,.194,.013,b)
        p(0,v-.024,.122,.86,.036,t-.26,self.cast)
        for side in (-1,1):
            for j in range(8):
                p(side*1.71,v-.016,.196+j*.026,.297,.017,.013,b)
            for i in range(4):
                p(side*1.72,.35+i*.055,t,.183,.043,.212+.017*i,g)
                p(side*1.72,.35+i*.055,t+.109,.189,.026,.057,self.ink)
            for i in range(3):
                pipe((side*.62,.674+i*.059,t),(side*.62,.674+i*.059,t+.103),.029,g)
        for x,y,r in [(-1.11,.86,.375),(-.78,.41,.186),(.928,1.016,.307),(1.19,.47,.243)]:
            self.crack(x,v-.094,t+y,r)
        for j,x in enumerate((-1.377,-.745,.724,1.385)):
            p(x,.2,t,.35,.21,.035,g)
            p(x,.22,t,.058,.045,.36,s)
            p(x,.24,t+.197,.608,.075,.39,b,.024)
            self.plate(x,.282,t+.39,.56,.342,[(809,428,833,442),(842,427,863,440),(1023,432,1047,448),(51,490,82,512)][j])
            p(x,.581,t,.542,.172,.028,b)
            for k in range(11):
                p(x+k*.042-.21,.581,t+.031,.033,.146,.006,g)
        for j in range(18):
            u=.18+self.rng.uniform(-.124,.124)
            y=self.rng.uniform(.072,.43)
            route([(u-.42,v-.095,t+.58+.65*u),(u-.02,v-.095,t+.74+.85*u),(u+.22,v-.095,t+.905+.78*u)],.0035,self.blood)
            pipe((u-.04,v-.097,t+.72+.89*u),(u-.04,v-.097,t+.74+.89*u-y*.8),.004,self.blood)
            p(u+.08,d/2+.011,t-y,.01,.006,y-.039,self.blood)
        for j in range(7):
            p(-.32,.42,t+j*.009,.268,.289,.007,self.ink).rotation_euler.z=self.rng.uniform(-.22,.22)

    def furnish(self,prop):
        name=prop["name"]
        x,h,z=prop["pos"]
        w,t,d=prop["size"]
        start=len(self.sc.objects)
        if name.startswith("gallery"):
            self.gallery(w,t,d,1 if x<0 else -1)
        elif name.startswith("pier"):
            self.pier(w,t,d,x)
        elif name=="banner":
            self.logo(w,t)
        elif name=="booth":
            self.desk(w,t,d)
        elif name.startswith("sandbags") or name=="reserve":
            self.bags(dict(prop,pos=[0,0,0]))
        else:
            if self.equipment_at(name,w,t,d) is False:
                return False
        self.group(start,x,z,radians(prop.get("rot",0)),name)
        for ob in list(self.sc.objects)[start:]:
            ob.location.z+=h
        return True

    def equipment_at(self,name,w,t,d):
        p,g,b,s=self.p,self.g,self.b,self.s
        start=len(self.sc.objects)
        if name.startswith("arch"):
            p(0,0,0,d,w,t,self.cast,.023)
            for k in (-1,1):
                p(k*.074,0,.125,.02,.28,2.073,g)
                for j in range(5):
                    p(k*.086,0,1.99+j*.028,.014,.241,.013,b)
                p(0,k*w/2,.016,.093,.027,t-.034,g)
                for h,y,m in [(.22,.69,self.cyan),(.94,.27,self.red),(1.24,.91,self.cyan)]:
                    p(0,k*(w/2+.018),h,.026,.014,y,m)
                for i in range(6):
                    p(k*.074,0,.24+i*.04,.009,.214,.015,b)
            p(0,0,0,d+.066,w+.105,.082,g)
        elif name.startswith("lintel"):
            p(0,0,0,d,w,t,s,.018)
            for k in (-1,1):
                p(0,k*.19,.012,d-.29,.028,t-.027,g)
                for j in range(3):
                    p(k*.33,.21,.048+j*.039,.172,.012,.014,self.red if k==1 else self.cyan)
            self.label(0,.211,.098,"GATE  0"+str(int(name[-1])+1),.072,self.ink)
        elif name=="divider":
            for k in (-1,0,1):
                u=k*(w/2-.121)
                for r,y,h,m in [(.127,0,.028,g),(.089,.028,.048,s),(.023,.042,t-.09,s),(.041,t-.118,t,b)]:
                    pipe((u,0,y),(u,0,h),r,m)
            p(0,0,t-.084,w-.244,.017,.065,b)
            for k in range(11):
                p((k-5)*.11,.013,t-.064,.061,.006,.012,self.ink)
            return
        elif name=="xray":
            p(0,0,0,d,.67,t,s,.035)
            p(0,0,t,.33,.23,.026,b)
            p(0,0,t,.051,.056,.152,g)
            p(0,0,t+.061,.459,.067,.318,b,.014)
            self.plate(0,.036,t+.221,.412,.267,(126,217,167,248))
            start_back=len(self.sc.objects)
            self.plate(0,.036,t+.221,.408,.264,(680,501,724,535))
            self.group(start_back,0,0,pi,"Baggage display")
            for k in (-1,1):
                p(k*.345,0,.157,.019,.555,.998,g)
                for j in range(11):
                    p(k*.363,0,.195+j*.031,.017,.42,.014,b)
            for k in (-1,1):
                p(0,k*.34,.032,d-.091,.023,t-.155,b)
                for j in range(11):
                    p((j-5)*.05,k*.364,.79,.048,.024,.441,g)
                for j,m in enumerate((self.red,self.y,self.cyan,g,g)):
                    pipe((j*.097-.2,k*.34,1.293),(j*.097-.2,k*.368,1.293),.022,m)
                for x in (-.287,.287):
                    p(x,k*.702,0,.037,.043,.74,s)
                    p(x,k*.702,0,.068,.071,.036,b)
                    p(x,0,.71,.041,w,.08,s)
            p(0,0,.69,.542,w,.088,b)
            p(0,.584,.79,.446,.317,.028,g)
            for i in range(9):
                z=-.37-i*.043
                pipe((-.266,z,.79),(.266,z,.79),.019,s)
            p(0,-.55,.811,.36,.25,.124,self.olive,.038)
            for x in (-.11,.11):
                p(x,-.55,.931,.035,.23,.012,b)
        elif name in ("gate_controls","terminal"):
            p(0,0,0,w,d,.065,g)
            p(0,0,.059,w*.77,d*.62,t-.245,s,.024)
            p(0,.315*d,.09,w*.62,.016,t-.33,g)
            for i in range(7):
                p(0,.34*d,.177+i*.029,w*.48,.023,.013,b)
            top=len(self.sc.objects)
            p(0,0,-.211,w,.122,.422,s,.024)
            p(0,.065,-.183,w-.057,.019,.37,b)
            self.plate(0,.078,.022,w-.084,.29,(680,501,724,535))
            for k in range(5):
                p(k*.054-.11,.083,-.154,.041,.018,.024,self.red if k==4 else self.s)
            for ob in list(self.sc.objects)[top:]:
                ob.matrix_world=Matrix.Translation(loc(0,0,t-.126)) @ Matrix.Rotation(-.827,4,'X') @ ob.matrix_basis
            if name=="gate_controls":return
        elif name=="freight":
            self.case(0,0,0,w,d,t)
            return
        elif name.startswith("cases"):
            self.case(0,0,.75,w*.79,d*.62,t-.75)
            for j in range(2):
                for k in (-1,1):
                    self.case(0,k*d*.25,j*.375,w,d*.48,.374)
            return
        elif name=="bodies":
            self.turret()
            return
        else:
            return False
        self.group(start,0,0,pi/2,name)

    def case(self,x,z,h,w,d,t):
        p,g,b=self.p,self.g,self.b
        p(x,z,h,w,d,t,self.olive,.027)
        p(x,z,h+t*.72,w+.008,d+.006,.021,b)
        p(x,z,h+t-.063,w+.009,d+.009,.064,self.olive,.011)
        for k in (-1,1):
            u=x+k*.31*w
            p(u,z,h,.048,d+.024,t+.007,g)
            p(u,z+d/2+.016,h+t*.55,.077,.022,.103,self.s)
            p(u,z+d/2+.029,h+t*.59,.051,.014,.066,b)
            p(x+k*w/2,z,h+.084,.029,d*.54,.131,g)
            pipe((x+k*(w/2+.021),z-.09,h+.168),(x+k*(w/2+.021),z+.09,h+.168),.021,b)
        self.label(x,z+d/2+.009,h+t*.43,"SEC 04  //  AP",w*.052,self.ink)

    def turret(self):
        p,g,b,s=self.p,self.g,self.b,self.s
        for a in (.43,2.38,4.52):
            x,z=.83*cos(a),.51*sin(a)
            pipe((x,z,.026),(x*.12,z*.12,.676),.054,g)
            pipe((x,z,.026),(x*.45,z*.45,.45),.039,s)
            pipe((x*.65,z*.65,.29),(0,0,.409),.022,g)
            pipe((x,z,0),(x,z,.042),.1,b)
            pipe((x,z,.041),(x,z,.071),.069,s)
        for h,r,t,m in [(.22,.067,.417,b),(.43,.109,.19,g),(.53,.19,.075,s),(.6,.21,.066,b),(.666,.189,.096,g),(.765,.13,.09,s)]:
            pipe((0,0,h),(0,0,h+t),r,m)
        for i in range(12):
            a=tau*i/12
            x,z=.181*cos(a),.181*sin(a)
            pipe((x,z,.599),(x,z,.702),.018,s)
        start=len(self.sc.objects)
        p(.137,0,.829,.657,.298,.249,b,.028)
        p(.081,0,1.08,.503,.21,.056,g)
        for k in (-1,1):
            p(.02,k*.167,.734,.26,.061,.282,g,.032)
            pipe((0,k*.177,.883),(0,k*.23,.883),.114,s)
            pipe((0,k*.228,.883),(0,k*.249,.883),.083,b)
            for i in range(6):
                p(.196+i*.038,k*.156,.885,.018,.02,.133,s)
            route([(.32,k*.12,.84),(.44,k*.29,.61),(.27,k*.36,.38),(.08,k*.25,.44),(0,k*.11,.69)],.017,b)
        for x,u,r,m in [(-.1,-.54,.103,g),(-.21,-.29,.129,b),(-.5,-.59,.117,s),(-.58,-1.01,.058,b),(-.951,-1.085,.087,g),(-1.086,-1.09,.053,b)]:
            pipe((x,0,.98),(u,0,.98),r,m)
        for i in range(9):
            x=-.622-.036*i
            pipe((x,0,.98),(x-.021,0,.98),.071,g)
            pipe((.177+i*.029,.117,1.05),(.201+i*.029,.23,1.076),.013,self.c)
        self.group(start,.143,0,-.36,"Turret")
        self.case(-.647,.11,0,.606,.408,.306)
        self.case(-.667,.148,.306,.552,.351,.208)
        self.case(.694,-.165,0,.548,.425,.323)
        self.case(.689,-.161,.324,.509,.39,.28)
        route([(.17,.13,.996),(.53,.33,.79),(.62,.324,.21),(.49,.39,.018),(.25,.567,.018),(.067,.454,.018)],.018,b)

    def strewn(self):
        p,g,b,s=self.p,self.g,self.b,self.s
        # The abandoned belt and two stanchions have fallen into the lane.
        for x,z,a in [(-1.83,-.27,1.31),(-1.91,1.031,.54),(2.72,3.54,-.58)]:
            start=len(self.sc.objects)
            pipe((0,0,.127),(.028,0,.127),.126,s)
            pipe((.012,0,.127),(.836,0,.043),.022,s)
            pipe((.762,0,.05),(.852,0,.041),.042,b)
            route([(.766,0,.046),(.61,.084,.013),(.29,.094,.014),(.14,.28,.013)],.013,b)
            self.group(start,x,z,a,"Queue")
        for x,z,a in [(1.885,2.648,.12),(-3.16,2.52,.87),(-.251,3.151,-.76),(3.68,4.91,.54)]:
            start=len(self.sc.objects)
            p(0,0,.012,.516,.314,.256,self.olive if a<0 else b,.104)
            p(.013,.127,.057,.382,.105,.147,self.olive,.048)
            for k in (-1,1):
                p(k*.185,.017,.024,.041,.327,.238,g,.017)
                p(k*.145,.178,.105,.053,.024,.057,s)
                p(k*.252,0,.045,.089,.235,.162,g,.033)
            route([(-.121,0,.227),(-.087,0,.314),(.077,0,.317),(.11,0,.22)],.017,b)
            self.group(start,x,z,a,"Luggage")
        for x,z,a in [(1.26,3.03,-.39),(2.99,-2.46,.58),(-3.78,1.19,-.1),(-2.01,-1.23,.7)]:
            start=len(self.sc.objects)
            p(0,0,.014,.39,.272,.048,b,.017)
            p(0,0,.059,.361,.251,.012,g)
            p(0,0,.072,.288,.215,.008,self.ink)
            for k in range(6):
                p(-.037,.019*k-.073,.081,.159,.004,.001,g)
            self.group(start,x,z,a,"Passes")
        for x,z,a in [(1.137,3.041,-.34),(-3.41,1.53,.39),(.49,-2.62,-.13)]:
            start=len(self.sc.objects)
            p(0,0,.006,.372,.23,.041,g,.012)
            p(0,0,.046,.346,.212,.004,b)
            for k in range(7):
                pipe((k*.044-.133,.049,.067),(k*.044-.133,-.052,.067),.016,self.c)
            p(0,-.243,.004,.37,.229,.024,self.olive)
            for k in (-1,1):
                p(k*.114,-.244,.027,.02,.218,.017,g)
            self.group(start,x,z,a,"Speed loader")
        for i in range(128):
            x,z=self.rng.choice([(1.58,-2.93),(-2.27,1.51),(2.1,2.118),(-1.27,3.019),(1.83,3.69),(-2.39,4.22)])
            x+=self.rng.uniform(-.91,.91)
            z+=self.rng.uniform(-.74,.74)
            p(x,z,.009,.092,.057,.008,self.rng.choice([s,g,b,self.olive])).rotation_euler.z=self.rng.random()*tau
