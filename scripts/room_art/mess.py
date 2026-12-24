"""Small dining details, relative to their owning table in editor metres."""
from math import cos, sin, tau
import random

from geometry import mat, pipe, slab


def interrupted_meal(sc, props, part, group, steel, gun, ivory, bronze, teal):
    rng = random.Random(413)
    coffee = mat("Spilt coffee", (.048, .014, .004), .15)
    sauce = mat("Tomato", (.36, .032, .007), .42)
    cup = mat("Chipped enamel", (.51, .42, .29), .36, .22)
    def stain(x, z, y, w, d, liquid):
        pts = []
        for i in range(32):
            a = tau*i/32
            r = rng.uniform(.72, 1)
            pts.append((x+w*r*cos(a),z+d*r*sin(a)))
        slab("Spill", pts, y+.0005, .001, liquid, b=.0002)

    # A drink runs to the near edge of the tabletop and onto the tile.
    if "table_3" in props:
        table = props["table_3"]
        x, _, z = table["pos"]
        w, h, _ = table["size"]
        edge = x-w*.5
        stain(edge+.28,z-.14,h,.29,.19,coffee)
        pipe((edge+.43,z-.16,h+.045),(edge+.307,z-.113,h+.045),.045,cup)
        pipe((edge+.307,z-.113,h+.045),(edge+.304,z-.112,h+.045),.041,coffee)
        for i in range(7):
            v = z-.17+rng.uniform(-.046,.046)
            width = rng.uniform(.003,.012)
            pipe((edge,v,h+.001),(edge+.18,v,h+.001),width*.44,coffee)
            pipe((edge,v,h),(edge,v,h-rng.uniform(.028,.092)),width,coffee)
        for i in range(13):
            stain(edge+rng.uniform(-.23,.12),z-.17+rng.uniform(-.3,.21),.001,
                  rng.uniform(.008,.04),.012,coffee)

    if "table_1" in props:
        x, _, z = props["table_1"]["pos"]
        start = len(sc.objects)
        # Recessed tray overturned at the edge of the aisle.
        part(0,0,.005,.52,.348,.016,steel,.006)
        part(0,0,.021,.496,.321,.004,gun,.001)
        for s in (-1,1):
            part(.252*s,0,.02,.014,.338,.014,steel)
            part(0,.166*s,.02,.499,.013,.014,steel)
        part(-.13,0,.023,.009,.32,.01,steel)
        group(start,x-.65,z+.88,.57,"Dropped mess tray")
        u, v = x-.87, z+1.12
        stain(u,v,.002,.149,.13,sauce)
        for i in range(23):
            px,pz = u+rng.uniform(-.24,.15),v+rng.uniform(-.02,.16)
            r = rng.uniform(.011,.028)
            pipe((px,pz,.005),(px+.015,pz,.012+r),r,rng.choice([sauce,bronze,teal]))
        for i,angle in enumerate([-.6,.87]):
            start = len(sc.objects)
            part(0,0,.005,.016,.144,.008,steel)
            if i:
                for k in range(4):
                    part((k-1.5)*.008,.09,.005,.004,.046,.006,steel,.001)
            else:
                pipe((0,.086,.005),(0,.086,.013),.024,steel)
            group(start,u+.28+i*.16,v+.08-i*.18,angle,"Cutlery")

    if "counter" in props:
        x, _, z = props["counter"]["pos"]
        h = props["counter"]["size"][1]
        # Plates left behind beside the serving pans and a discarded ladle.
        for i in range(6):
            y = h+.061+i*.019
            pipe((x-2.08,z,y),(x-2.08,z,y+.018),.126,ivory)
            pipe((x-2.08,z,y+.018),(x-2.08,z,y+.022),.102,cup)
        pipe((x+.73,z+.24,h+.06),(x+.43,z+.39,h+.045),.013,steel)
        pipe((x+.73,z+.24,h+.06),(x+.73,z+.24,h+.106),.064,steel)
        stain(x+1.29,z+.32,h,.31,.069,sauce)
