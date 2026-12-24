"""North B3. Wall signs use wall-local coordinates, the shaft uses room metres."""
from pathlib import Path
from random import Random
from math import pi, sin, cos
import bpy
from geometry import box, pipe, mat, loc, make, slab


def signs(openings, label, gun, steel, white):
    for x, (_, name, key, door) in openings.items():
        dest = door.get("to", "")
        if not dest:
            continue
        service = dest == "lz_maintenance"
        color = (1,.042,.012) if service else ((1,.49,.09) if dest=="lz_checkpoint" else (.16,.69,1))
        strip = mat("Route " + dest, color, .3, .1, 2.4)
        box(x,.133,2.218,1.52,.092,.225,gun)
        box(x-.66,.185,2.24,.088,.012,.179,strip)
        label(x+.05,.19,2.337,name or "B4  /  LIFT 03",.14,white)
        for u in (-.735,.735):
            pipe((x+u,.18,2.33),(x+u,.194,2.33),.012,steel)
        if service:
            box(x,.218,2.19,1.04,.094,.048,strip)


def cart(steel, gun, black, white):
    rng = Random(21)
    amber = mat("Spilled vials",(.18,.044,.008),.19,.15)
    # Shelves turned onto their long edge. The wheels face the aisle.
    bpy.ops.import_scene.gltf(filepath=str(Path(__file__).parent/"library/triage_tray.glb"))
    mesh = next(o for o in bpy.context.selected_objects if o.type=="MESH")
    mesh.data.materials.clear()
    mesh.data.materials.append(steel)
    teal = mat("Cart trim", (.018,.18,.21), .38,.26)
    for i,z in enumerate((-.34,.0,.35)):
        tray = mesh if i==0 else mesh.copy()
        if i:
            bpy.context.scene.collection.objects.link(tray)
        tray.location = loc(0,z,.244)
        tray.rotation_euler = (pi/2,0,0)
        box(0,z,.476,.79,.05,.019,teal)
    for x in (-.36,.36):
        for h in (.045,.44):
            pipe((x,-.39,h),(x,.485,h),.021,steel)
            pipe((x,-.422,h),(x,-.37,h),.027,gun)
            pipe((x-.026,-.438,h),(x+.026,-.438,h),.044,black)
            pipe((x-.03,-.438,h),(x+.03,-.438,h),.024,steel)
        pipe((x,.485,.045),(x,.485,.44),.021,steel)
    box(0,.17,.22,.68,.265,.203,gun,.015)
    box(0,.172,.424,.64,.24,.033,white,.009)
    box(0,.171,.457,.21,.036,.009,black)
    for x in (-.25,.25):
        box(x,.17,.457,.045,.22,.011,teal)

    for i in range(14):
        x,z=rng.uniform(-.78,.74),rng.uniform(-1.21,-.57)
        h=.027
        a=rng.uniform(0,6.28)
        def end(t):
            return (x+t*cos(a),z+t*sin(a),h)
        pipe(end(0),end(.125),h,amber if i%3 else white)
        pipe(end(.03),end(.089),.028,white)
        pipe(end(.125),end(.148),.023,gun)
    for i in range(5):
        x,z=rng.uniform(-.72,.35),rng.uniform(-1.36,-.59)
        pipe((x,z,.011),(x+.18,z+.08,.011),.009,steel)
        pipe((x,z+.04,.011),(x+.18,z+.08,.011),.009,steel)



def bay(steel, gun, wall, black, white, label):
    rng = Random(933)
    cold = mat("Directory light", (.37,.86,1),.23,0,3.8)
    edge = mat("Fracture edge", (.38,.71,.83),.2,.36,.085)
    tint = mat("Laminated glass", (.035,.185,.23),.16,.33)
    nt = tint.node_tree
    out = next(n for n in nt.nodes if n.type=="OUTPUT_MATERIAL")
    mix = nt.nodes.new("ShaderNodeMixShader")
    mix.inputs[0].default_value=.21
    nt.links.new(nt.nodes.new("ShaderNodeBsdfTransparent").outputs[0],mix.inputs[1])
    nt.links.new(out.inputs[0].links[0].from_socket,mix.inputs[2])
    nt.links.new(mix.outputs[0],out.inputs[0])
    # B3 corridor origin (-.93,-22.31), shaft centre (1.07,-25.91).
    # Run the guides past both limits of the sightline. No floor at sill level.
    box(2,-5.54,-8,4,.12,16,black)
    for x in (.06,3.94):
        box(x,-3.6,-8,.12,4,16,gun)
        for h in (-4,-1,2.6,5.6):
            box(x,-3.6,h,.29,4,.18,steel)
    for x in (.31,3.69):
        for z in (-2.67,-4.47):
            box(x,z,-8,.13,.087,16,gun)
            box(x,z+.06,-8,.23,.033,16,steel)
            for h in (-2,.45,2.54,4.6):
                box(x,z,h,.36,.24,.093,gun)
    # Counterweight in its own pair of channels, with stacked iron plates.
    for x in (2.31,3.22):
        box(x,-2.22,-8,.072,.16,16,steel)
        box(x,-2.22,-.8,.12,.27,2.22,gun)
    for i in range(13):
        box(2.765,-2.22,-.75+i*.154,.81,.234,.141,gun,.012)
    for h in (-.81,1.25):
        box(2.765,-2.22,h,1.08,.32,.165,steel)
        for x in (2.36,3.17):
            pipe((x,-2.07,h+.08),(x,-2.039,h+.08),.035,black)
    for i in range(5):
        x=2.57+i*.097
        pipe((x,-2.22,1.4),(x,-2.22,8),.022,steel)
        pipe((x,-2.22,1.4),(x,-2.22,1.59),.041,gun)
    for x in (.62,.72,.82,1.82,1.91,2.0):
        pipe((x,-1.78,-8),(x,-1.78,8),.022,steel)
    # The editor's shaft_inspection light sits just below this hood.
    tube = mat("Inspection fluorescent",(.53,.73,.92),.28,0,4)
    box(1.65,-1.51,2.22,1.02,.19,.085,gun)
    pipe((1.21,-1.46,2.195),(2.09,-1.46,2.195),.032,tube)
    for x in (1.19,2.11):
        box(x,-1.49,2.15,.06,.17,.13,steel)
    # Caged amber service marker on the east jamb, visible diagonally from B.
    amber = mat("Shaft marker",(1,.25,.034),.22,0,4)
    box(3.84,-2.14,1.33,.16,.29,.5,black)
    pipe((3.72,-2.14,1.41),(3.72,-2.14,1.75),.081,amber)
    for h in (1.39,1.51,1.63,1.75):
        pipe((3.72,-2.14,h),(3.72,-2.14,h+.022),.098,steel)
    for i in range(6):
        x,z=3.72+.093*cos(i*pi/3),-2.14+.093*sin(i*pi/3)
        pipe((x,z,1.4),(x,z,1.76),.008,black)
    for h in (.93,2.28):
        box(1.6,-1.58,h,3.34,.24,.089,steel)
        box(1.6,-1.45,h+.024,3.31,.02,.031,black)
    for x in (0,.66,2.15,3.2):
        box(x,-1.59,.938,.075,.172,1.424,gun)
        box(x,-1.5,.95,.023,.013,1.39,steel)
        for h in (1.07,2.21):
            pipe((x,-1.5,h),(x,-1.48,h),.012,steel)

    box(1.46,-1.46,.75,1.88,.09,.19,gun)
    label(1.46,-1.406,.845,"LIFT SHAFT   /   B3",.122,white)

    def pane(points):
        make("Safety glass",[loc(x,-1.57,h) for x,h in points],[list(range(len(points)))],tint,0)
    for l,r in ((.01,.65),(2.16,3.19)):
        pane([(l,1),(r,1),(r,2.31),(l,2.31)])
    # Shattered central panel. Each surviving triangle ends on a jagged edge.
    for a,b in [((.66,1),(2.15,1)),((2.15,1),(2.15,2.3)),((2.15,2.3),(.66,2.3)),((.66,2.3),(.66,1))]:
        for i in range(11):
            p,q=[tuple(u+(v-u)*j/11 for u,v in zip(a,b)) for j in (i,i+1)]
            k=rng.uniform(.06,.53)
            tip=(p[0]+(1.33-p[0])*k,p[1]+(1.51-p[1])*k)
            pane([p,q,tip])
            for point in (p,q):
                pipe((point[0],-1.566,point[1]),(tip[0],-1.566,tip[1]),.0028,edge)
    for i in range(86):
        x,z=rng.uniform(.14,2.39),rng.triangular(-1.49,.18,-1.19)
        a=rng.uniform(0,6.28)
        r=rng.uniform(.016,.095)
        slab("Splinter",[(x+r*cos(a+t),z+r*sin(a+t)) for t in (0,2.51,3.37)],.003,.003,edge if i%4==0 else steel,b=.0006)
    # Directory faces the lift. The two isolated wall fixtures are still on backup.
    for x,z,h,text in [(-2.31,1.49,1.57,"B3    /    NORTH"),(-4.52,1.49,1.64,"QUARANTINE")]:
        box(x,z,h-.28,1.38,.13,.56,gun,.024)
        box(x,z-.078,h-.239,1.29,.033,.478,black)
        label(x,z-.103,h+.094,text,.134,white).rotation_euler.z=pi
        box(x,z-.104,h-.026,1.09,.006,.009,cold)
        detail = "<   CHECKPOINT      WEST   >" if x > -3 else "AUTHORIZED STAFF ONLY"
        label(x,z-.103,h-.124,detail,.075,edge).rotation_euler.z=pi
        for u in (-.62,.62):
            for v in (-.21,.21):
                pipe((x+u,z-.1,h+v),(x+u,z-.115,h+v),.012,steel)
    box(-4.52,1.42,1.265,.82,.133,.067,gun)
    box(-4.52,1.388,1.253,.72,.082,.022,cold)
    warm=mat("Maintenance courtesy light",(1,.44,.17),.25,0,3.8)
    box(4.1,1.53,.61,.45,.138,.152,gun)
    box(4.1,1.45,.65,.37,.036,.065,warm)
    for x in (-.8,2.76):
        for u in (x,x+.095):
            pipe((u,1.53,.15),(u,1.53,2.56),.031,steel)
            for h in (.28,.95,1.86,2.35):
                pipe((u,1.53,h),(u,1.53,h+.061),.044,gun)
        box(x+.045,1.494,1.1,.39,.166,.68,gun)
        box(x+.045,1.403,1.14,.33,.041,.59,steel)
        for i in range(7):
            box(x+.045,1.376,1.18+i*.033,.26,.022,.015,black)
    for h in (.15,.246):
        pipe((-.81,1.523,h),(2.86,1.523,h),.034,gun)
        for x in (-.26,.78,1.79,2.64):
            box(x,1.52,h-.048,.056,.117,.095,steel)
