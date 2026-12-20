"""Reusable scenic kits selected in the editor. Geometry is local to the prop."""
import math
import bpy
import build_room as room
from scenic import Set, palette, bedding


def dress(spec, plan):
    m = palette()
    if spec.get('services'):
        overhead(spec, m)
    for i, p in enumerate(spec['props']):
        kind = p.get('relief')
        if not kind:
            continue
        w, h, d = p['size']
        x, y, z = p['pos']
        yaw = math.radians(p.get('rot', 0))
        centre = room.b(p['pos'])
        s = Set(centre, yaw)
        b, rod = s.box, s.rod
        if kind in ('bunk','pipes','sandbags'):
            bpy.data.objects[p['name']].hide_render = True
        if kind == 'bunk':
            # Solid backing and two trays preserve occlusion even in reverse views.
            b(0,0,h*.5,w-.002,d-.002,h-.002,m.slate,.013)
            # Inset lower sleeping bay with a textile curtain, rail and reading lamp.
            for side in (-1,1):
                if h>1:
                    b(side*(w/2+.001),0,1.08,.009,d*.90,.78,m.dark)
                    for j in range(19):
                        v=(j-9)*d*.045
                        b(side*(w/2+.009),v,1.08,.024,d*.047,.76,m.sheet if j%2 else m.slate,.011)
                    rod((side*w/2,-d*.46,1.51),(side*w/2,d*.46,1.51),.019,m.steel)
                    b(side*(w/2+.016),d*.29,1.46,.015,.25,.016,m.ice)
            for u in (-1,1):
                for v in (-1,1):
                    b(u*(w/2-.035),v*(d/2-.035),h/2,.065,.065,h,m.steel,.012)
            for level in ([h] if h < 1 else [h*.38,h]):
                b(0,0,level-.14,w,d,.18,m.slate,.025)
                b(0,0,level-.056,w*.95,d*.98,.113,m.linen,.048)
                quilt = Set((0,0,level-.616),0)
                quilt.root.parent=s.root
                quilt.root.scale=(w,d/2,1)
                bedding(quilt,m,i%3)
                for side in (-1,1):
                    b(side*(w*.5-.01),0,level-.17,.048,d*.91,.1,m.enamel)
                    b(side*w*.5,0,level-.136,.036,d*.22,.009,m.cyan)
            if h>1:
                for j in range(5):
                    rod((-.29,-d/2,.25+j*.28),(.29,-d/2,.25+j*.28),.018,m.steel)
                for u in (-.29,.29):
                    rod((u,-d/2,0),(u,-d/2,h),.025,m.steel)
            continue
        if kind == 'sandbags':
            for j in range(7):
                count=5+j%2
                for a in range(count):
                    o=b((a+.5-count/2)*w/count,0,(j+.5)*h/7,w/count+.01,d-.015*(a%3),h/7+.025,m.sheet,.085)
                    o.rotation_euler.y=.036*math.sin(5*a+j)
            continue
        if kind == 'pipes':
            length, width=max(w,d),min(w,d)
            if d>w:
                s.root.rotation_euler.z+=math.pi/2
            r=min(width,h)*.234
            for j in (-1,1):
                v=j*width*.24
                rod((-length/2,v,h*.51),(length/2,v,h*.51),r,m.steel if j==1 else m.teal)
                for a in range(math.ceil(length/1.45)):
                    u=-length/2+.24+a*1.45
                    rod((u,v,h*.51),(u+.08,v,h*.51),r*1.16,m.amber if a%3==0 else m.slate)
                    b(u,v,h*.81,.046,width*.51,h*.38,m.slate)
            continue
        if kind == 'plant':
            # Keep the existing opaque planter, curl the dead fronds inside the corner.
            for j in range(13):
                a=j*2.4
                pt=(0,0,h*.53)
                for k in range(1,6):
                    end=(w*.091*k*math.cos(a),d*.091*k*math.sin(a),h*(.53+.42*math.sin(k*.46+j*.037)))
                    rod(pt,end,.018,m.amber if j%2 else m.teal)
                    pt=end
            continue
        if kind == 'elevator':
            face=Set(centre,yaw)
            for sign in (-1,1):
                fx = Set(centre,yaw if sign==1 else yaw+math.pi)
                for side in (-1,1):
                    fx.box(side*w*.212,-d*.5-.006,h*.46,w*.418,.026,h*.92,m.steel)
                    fx.box(side*w*.46,-d*.5-.018,h*.5,w*.08,.046,h,m.slate)
                    for j in range(3):
                        fx.box(side*w*.212,-d*.5-.023,.28+j*.047,w*.41,.008,.022,m.amber)
                fx.box(0,-d*.5-.015,h*.96,w*.85,.049,h*.085,m.dark)
                fx.stamp('L I F T',0,-d*.5-.042,h*.96,.094,m.ice)
            continue
        if kind == 'grille':
            for j in range(13):
                b((j-6)*w/13,0,-.013,.044,d,.039,m.slate)
            for j in (-1,1):
                b(0,j*d*.34,-.03,w,.058,.068,m.steel)
                b(0,j*d*.34,-.066,w*.7,.023,.009,m.ice)
            continue
        if kind in ('bench','console','lab','cart'):
            b(0,0,h-.031,w+.018,d+.018,.062,m.steel,.014)
            b(0,0,h-.079,w+.011,d+.011,.024,m.dark)
            if kind in ('lab','console'):
                limit=plan.headroom(spec['cameras'],(x,z),(.22,.11),y+h,.32)
                if limit>.075:
                    if kind=='lab':
                        b(0,0,h+.016,.434,.19,.032,m.slate)
                        for j in range(6):
                            u=(j-2.5)*.064
                            cap=h+min(limit-.019,.14+.032*(j%3))
                            rod((u,0,h+.03),(u,0,cap),.025,m.amber if j%3 else m.teal)
                            rod((u,0,cap),(u,0,cap+.016),.027,m.bone)
                    else:
                        b(0,0,h+.018,.43,.20,.036,m.dark,.012)
                        for j in range(4):
                            b(0,j*.04-.062,h+.039,.38,.023,.009,m.steel)
        if kind=='vat':
            for j in (-1,1):
                b(0,j*(d*.5-.06),h-.015,w,.10,.043,m.steel)
                b(j*(w*.5-.025),0,h*.53,.068,d*.95,h*.55,m.slate)
                b(j*(w*.5+.011),0,h*.6,.009,d*.62,.018,m.cyan)
            continue
        # Work on the long faces in a shared local frame.
        if d>w:
            w,d=d,w
            yaw+=math.pi/2
        for sign in (-1,1):
            face=Set(centre,yaw+(math.pi if sign<0 else 0))
            b,rod=face.box,face.rod
            f=-d/2
            for j in (-1,1):
                b(j*(w*.5-.022),f,h*.5,.047,.046,h,m.steel,.01)
            if kind=='cold':
                b(0,f-.016,.51*h,w*.91,.048,h*.88,m.slate,.033)
                b(0,f-.046,.51*h,w*.8,.032,h*.77,m.steel,.025)
                b(0,f-.073,.39*h,w*.46,.055,.048,m.dark,.011)
                for u in (-.19,.19):
                    b(w*u,f-.058,.39*h,.039,.056,.09,m.slate)
                b(.28*w,f-.069,.77*h,.043,.018,.043,m.rust)
                b(-.12*w,f-.068,.65*h,.125,.01,.175,m.bone)
                face.stamp('C / %02d'%(i+1),-.12*w,f-.076,.66*h,.024,m.dark)
            elif kind in ('rack','motor','cell','vent'):
                count=max(1,round(w/.76))
                for a in range(count):
                    u=(a+.5-count/2)*w/count
                    b(u,f-.014,h/2,.047,.061,h*.99,m.slate)
                    if kind=='motor':
                        rod((u,f-.04,.16),(u,f-.04,h-.22),.045,m.steel)
                        for j in range(3):
                            t=.42+j*.31
                            rod((u,f-.06,t),(u,f-.06,t+.081),.055,m.amber)
                    for j in range(8):
                        v=h*(j+1)/9
                        if kind=='cell':
                            b(u+(j-3.5)*w/count/8,f-.026,h/2,.035,.055,h,m.steel)
                        else:
                            b(u,f-.012,v,w/count*.97,.044,.026,m.slate)
                            if kind=='rack':
                                b(u+.14,f-.039,v+.023,.055,.014,.011,m.cyan if j%3 else m.rust)
                    b(u,f-.034,h*.96,w/count*.69,.027,.023,m.cyan)
            elif kind in ('monitor','window'):
                n=max(1,round(w/1.13))
                for j in range(n+1):
                    b((j/n-.5)*w,f,h*.5,.05,.073,h,m.slate)
                for v in ([0,h/2,h] if kind=='monitor' else [0,h]):
                    b(0,f,v,w,.086,.054,m.slate)
                for j in range(n):
                    b(((j+.5)/n-.5)*w,f-.048,.033,.081,.017,.01,m.cyan)
            elif kind=='switch':
                b(0,f-.027,h*.5,w*.94,.056,h*.93,m.slate,.022)
                b(0,f-.062,h*.68,w*.69,.026,h*.35,m.dark)
                for j in range(3):
                    b(0,f-.079,h*(.58+j*.08),w*(.50-j*.09),.014,.009,m.cyan)
                    b(w*(j-1)*.18,f-.073,h*.28,.048,.045,.052,m.rust if j==2 else m.steel)
            else:
                for j in (-1,1):
                    u=j*(w*.5-.074)
                    b(u,f-.021,h*.58,.039,.052,h*.68,m.slate)
                    b(u,f-.048,h*.68,.04,.019,.081,m.amber)
                for v in (.11,.87):
                    b(0,f-.018,v*h,w,.044,.036,m.slate)
                if kind in ('cart','case'):
                    b(0,f-.036,h*.74,w*.36,.063,.048,m.steel)
                    b(0,f-.035,h*.45,w*.35,.026,.13,m.slate)
                    face.stamp('OR / %02d'%i,0,f-.052,h*.45,min(.066,w*.073),m.bone)
                if kind=='console':
                    b(0,f-.035,h*.86,w*.58,.021,.012,m.cyan)


def overhead(spec,m):
    """Suspend conduit and work lights above the maximum actor envelope."""
    theme=spec['services']
    tone={'power':(1,.32,.045),'clinic':(.26,.86,1),'security':(.58,.27,1)}[theme]
    from scenic import finish
    bulb=finish('Status strip',tone,glow=3.1)
    top=spec.get('wall_h',3.2)
    if top<2.78:
        return
    for wall in list(bpy.context.scene.objects):
        if 'edge' not in wall:
            continue
        x,z,nx,nz=wall['edge']
        v=wall.data.vertices[1].co-wall.data.vertices[0].co
        length=v.length
        if length<1.6:
            continue
        # A lens inside a conduit sees its interior instead of the room.
        if any(abs((c['pos'][0]-x)*nx+(c['pos'][2]-z)*nz)<.30 and c['pos'][1]>top-.57
               for c in spec['cameras']):
            continue
        centre=room.b((x,top-.24,z))+v*.5
        a=Set(centre,math.atan2(-nx,-nz))
        # Local -Y faces into the room. Keep attachments on the wall's cut layer.
        a.root.parent=wall
        run=length-.44
        a.box(0,-.045,0,run,.09,.294,m.slate,.022)
        for j in range(3):
            y=-.119
            a.rod((-run/2,y,(j-1)*.083),(run/2,y,(j-1)*.083),.032,m.steel if j!=1 else m.teal)
        n=max(1,round(run/2.1))
        for j in range(n):
            u=(j+.5-n/2)*run/n
            a.box(u,-.108,0,.172,.181,.35,m.dark,.022)
            a.box(u,-.209,0,.094,.035,.28,m.steel)
            a.box(u,-.23,-.025,.057,.018,.112,bulb)
            if j%2==0:
                a.box(u,-.121,-.203,.8,.197,.09,m.slate,.02)
                a.box(u,-.165,-.25,.693,.09,.016,bulb)
                a.lamp(u,-.177,-.275,.65,.06,tone,4.2)
        for ob in a.root.children:
            ob['edge']=wall['edge']
