"""Portable lights and broken ceiling fixtures. All dimensions in metres."""
import bpy
from mathutils import Vector
import random
from math import cos, sin, tau
from geometry import box, loc, mat, pipe, slab


def tripod(sc, folder):
    yellow = mat("Safety enamel", (.93,.46,.012), .35,.34,0,.0003)
    black = mat("Tripod rubber", (.009,.012,.014), .53)
    alloy = mat("Lamp casting", (.04,.045,.052), .29,.68)
    bright = mat("LED panel", (.81,.91,1), .19,0,6)
    bright["portable"] = True
    pipe((0,0,.09),(0,0,1.14),.018,yellow)
    pipe((0,0,.105),(0,0,.22),.042,black)
    pipe((0,0,.74),(0,0,.81),.028,alloy)
    pipe((0,0,.77),(.051,0,.77),.015,black)
    for i in range(3):
        a = i*tau/3 + .52
        def radial(r,h):
            return (r*cos(a),r*sin(a),h)
        pipe(radial(.02,.14),radial(.34,.025),.018,yellow)
        pipe(radial(.30,.04),radial(.36,.02),.021,black)
        pipe(radial(.018,.28),radial(.19,.08),.009,alloy)
    box(0,0,1.15,.78,.042,.038,yellow)
    for side in (-1,1):
        x = side*.205
        box(side*.391,0,1.15,.018,.047,.044,black)
        box(x,0,1.184,.312,.035,.016,alloy)
        pipe((x,0,1.164),(x,0,1.197),.014,black)
        for k in (-1,1):
            box(x+k*.151,0,1.26,.012,.031,.16,alloy)
            pipe((x+k*.128,0,1.322),(x+k*.166,0,1.322),.016,black)
        n = len(sc.objects)
        bpy.ops.import_scene.gltf(filepath=folder+"/worklamp.glb")
        for ob in list(sc.objects)[n:]:
            ob.location.x += x
            ob.location.z += 1.322
            if ob.type == "MESH":
                ob.data.materials.clear()
                ob.data.materials.append(bright if ob.name.startswith("lens") else alloy)
        prev = (x,-.062,1.3)
        for j in range(1,17):
            t = j/16
            pt = (x*(1-t*t),-.065-.09*sin(t*3.14),1.3-.67*t)
            pipe(prev,pt,.006,black)
            prev = pt
    box(0,-.055,.61,.05,.06,.09,black)
    pipe((0,-.055,.6),(0,-.034,.095),.008,black)


def blackout(sc, spec, broken, powered_from_z=None):
    # Shared tube materials can span several walls. Separate the live bank
    # before disconnecting failed lamps. Room Z runs opposite Blender Y.
    if powered_from_z is not None:
        bpy.context.view_layer.update()
        live = {}
        for ob in sc.objects:
            if ob.type not in {"MESH", "FONT", "CURVE"}:
                continue
            z = -sum((ob.matrix_world @ Vector(v)).y for v in ob.bound_box) / 8
            if z < powered_from_z and not ob.get("backup_power"):
                continue
            for slot in ob.material_slots:
                m = slot.material
                if not m or not m.node_tree or not any(
                    n.type == "BSDF_PRINCIPLED" and n.inputs["Emission Strength"].default_value > 0
                    for n in m.node_tree.nodes
                ):
                    continue
                if m not in live:
                    live[m] = m.copy()
                    live[m]["keep_power"] = True
                slot.link = "OBJECT"
                slot.material = live[m]
    # Disable powered fittings before the compiler converts luminous texture cards.
    for m in bpy.data.materials:
        if not m.node_tree or m.get("portable") or m.get("keep_power"):
            continue
        for node in m.node_tree.nodes:
            if node.type == "BSDF_PRINCIPLED":
                power = node.inputs["Emission Strength"]
                for link in list(power.links):
                    m.node_tree.links.remove(link)
                if power.default_value > 0:
                    base = node.inputs["Base Color"]
                    if not base.is_linked:
                        base.default_value = (.034,.04,.046,1)
                power.default_value = 0
    for ob in list(sc.objects):
        if ob.type == "LIGHT" and "editor_light" not in ob:
            if powered_from_z is not None and -ob.location.y >= powered_from_z:
                continue
            bpy.data.objects.remove(ob, do_unlink=True)
    broken_fixtures(spec, broken)


def broken_fixtures(spec, broken):
    """Add failed housings and fallen glass independently of other circuits."""
    steel = mat("Empty ballast", (.022,.025,.03), .41,.57)
    glass = mat("Broken diffuser", (.22,.33,.36), .12,.38)
    edge = mat("Fracture", (.63,.78,.82), .16,.23)
    rng = random.Random(570)
    h = spec["wall_h"]-.06
    for x,z in broken:
        box(x,z,h,.84,.38,.06,steel)
        for dz in (-.12,.12):
            for side in (-1,1):
                pipe((x+.38*side,z+dz,h-.05),(x+side*rng.uniform(.13,.31),z+dz,h-.07),.022,glass)
        pipe((x,z,h),(x+.12,z,h-.28),.008,steel)
        for i in range(74):
            cx = x + rng.uniform(-.72,.72)
            cz = z + rng.triangular(-1.22,1.22)
            size = rng.uniform(.026,.16) * (1 if i<26 else .42)
            a = rng.uniform(0,tau)
            points = [(cx+size*(u*cos(a)-v*sin(a)),cz+size*(v*cos(a)+u*sin(a)))
                      for u,v in ((-.51,-.14),(.64,0),(.07,rng.uniform(.09,.43)))]
            shard = slab("Lamp glass",points,.004,.003,glass,b=.0006)
            shard.data.materials.append(edge)
            for face in list(shard.data.polygons)[2:]:
                face.material_index = 1
            if size > .05:
                corner = rng.randrange(3)
                for j in (corner, corner+3):
                    shard.data.vertices[j].co.z += .007
            if i%4==0:
                shard.data.polygons[1].material_index = 1
