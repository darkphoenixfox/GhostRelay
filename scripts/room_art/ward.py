"""Fittings for the Lazaret isolation ward, in editor metres."""
from math import cos, sin, pi
from geometry import pipe


def dress(sc, props, part, group, label, steel, gun, dark, sand, white, warm, cyan):
    def line(points, radius, material):
        for a,b in zip(points, points[1:]):
            pipe(a,b,radius,material)

    def monitor(x,z,h,scale,angle,live):
        start = len(sc.objects)
        def block(u,v,y,w,d,t,m,b=.004):
            part(u*scale,v*scale,h+y*scale,w*scale,d*scale,t*scale,m,b*scale)
        block(0,0,0,.345,.24,.046,gun)
        block(0,-.042,.044,.345,.285,.255,sand,.023)
        block(0,.1,.036,.4,.082,.29,white,.019)
        block(-.02,.143,.078,.31,.016,.218,gun,.008)
        block(-.02,.151,.09,.288,.012,.193,dark,.006)
        for i in range(6):
            block(.162,.143,.107+i*.028,.026,.008,.015,gun)
            block(-.132+i*.049,.143,.052,.034,.01,.009,steel)
        for side in (-1,1):
            for i in range(9):
                block(side*.173,-.145+i*.019,.188,.004,.009,.071,dark)
        if live:
            for j in range(2):
                line([((-.15+i*.009)*scale,.16*scale,h+(.148+.073*j+v*.011)*scale)
                      for i,v in enumerate([0,0,1,0,0,-1,3,-2,0,1,1,0,0,0,0,1,0,0,-1,3,-2,0,1,1,0])],.0017,cyan)
            label(.093*scale,.16*scale,h+.218*scale,"--",.028,cyan)
        group(start,x,z,angle,"Patient telemetry")

    for i in range(3):
        bed = props[f"bed_{i}"]
        x,_,z = bed["pos"]
        w,h,d = bed["size"]
        end = z+d*.484
        for sign in (-1,1):
            u = x+sign*w*.43
            line([(u,end,h-.13),(u,end,h+.236)] +
                 [(u-sign*.08*(1-cos(a*pi/12)),end,h+.236+.08*sin(a*pi/12))
                  for a in range(1,7)],.019,steel)
            pipe((u,end,h-.065),(u,end,h+.036),.03,gun)
        span=w*.43-.08
        pipe((x-span,end,h+.316),(x+span,end,h+.316),.019,steel)
        part(x,end,h+.043,w*.84,.034,.181,sand,.012)
        part(x,end+.019,h+.071,.24,.006,.12,gun)
        label(x,end+.024,h+.13,f"03  /  0{i+1}",.046,white)
        u=x+(.54 if i!=2 else -.54)
        pipe((u,-3.39,1.05),(u,-2.67,1.05),.022,steel)
        pipe((u,-2.67,1.05),(u,-2.67,1.13),.019,gun)
        monitor(u,-2.67,1.11,.94,.17 if i!=2 else -.17,False)
        line([(u,-2.77,1.19),(u+.08,-3,.96),(u+.09,-3.08,.87),
              (u+.06,-3.17,.92),(u,-3.32,1.32)],.008,dark)

    # Keep the pickup and trauma kit clear on either side of the tray.
    x,_,z=props["station"]["pos"]
    h=props["station"]["size"][1]+.006
    monitor(x-.79,z+.045,h,1.15,pi+.14,True)
    x+=.073
    z-=.146
    part(x,z,h,.445,.273,.012,steel)
    for sign in (-1,1):
        part(x+sign*.22,z,h,.009,.273,.039,steel)
        part(x,z+sign*.132,h,.445,.01,.039,steel)
    for k in range(3):
        v=z-.075+k*.072
        for side in (-1,1):
            line([(x-.144+.019*cos(a*pi/6),v+.017*side+.015*sin(a*pi/6),h+.018)
                  for a in range(13)],.003,steel)
            line([(x-.126,v+.017*side,h+.018),(x+.012,v,h+.021),
                  (x+.129,v-.007*side,h+.02)],.004,steel)
        pipe((x+.012,v,h+.021),(x+.012,v,h+.027),.008,gun)
    part(3.355,1.98,2.214,.124,.89,.142,gun,.018)
    part(3.281,1.98,2.236,.035,.78,.095,warm)
    for i in range(6):
        part(3.259,1.62+i*.144,2.222,.014,.009,.121,steel)
