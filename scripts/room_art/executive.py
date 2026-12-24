"""B4 director's suite. Reference coordinates use the supplied 1344 x 756 plates."""
import bpy
from mathutils import Matrix
import random
from math import pi, radians, sin, cos
from materials import incidents
from geometry import mat, pipe, make, loc
from orison import insignia


class Suite:
    def __init__(self, sc, part, group, image, label, black, steel):
        self.sc, self.p, self.group, self.label = sc, part, group, label
        self.black, self.steel = black, steel
        self.gold = mat("Brushed champagne", (.49,.292,.132), .34,.82,.0,.001)
        self.cream = mat("Vellum", (.69,.59,.42),.72)
        self.print_ink = mat("Orison letterpress", (.81,.8,.71),.58,0,.43)
        self.print_stock = mat("Orison navy", (.016,.026,.037),.55)
        self.light = mat("Dead diffuser", (.067,.062,.054),.57)
        self.hide = mat("Cigar leather", (.058,.034,.027),.46,0,0,.002)
        self.rng = random.Random(920)
        self.plates = [image("executive"),image("breach")]
        self.woods = []
        for i in range(6):
            m = mat("American walnut", (.15,.06,.025),.46)
            nt = m.node_tree
            n = nt.nodes.new
            link = nt.links.new
            bs = next(a for a in nt.nodes if a.type=="BSDF_PRINCIPLED")
            tex = n("ShaderNodeTexNoise")
            vec = n("ShaderNodeVectorMath")
            vec.operation = "MULTIPLY"
            vec.inputs[1].default_value = (28,28,2) if i<3 else (1.3,25,17)
            link(n("ShaderNodeTexCoord").outputs["Object"],vec.inputs[0])
            link(vec.outputs[0],tex.inputs[0])
            tex.inputs["Scale"].default_value = 1.65
            tex.inputs["Detail"].default_value = 5
            ramp = n("ShaderNodeValToRGB")
            for k, rgb in enumerate([(.006,.004,.003),(.111,.078,.062)]):
                el = ramp.color_ramp.elements[k]
                el.position = .23+.54*k
                el.color = (*(v*(.67+.15*(i%3)) for v in rgb),1)
            link(tex.outputs[0],ramp.inputs[0])
            link(ramp.outputs[0],bs.inputs["Base Color"])
            bump=n("ShaderNodeBump")
            bump.inputs["Distance"].default_value=.0008
            link(tex.outputs[0],bump.inputs["Height"])
            link(bump.outputs[0],bs.inputs["Normal"])
            rough=n("ShaderNodeMath")
            rough.operation="MULTIPLY_ADD"
            rough.inputs[1].default_value=.27
            rough.inputs[2].default_value=.30
            link(tex.outputs[0],rough.inputs[0])
            link(rough.outputs[0],bs.inputs["Roughness"])
            self.woods.append(m)
        stains=image("outbreak")
        for m in self.woods:
            incidents(m,[
                ("spill","floor",-.31,0,-.81,2.1,1.22,22,.98),
                ("pool","floor",-.89,0,-1.15,.88,.68,9,.95),
                ("gouge","north",-.92,1.47,-2.98,.43,.69,22,.99),
                ("spray","north",-1.56,1.23,-2.98,1.51,1.25,8,.95),
                ("spray","south",-1.41,1.1,2.98,.95,.77,-14,.95),
                ("pool","floor",-2.24,0,-2.29,1.42,.84,30,.97),
                ("spill","floor",-3.61,0,.24,1.11,2.34,11,.95),
                ("spray","floor",-1.42,.75,-.91,.73,.96,31,.91),
                ("spray","floor",-2.23,0,-2.05,.86,1.14,35,.83),
                ("gouge","south",-2.35,1.05,2.99,.64,.54,19,.98),
                ("print","east",3.96,1.24,-1.45,.33,.41,-17,.94),
                ("spray","east",-.97,.51,-1.07,.71,.72,6,.87)
            ],stains)

    def picture(self,name,x,z,y,w,h,uv,gain=0,damaged=False):
        m=mat(name,(.1,.1,.1),.38,.08,gain)
        nt=m.node_tree
        t=nt.nodes.new("ShaderNodeTexImage")
        t.image=self.plates[int(damaged)]
        bs=next(a for a in nt.nodes if a.type=="BSDF_PRINCIPLED")
        for key in ["Base Color","Emission Color"]:
            nt.links.new(t.outputs[0],bs.inputs[key])
        ob=make(name,[loc(x+i*w/2,z,y+j*h/2) for i,j in [(-1,-1),(1,-1),(1,1),(-1,1)]],[(0,1,2,3)],m,0)
        layer=ob.data.uv_layers.new()
        for i,(u,v) in enumerate(uv):
            layer.data[i].uv=(u/1344,1-v/756)

    def wall(self,tag,L,H):
        p=self.p
        west=tag=="West"
        p(0,-.055,0,L,.09,H,self.black)
        for i in range(round(L)):
            x=i-L/2+.5
            for y,h in [(0,.78),(.79,1.66),(2.46,H-2.46)]:
                p(x,0,y,.994,.034,h,self.rng.choice(self.woods[:3]))
        for y,h,m in [(0,.117,self.woods[0]),(.781,.008,self.gold),(2.45,.009,self.gold),(H-.11,.11,self.woods[0]),(H-.12,.009,self.gold)]:
            p(0,.026,y,L,.048,h,m)
        if west:
            p(0,.058,.8,4.38,.088,1.94,self.black)
            self.picture("Central atrium",0,.104,1.77,4.22,1.78,[(878,374),(1341,366),(1341,96),(878,175)],1.15,True)
            for x in (-2.13,2.13):
                p(x,.116,.84,.042,.06,1.86,self.steel)
            for y in (.831,2.665):
                p(0,.115,y,4.28,.05,.037,self.steel)
            for j in range(5):
                u=1.44+.066*j
                p(u,.127,.845,.061,.17,.22+.02*(j%3),self.woods[j])
                p(u,.215,.96,.045,.004,.072,self.cream)
            p(0,.115,.785,4.45,.225,.057,self.woods[5])
            # Fracture confined to one corner of the safety pane.
            frost=mat("Broken laminate",(.41,.6,.7),.2,.35,.4)
            for x,y in [(-1.75,2.66),(-1.18,2.36),(-1.76,1.29),(-2.11,2.3),(-1.48,1.78)]:
                a=(-1.89,.113,2.26)
                for j in range(1,6):
                    b=(-1.89+(x+1.89)*j/5+self.rng.uniform(-.026,.026),.113,2.26+(y-2.26)*j/5)
                    pipe(a,b,.003,frost)
                    a=b
        prints=[[(145,370),(250,369),(250,229),(145,221)],[(300,368),(389,366),(389,240),(300,231)],[(670,363),(727,357),(727,237),(670,244)]]
        for j,x in ([(0,1.49),(1,2.35)] if tag=="South" else [(2,-2.61),(0,1.95),(1,-.73)] if tag=="North" else []):
            first=len(self.sc.objects)
            p(x,.045,1.16,.679,.05,.994,self.black)
            p(x,.072,1.19,.624,.012,.93,self.cream)
            self.picture("Orison",x,.081,1.656,.578,.875,prints[j],.49,True)
            # Cover the stock illustration's badges without modifying the source.
            if j==1:
                p(x,.083,1.887,.196,.003,.137,self.print_stock,0)
                insignia(x,.087,1.955,.177,self.print_ink)
            else:
                y=1.968 if j==0 else 1.315
                p(x,.083,y-.068,.577,.003,.136,self.print_stock,0)
                insignia(x-.183,.087,y,.173,self.print_ink)
                self.label(x+.089,.086,y,"ORISON" if j==0 else "ORISON CORP",.066 if j==0 else .048,self.print_ink)
            if j==1:

                pivot=Matrix.Translation(loc(x,0,2.1))
                for ob in list(self.sc.objects)[first:]:
                    ob.matrix_world=pivot @ Matrix.Rotation(.154,4,"Y") @ pivot.inverted() @ ob.matrix_basis
        if tag=="North":
            self.warning()
        if tag in ("South","East"):
            for x in ([-1.85] if tag=="South" else [-1.77,1.77]):
                p(x,.06,1.4,.155,.077,.32,self.gold)
                pipe((x,.1,1.52),(x,.23,1.52),.019,self.gold)
                # Empty shade cage, loose lead and smashed bulb socket.
                pipe((x,.22,1.51),(x,.22,1.6),.04,self.black)
                def ring(angle):
                    return (x+.136*cos(angle),.22+.136*sin(angle),1.69+.045*cos(angle))
                for j in range(10):
                    a=j*pi/5
                    if j not in (2,3):
                        pipe(ring(a),ring(a+pi/5),.005,self.gold)
                    if j%2==0:
                        pipe((x,.22,1.55),ring(a),.004,self.gold)
                pipe((x,.22,1.54),(x-.044,.24,1.36),.006,self.black)
                pipe((x-.044,.24,1.36),(x+.014,.21,1.27),.005,self.black)

    def warning(self):
        # Finger paths on the north panelling. Pressure, slant and skips
        # vary separately on each pass, even on repeated letters.
        paths = {
            "N": ["09 12 10 69 70"],
            "O": ["40 11 03 06 18 39 68 76 72 60 30"],
            "E": ["70 10 09 69", "14 54"],
            "I": ["30 29"],
            "S": ["71 50 20 02 13 55 66 58 29 08"],
            "C": ["72 50 20 03 07 29 69 78"],
            "M": ["09 10 46 70 89"],
            "G": ["71 40 11 04 17 39 68 75 45"],
        }
        blood = mat("Clotted streak", (.398,.006,.003), .23,0,0,.0007)
        thin = mat("Fingertip transfer", (.19,.006,.003), .46)
        rng = random.Random(832)
        def swipe(points, radius, depth, finish):
            verts, faces = [], []
            for j,(x,y) in enumerate(points):
                ax,ay=points[max(0,j-1)]
                bx,by=points[min(len(points)-1,j+1)]
                r = radius * rng.uniform(.72,1.15) / max(.0001, ((bx-ax)**2+(by-ay)**2)**.5)
                for sign in (-1,1):
                    verts.append(loc(x+sign*r*(by-ay),depth,y-sign*r*(bx-ax)))
                if j:
                    i=2*j
                    faces.append((i-2,i-1,i+1,i))
            make("Wall smear",verts,faces,finish,0)

        for row,(line,x,base) in enumerate([("NO ONE IS",-.145,1.97),("COMING",-.085,1.63)]):
            for char in line:
                if char==" ":
                    x+=.061
                    continue
                w=rng.uniform(.126,.148) if row==0 else rng.uniform(.159,.196)
                h=rng.uniform(.184,.233) + row*.036
                slant=rng.uniform(-.015,.049)
                top=base+rng.uniform(-.032,.032)+x*.042
                for stroke in paths[char]:
                    pts=[]
                    for pair in stroke.split():
                        u,v=int(pair[0])/7,int(pair[1])/9
                        target=(x+w*u+slant*(1-v)+rng.uniform(-.009,.009),top-h*v+rng.uniform(-.01,.01))
                        if pts:
                            a,b=pts[-1]
                            for k in range(1,6):
                                pts.append((a+(target[0]-a)*k/6+rng.uniform(-.003,.003),
                                            b+(target[1]-b)*k/6+rng.uniform(-.003,.003)))
                        pts.append(target)
                    swipe(pts,.016,.021,blood)
                    swipe([(a-.012,b-.005) for a,b in pts[1:]],.004,.020,thin)
                    if rng.random()<.58:
                        a,b=min(pts,key=lambda v:v[1])
                        length=rng.uniform(.031,.158)
                        swipe([(a+rng.uniform(-.001,.001),b-length*k/8) for k in range(9)],.0024,.019,thin)
                        pipe((a,.02,b-length),(a,.021,b-length),.004,blood)
                x+=w+.036 if char!="I" else .082

    def deck(self,cx,cz,X,Z,H):
        p=self.p
        p(cx,cz,-.09,X*2,Z*2,.056,self.black)
        for j in range(32):
            for i in range(9):
                x=cx-X+i+j%3/3
                a,b=max(cx-X,x-1),min(cx+X,x)
                if b-a>.01:
                    p((a+b)/2,cz-Z+(j+.5)*Z/16,-.042,b-a-.002,Z/16-.001,.042,self.rng.choice(self.woods[3:]),.001)
        plaster=mat("Plaster",(.25,.234,.21),.86,0,0,.003)
        p(cx,cz,H,2*X,2*Z,.07,plaster)
        for side in (-1,1):
            for y,w,m in [(H-.096,.124,self.woods[3]),(H-.043,.039,self.light)]:
                p(cx,cz+side*(Z-1),y,2*X-1.9,w,.043,m)
                p(cx+side*(X-1),cz,y,w,2*Z-2,.043,m)
            for x in (-2.5,0,2.5):
                pipe((x,side*2.39,H-.027),(x,side*2.39,H),.081,self.gold)
                pipe((x,side*2.39,H-.03),(x,side*2.39,H-.027),.063,self.light)
        for j in range(3):
            a=(-3.5,2,H)
            for i in range(1,15):
                f=i/14
                b=(-3.5+f*(1.21+j*.2),2+.22*sin(f*6+j),H-(.26+j*.064)*sin(pi*f))
                pipe(a,b,.009,self.black)
                a=b


        # Broken plaster beside the pulled lighting loom and its fall line.
        rng=random.Random(437)
        glass=mat("Glass edge",(.39,.49,.5),.13,.64,.18)
        for i in range(21):
            x=-2.56+rng.gauss(0,.27)
            z=1.84+rng.gauss(0,.17)
            r=rng.uniform(.06,.32)
            make("Plaster void",[loc(x+r*cos(k),z+.53*r*sin(k),H-.004-i*.0005) for k in (0,1.4,2.7,4.2,5.1)],[(4,3,2,1,0)],self.black if i%4 else self.woods[0],0)
        for i in range(5):
            a=(-2.2,1.85,H)
            for k in range(1,13):
                b=(-2.2+.09*sin(k*.41+i)+.052*i,1.8+.06*sin(k*.31),H-k*(.021+i*.004))
                pipe(a,b,.006 if i%2 else .011,self.black)
                a=b
        for i in range(109):
            broken=i<74
            x=-3.94+rng.random()**2*1.72 if broken else rng.gauss(-2.66,.35)
            z=rng.uniform(-1.66,1.05) if broken else rng.gauss(1.63,.32)
            h=.01 if z>1 and x>-3.1 else .002
            r=rng.uniform(.009,.089)
            a=rng.uniform(0,6.28)
            pts=[loc(x+r*cos(k+a),z+r*sin(k+a),h) for k in (0,2.7,3.55)]
            make("Safety glass" if broken else "Plaster",pts+[loc(x,z,h+.18*r)],[(0,1,3),(1,2,3),(2,0,3)],glass if broken else plaster,0)
        # Loose pages lead out of the pulled files. Vary their rotation and edges.
        for i in range(24):
            x,z=[(2.85,.13),(-.45,-1.03),(-.93,1.37)][i%3]
            x+=rng.uniform(-.53,.39)
            z+=rng.uniform(-.86,.8)
            start=len(self.sc.objects)
            h=.011+i*.0007
            p(0,0,h,.197,.278,.001,self.cream)
            for j in range(6):
                p(-.018,-.097+.014*j,h+.001,rng.uniform(.075,.134),.002,.0002,self.woods[0],0)
            self.group(start,x,z,rng.uniform(0,6.28),"Misfiled")
        for i in range(6):
            start=len(self.sc.objects)
            p(0,0,.003,.215,.282,.041,self.woods[i])
            p(0,0,.009,.21,.286,.029,self.cream)
            self.group(start,rng.uniform(2.22,3.1),-.94+i*.319,rng.uniform(-1.1,1.1),"Fallen folio")

    def furnish(self,prop):
        name=prop["name"]
        if name not in ("couch","shelf","desk","table"):
            return False
        start=len(self.sc.objects)
        x,_,z=prop["pos"]
        w,t,d=prop["size"]
        angle=radians(prop.get("rot",0))
        p,g,b,m=self.p,self.gold,self.black,self.woods
        if name=="shelf":
            w,d=d,w
            angle=-pi/2
            p(0,-d/2+.033,0,w,.055,t,m[0])
            for u in (-w/2+.03,-.35,.35,w/2-.03):
                p(u,0,0,.057,d,t,m[1])
                p(u,d/2,.05,.009,.006,t-.08,g)
            covers=[mat("Cloth",c,.69,0,0,.001) for c in [(.05,.074,.072),(.163,.029,.017),(.24,.124,.052),(.024,.043,.066),(.32,.276,.19),(.115,.118,.089)]]
            for j,h in enumerate([.067,.471,.85,1.245,1.63,2.01,t-.04]):
                p(0,0,h,w,d,.039,m[4])
                p(0,d/2,h+.009,w,.007,.008,g)
                if j==6: break
                for bay in range(3):
                    a=(bay-1)*.706
                    if j==2 and bay==1:
                        for k in range(3):
                            p(a-.272+k*.054,.048,h+.04,.048,.3,.237,covers[k])
                        continue
                    if j==0 or (bay,j)==(0,3):
                        if (bay,j) in ((0,3),(1,0)):
                            slide=.22 if j else .14
                            p(a,slide,h+.04,.61,.504,.023,m[0])
                            for sign in (-1,1):
                                p(a+sign*.29,slide,h+.06,.02,.5,.206,m[1])
                            for k in range(8):
                                p(a+.02*sin(k),slide+k*.022,h+.07,.482,.017,.19+.027*cos(k),self.cream)
                            p(a,slide+.25,h+.04,.621,.024,.268,m[1])
                            p(a,slide+.282,h+.182,.187,.041,.023,g)
                            continue
                        p(a,.04,h+.04,.62,.48,.278,m[0])
                        p(a,.29,h+.15,.168,.03,.044,g)
                        p(a,.307,h+.16,.118,.006,.023,self.cream)
                        continue
                    if (bay,j)==(1,4): continue
                    if (bay+j)%4==0:
                        for k in range(4):
                            u=a+self.rng.uniform(-.041,.041)
                            y=h+.041+.047*k
                            p(u,.08,y,.37,.31,.045,self.rng.choice(covers))
                            p(u,.236,y+.006,.34,.003,.032,self.cream)
                        continue
                    u=a-.303
                    for k in range(self.rng.randint(6,14)):
                        q=self.rng.uniform(.032,.077)
                        if u+q>a+.306:break
                        size=self.rng.uniform(.205,.298)
                        f=self.rng.uniform(.18,.265)
                        p(u+q/2,f-.122,h+.04,q,.244,size,self.rng.choice(covers),.005)
                        for y in (.072,size-.019,size-.049):
                            p(u+q/2,f+.001,h+y,q*.83,.004,.006,g,.001)
                        u+=q+.002
                    if u<a+.17:
                        ob=p(u+.06,.061,h+.052,.055,.249,.261,covers[1],.005)
                        # Rotate the leaning volume about its base.
                        ob.data.transform(Matrix.Translation((-u-.06,0,-h-.052)))
                        ob.location=loc(u+.06,.061,h+.052)
                        ob.rotation_euler.y=.31
        elif name=="desk":
            for y,th,edge,finish in [(t-.079,.079,0,m[4]),(t-.092,.013,.01,g),(t-.14,.048,.03,b),(t-.155,.015,.04,m[5])]:
                p(0,0,y,w-edge,d-edge,th,finish,.023)
            p(0,-.344,.095,w-.28,.069,t-.25,m[0])
            for side in (-1,1):
                u=side*(w/2-.32)
                p(u,0,0,.48,d-.18,.06,b)
                p(u,0,.06,.52,d-.117,t-.217,m[1],.017)
                for j in range(3):
                    y=.067+j*.173
                    f=.448+(.096 if j==2 and side<0 else 0)
                    p(u,f-.06,y,.495,.16,.164,m[4])
                    p(u,f+.034,y+.091,.182,.026,.014,g)
                p(u,-.447,.066,.5,.022,t-.226,m[2])
                p(u,-.46,.092,.441,.007,.006,g)
            p(0,.15,t,1.05,.516,.004,self.hide)
            for i in range(3):
                u=.352+i*.042
                pipe((u,-.28,t+.006),(u+.092,-.356,t+.006),.005,b)
                pipe((u+.092,-.356,t+.006),(u+.11,-.371,t+.006),.005,g)
            p(.67,-.34,t,.258,.169,.012,b)
            p(.67,-.34,t+.012,.239,.152,.003,self.steel)
            p(0,.13,t+.004,.446,.14,.012,b)
            for i in range(5):
                for j in range(14):
                    p((j-6.5)*.03,.08+i*.026,t+.016,.027,.023,.005,self.steel,.001)
            lamp_start=len(self.sc.objects)
            pipe((1,.26,t),(1,.26,t+.022),.093,b)
            for a,c in [((1,.26,t),(.99,.31,1.17)),((.99,.31,1.17),(.69,0,1.32))]:
                pipe(a,c,.013,b)
                pipe((c[0]-.028,*c[1:]),(c[0]+.028,*c[1:]),.018,g)
            for j in range(10):
                pipe((.69,0,1.32-j*.01),(.69,0,1.31-j*.01),.037+.007*j,b)
            pipe((.69,0,1.221),(.69,0,1.213),.091,self.light)
            for ob in list(self.sc.objects)[lamp_start:]:
                ob.scale.x=-1
            for i in range(3):
                pipe((.31+.019*i,.37,t),(.32+.028*i,.37,t+.163),.004,g)
            pipe((.335,.37,t),(.335,.37,t+.1),.049,self.hide)
            # Pulled visitor-side file drawer, tucked inside the desk footprint.
            p(-.91,-.522,.442,.452,.18,.142,m[4])
            p(-.91,-.54,.585,.428,.122,.003,b)
            p(-.91,-.625,.513,.176,.022,.021,g)
            p(-.91,-.455,.589,.423,.07,.009,b)
            for i in range(3):
                p(-.97+i*.016,-.543,.59+i*.003,.22,.07,.002,self.cream)
        elif name=="table":
            for u in (-.48,.48):
                for v in (-.46,.46):p(u*w,v*d,0,.022,.022,t,g)
            for h in (.09,t-.025):
                p(0,0,h,w,d,.02,b)
                p(0,d/2,h,w,.009,.021,g)
            for j in range(4):
                p(.25,0,.112+j*.033,.36,.25,.032,m[j])
            for u in (-.31,-.12):
                pipe((u,0,t),(u,0,t+.077),.046,g)
            for i in range(7):
                p(.32+i*.006,0,t+.003*i,.31,.225,.003,self.cream)
        else:
            leather=self.hide
            rug=mat("Woven flax",(.295,.223,.159),.93,0,0,.003)
            p(0,.61,.001,w+.19,2.09,.006,rug)
            for i in range(7):
                for sign in (-1,1):
                    a=-1.05+.35*i
                    pipe((a,1.56 if sign>0 else 1.21,.008),(a+.35,1.21 if sign>0 else 1.56,.008),.006,self.cream)
            for u in (-1,1):
                for offset in (0,.02):
                    p(u*(w/2+.033-offset),.61,.006,.009,2.01,.001,m[0])
                    p(0,.61+u*(.99-offset),.008,w+.09,.009,.001,m[0])
            p(0,0,.08,w,d,.225,leather,.056)
            p(0,-.31,.24,w-.12,.269,t-.24,leather,.1)
            for j in range(3):
                for k in range(10):
                    u=(k-4.5)*.164+(j%2)*.067
                    bpy.ops.mesh.primitive_uv_sphere_add(segments=16,ring_count=10,location=loc(u,-.19,.526+j*.128))
                    pad=bpy.context.object
                    pad.scale=(.109,.064,.092)
                    pad.data.materials.append(leather)
                    for face in pad.data.polygons: face.use_smooth=True
            for u in (-1,0,1):
                p(u*.578,.1 if u else .18,.277,.572,.643,.172,leather,.064)
                if u==0:
                    for k in range(3):
                        pipe((-.201+k*.053,.18,.45),(-.107+k*.068,.432,.45),.009,self.cream)
                if u:
                    p(u*(w/2-.11),.02,.205,.226,d,.48,leather,.099)
                    pipe((u*(w/2-.11),-.37,.627),(u*(w/2-.11),.45,.627),.114,leather)
                    ob=p(u*.642,-.056,.43,.38,.204,.365,m[4] if u==1 else leather,.091)
                    ob.rotation_euler.y=u*.18
            for j in range(3):
                for k in range(10):
                    u=(k-4.5)*.164+(j%2)*.067
                    h=.461+j*.128
                    pipe((u,-.19,h),(u,-.136,h),.014,g)
                    for sign in (-1,1):
                        pipe((u,-.175,h),(u+.066*sign,-.175,h+.064),.004,b)
        self.group(start,x,z,angle,name)
        return True

