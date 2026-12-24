"""East B4 chilled-water circuit. Bay materials continue through the service door."""
from math import pi, sin, cos, tau
from geometry import pipe, mat
from overhaul import Bay, route
from evacuation import coolant_return
from materials import incidents


class Utilities(Bay):
    def __init__(self, sc, spec, library, part, group, image, label, material, wall, steel, gun, black, bronze, yellow):
        super().__init__(sc,spec,library,part,group,image,label,material,wall,steel,gun,black,bronze,yellow)
        self.deckmat = material("Service slabs",(0,0),(.86,.95,.97),(.47,.68),.002,.28,.14,image("concrete"))
        incidents(self.deckmat,[("spill","floor",-.91,0,5.08,1.3,1.09,15,.88),
            ("spray","floor",.91,0,-6.22,1.32,.81,-16,.69)],image("outbreak"))
        self.teal=mat("Return enamel",(.028,.22,.21),.34,.53,bump=.001)
        self.red=mat("Isolation valve",(.42,.033,.014),.47,.36,bump=.001)
        self.alarm=mat("Fault lamp",(1,.028,.007),.21,0,7)
        self.dial=mat("Ivory dial",(.78,.74,.57),.47,.08)
        self.ink=mat("Faded stencil",(.62,.67,.61),.65,.03,.17)

    def wall(self,tag,L,H):
        p,s,g,b=self.p,self.s,self.g,self.b
        p(0,-.055,0,L,.09,H,b)
        n=round(L/1.53)
        for i in range(n):
            x=(i+.5)*L/n-L/2
            p(x,-.018,0,L/n-.005,.048,H,self.wallmat)
            for h in (.28,1.09,2.4):
                pipe((x-L/n/2+.061,.007,h),(x-L/n/2+.061,.014,h),.014,g)
        p(0,.01,0,L,.04,.109,g)
        for h,r,m in [(2.75,.121,g),(2.49,.07,s),(2.34,.042,self.teal)]:
            pipe((-L/2,.143,h),(L/2,.143,h),r,m)
            for i in range(n):
                u=(i+.31)*L/n-L/2
                pipe((u,.143,h),(u+.06,.143,h),r*1.22,s)
                pipe((u+.06,.143,h),(u+.079,.143,h),r*1.14,b)
        for j in range(3):
            h=2.23-j*.032
            route([(-L/2+i*L/(n*6),.046,h-.055*abs(sin(i*pi/6))) for i in range(n*6+1)],.014,b)
        if tag in ("North","South"):
            for side in (-1,1):
                for i in range(3):
                    x=side*(.98+i*.16)
                    pipe((x,.114,.05),(x,.114,2.53),.063,self.teal if i==1 else g)
                    for h in (.24,1.62,2.03):
                        pipe((x,.114,h),(x,.114,h+.058),.082,s)

    def valve(self,i):
        p,g,s,b=self.p,self.g,self.s,self.b
        for sign in (-1,1):
            x=sign*.23
            pipe((x,.103,.08),(x,.103,2.54),.081,self.teal if sign==1 else g)
            for h in (.29,.9,1.23,1.98):
                pipe((x,.103,h),(x,.103,h+.054),.109,s)
            pipe((x,.103,1.08),(x,.28,1.08),.048,self.c)
            route([(x+.15*cos(j*pi/16),.275,1.08+.15*sin(j*pi/16)) for j in range(33)],.018,self.red)
            for j in range(5):
                a=tau*j/5
                pipe((x,.275,1.08),(x+.144*cos(a),.275,1.08+.144*sin(a)),.009,self.red)
            h=1.56
            for z,r,m in [(.21,.117,b),(.23,.109,s),(.237,.092,self.dial)]:
                pipe((x,.102 if z==.21 else z-.021,h),(x,z,h),r,m)
            for j in range(13):
                a=j*.3927-.785
                pipe((x+.067*cos(a),.24,h+.067*sin(a)),(x+.086*cos(a),.24,h+.086*sin(a)),.003,b)
            pipe((x,.243,h),(x+sign*.046,.243,h+.048),.005,self.red)
        p(0,.21,1.79,.746,.028,.158,g)
        self.label(0,.229,1.87,"CHW   /   0"+str(i),.088,self.ink)

    def panel(self):
        p,s,g,b=self.p,self.s,self.g,self.b
        p(0,.079,.53,.83,.16,1.42,g,.024)
        for x in (-.201,.201):
            p(x,.17,.57,.39,.036,1.34,s)
            for j in range(6):
                p(x,.193,.69+j*.041,.284,.015,.022,b)
            p(x,.197,1.39,.269,.03,.24,b)
            for j in range(4):
                p(x-.093+j*.061,.22,1.42,.033,.024,.094,g)
                p(x-.093+j*.061,.221,1.56,.022,.018,.02,self.amber if j==2 else self.teal)
            p(x,.19,1.13,.098,.047,.034,b)
            for h in (0,1.92):
                pipe((x,.076,h),(x,.076,h+.56),.034,b)
        p(0,.196,1.71,.66,.013,.141,self.y)
        self.label(0,.205,1.78,"HIGH   VOLTAGE",.075,b)

    def deck(self,cx,cz,X,Z,H):
        p,b,g,s=self.p,self.b,self.g,self.s
        p(cx,cz,-.09,2*X,2*Z,.09,self.deckmat)
        p(cx,cz,H,2*X,2*Z,.1,g)
        for i in range(-10,11):
            p(0,i*1.16,.0001,2*X,.009,.001,b)
        for sign in (-1,1):
            x=sign*1.12
            p(x,0,.001,.19,2*Z,.001,b)
            for j in range(310):
                p(x,-12.32+j*.0796,.002,.175,.038,.003,g)
            for j in range(100):
                if self.rng.random()>.09:
                    p(sign*.95,-12.21+j*.246,.0012,.038,self.rng.uniform(.17,.246),.001,self.y)
            for z in (-11.6,-7.3,-2.8,1.8,6.45,9.43):
                x=sign*1.544
                p(x,z,.02,.102,.164,2.89,g)
                for h in (.21,1.83,2.13):
                    p(x-sign*.051,z,h,.046,.2,.08,s)
            for z1,z2 in [(-12.35,-.84),(.84,12.35)]:
                for h in (.17,.31):
                    pipe((sign*1.49,z1,h),(sign*1.49,z2,h),.048,g)
            for j in range(3):
                x=sign*(1.02+j*.137)
                pipe((x,-Z,2.887),(x,Z,2.887),.05,g if j else self.c)
        for i,(side,z) in enumerate([(1,-10.51),(-1,-5.85),(1,5.99),(-1,10.06),(-1,-8.55),(1,-3.35),(-1,2.98),(1,8.29)]):
            start=len(self.sc.objects)
            if i<4:
                self.valve(i+1)
            else:
                self.panel()
            self.group(start,side*1.594,z,-side*pi/2,"Utility station")
        for light in self.spec["lights"]:
            x,h,z=light["pos"]
            if h>2.3:
                p(x,z,2.848,1.34,.312,.149,b)
                for sign in (-1,1):
                    pipe((x-.581,z+.065*sign,2.812),(x+.581,z+.065*sign,2.812),.035,self.tube)
                    p(x+sign*.603,z,2.756,.073,.309,.115,g)
                for j in range(-5,6):
                    p(x+j*.1,z,2.756,.009,.313,.012,g)
            else:
                u=1.42 if x>0 else -1.42
                p(u*1.063,z,h-.185,.127,.225,.371,b)
                pipe((u,z,h-.106),(u,z,h+.106),.079,self.alarm if light["name"]!="shutter" else self.amber)
                for j in range(5):
                    a=h-.124+j*.058
                    pipe((u,z,a),(u,z,a+.013),.093,g)
                for j in range(8):
                    a=j*pi/4
                    v,w=u+.086*sin(a),z+.086*cos(a)
                    pipe((v,w,h-.116),(v,w,h+.121),.005,s)
        # A projecting sign is visible along the run, even at grazing angles.
        for side,z,title in [(-1,-.82,"GENERATOR"),(1,11.86,"SERVICE BAY")]:
            u=side*1.173
            p(u,z,1.871,.836,.106,.302,g)
            for dx in (-.288,.288):
                pipe((u+dx,z,2.14),(u+dx,z,2.98),.016,b)
            for a in (0,pi):
                start=len(self.sc.objects)
                p(0,.058,1.896,.794,.018,.249,b)
                p(0,.07,2.106,.74,.01,.018,self.amber)
                self.label(0,.071,2.003,title,.093,self.ink)
                self.group(start,u,z,a,"Plant wayfinding")
        for side,z in [(1,-8.12),(-1,8.29),(-1,-3.39)]:
            for k in range(4):
                route([(side*(1.49-.024*k),z-.94+j*.094,2.21-(.276+.085*k)*sin(pi*j/20))
                       for j in range(21)],.014,b)
            p(side*1.528,z-.94,1.857,.121,.27,.374,g)
            p(side*1.452,z-.94,1.94,.04,.173,.155,self.y)
        coolant_return(self.spec,s,g,b,self.c,self.rng)
        cart=next((pr for pr in self.spec["props"] if pr["name"]=="cart"),None)
        if cart:
            x,_,z=cart["pos"]
            route([(x+.39+.29*sin(i*.157),z-.24-i*.064,.019) for i in range(33)],.017,b)
            for j in range(4):
                v=z-.59-j*.164
                u=x+.34+self.rng.uniform(-.135,.19)
                pipe((u,v,.023),(u+.127,v+.095,.023),.012,s)
                pipe((u,v,.013),(u,v,.038),.031,s)
                pipe((u,v,.038),(u,v,.04),.019,b)
