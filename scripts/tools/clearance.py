"""Camera-specific relief checks for offline set dressing.

Use the current room.json, not potentially stale PSD walk layers. Coordinates
are metres in Godot (x, z) on the plan and positive camera depth on each ray.
The envelope is deliberately wider than the set of possible centre positions.
"""
import json
from pathlib import Path
import math
import numpy as np


def polygon(poly, x, z):
    """Point-in-polygon and squared distance to the nearest boundary."""
    inside = np.zeros_like(x, dtype=bool)
    distance = np.full_like(x, np.inf)
    for (a, b), (u, v) in zip(poly, poly[1:] + poly[:1]):
        dx, dz = u - a, v - b
        if dx == dz == 0:
            continue
        if dz:
            inside ^= ((b > z) != (v > z)) & (x < a + dx * (z - b) / dz)
        t = np.clip(((x-a)*dx + (z-b)*dz) / (dx*dx + dz*dz), 0, 1)
        distance = np.minimum(distance, (x-a-t*dx)**2 + (z-b-t*dz)**2)
    return inside, distance


class Clearance:
    def __init__(self, room, radius=.28, cell=.02, height=2.15):
        self.cell, self.height = cell, height
        floor = np.array(room["floor"])
        self.origin = floor.min(axis=0) - 2*cell
        w, h = np.ceil((floor.max(axis=0)-self.origin)/cell).astype(int) + 2
        z, x = np.indices((h, w), dtype=float) * cell
        x += self.origin[0]
        z += self.origin[1]
        free, dist = polygon(room["floor"], x, z)
        for obstacle in room["obstacles"]:
            blocked, edge = polygon(obstacle, x, z)
            free &= ~blocked
            dist = np.minimum(dist, edge)
        # Allow every heading. Ignore loose props and zone cuts because enemies
        # can move independently of the camera and furniture can be pushed away.
        self.centres = free & (dist >= (radius - cell*.71)**2)
        reach = np.zeros_like(free)
        r = math.ceil(radius/cell)
        padded = np.pad(self.centres, r)
        for i in range(-r, r+1):
            for j in range(-r, r+1):
                if i*i+j*j <= r*r:
                    reach |= padded[r+i:r+i+h, r+j:r+j+w]
        # A cell straddling a face cannot establish an overlap. Test cells
        # fully on the walkable side, within one grid cell of contact.
        self.body = reach & free & (dist >= (.71*cell)**2)

    def occupied(self, x, z, centres=False):
        i = np.rint((x-self.origin[0])/self.cell).astype(int)
        j = np.rint((z-self.origin[1])/self.cell).astype(int)
        h, w = self.body.shape
        valid = (i >= 0) & (i < w) & (j >= 0) & (j < h)
        region = self.centres if centres else self.body
        return valid & region[j.clip(0,h-1), i.clip(0,w-1)]

    def headroom(self, cameras, centre, half_size, top, limit):
        """Safe height above a blocked worktop for a small scenic object.

        Trace each candidate back down to the registered top from every camera.
        Sample the whole projected footprint, including its sides. Stop as soon
        as a ray between the relief and the original top enters an aisle.
        """
        x, z = centre
        w, d = half_size
        u, v = np.meshgrid(np.linspace(-w,w,math.ceil(2*w/self.cell)+1),
                           np.linspace(-d,d,math.ceil(2*d/self.cell)+1))
        points = np.column_stack((x+u.ravel(), z+v.ravel()))
        if self.occupied(*points.T).any():
            return 0.
        for cam in cameras:
            cx, cy, cz = cam['pos']
            if cy <= top + .01:
                return 0.
            delta = points - (cx, cz)
            # At height h the ray crosses the original top a fraction
            # h/(cy-top-h) beyond the raised point.
            step = self.cell / max(.01, np.linalg.norm(delta,axis=1).max())
            limit = min(limit, cy-top-.01)
            for f in np.arange(step, limit/(cy-top-limit)+step, step):
                if self.occupied(*(points+delta*f).T).any():
                    limit = min(limit,(cy-top)*(f-step)/(1+f-step))
                    break
        return limit

    def check(self, camera, before, after):
        # A depth change can invert sorting only for points BETWEEN the two
        # depths. Comparing just the nearest visible floor misses heads/torso.
        origin = np.array(camera['pos'], dtype=float)
        forward = np.array(camera['look']) - origin
        forward /= np.linalg.norm(forward)
        right = np.cross(forward, [0,1,0])
        right /= np.linalg.norm(right)
        up = np.cross(right, forward)
        h, w = before.shape
        scale = 2*math.tan(math.radians(camera['fov'])/2)/h
        changed = np.abs(after-before) > .005
        risk = np.zeros_like(changed)
        core = np.zeros_like(changed)
        rows, cols = np.where(changed)
        for start in range(0,len(rows),32768):
            y, x = rows[start:start+32768], cols[start:start+32768]
            rays = forward + np.outer((x+.5-w/2)*scale,right) + np.outer((h/2-y-.5)*scale,up)
            a, b = before[y,x], after[y,x]
            near, far = np.minimum(a,b), np.maximum(a,b)
            # Clip to the vertical extent of actors and the room plan.
            for axis, lo, hi in [(0,self.origin[0],self.origin[0]+self.cell*self.body.shape[1]),
                                 (1,0,self.height),
                                 (2,self.origin[1],self.origin[1]+self.cell*self.body.shape[0])]:
                d = np.where(rays[:,axis]==0,1e-12,rays[:,axis])
                u, v = (lo-origin[axis])/d, (hi-origin[axis])/d
                near = np.maximum(near, np.minimum(u,v))
                far = np.minimum(far, np.maximum(u,v))
            step = self.cell / np.linalg.norm(rays,axis=1)
            t = near + np.minimum(step*.5,(far-near)*.5)
            todo = np.where(near < far)[0]
            while todo.size:
                p = origin + rays[todo]*t[todo,None]
                hit = self.occupied(p[:,0],p[:,2])
                risk[y[todo[hit]],x[todo[hit]]] = True
                centre = self.occupied(p[:,0],p[:,2],True)
                core[y[todo[centre]],x[todo[centre]]] = True
                t[todo] += step[todo]
                todo = todo[(~centre) & (t[todo] < far[todo])]
        return changed, risk, core


def runs(mask):
    return np.flatnonzero(np.diff(np.r_[False,mask.ravel(),False])).tolist()


def audit(folder, target, camera, plan, powered=False):
    """Compare opaque scenic detail to the runtime map. Keep glass panes at
    their registered front face and review glass and behind masks separately."""
    import bpy
    from mathutils import Vector
    from mathutils.bvhtree import BVHTree
    cid = 'cam_'+camera['id']
    tex = bpy.data.images.load(str(folder/(cid+'_depth.png')),check_existing=False)
    tex.colorspace_settings.name = 'Non-Color'
    w, h = tex.size
    pixels = np.empty(w*h*4,dtype=np.float32)
    tex.pixels.foreach_get(pixels)
    old = (np.rint(pixels.reshape(h,w,4)[::-1,:,:3]*255) @ np.array([65536,256,1]))*64/16777215
    bpy.data.images.remove(tex)
    graph = bpy.context.evaluated_depsgraph_get()
    vertices, faces, sources = [], [], []
    for obj in bpy.context.scene.objects:
        if obj.type != 'MESH' or obj.hide_render or not obj.visible_camera:
            continue
        ev = obj.evaluated_get(graph)
        base = len(vertices)
        vertices.extend(ev.matrix_world @ v.co for v in ev.data.vertices)
        faces.extend(tuple(base+i for i in f.vertices) for f in ev.data.polygons)
        sources.extend([obj.name]*len(ev.data.polygons))
    tree = BVHTree.FromPolygons(vertices,faces)
    cam = bpy.context.scene.camera
    rot = cam.matrix_world.to_3x3().normalized()
    eye = cam.matrix_world.translation
    fwd = rot @ Vector((0,0,-1))
    scale = 2*math.tan(cam.data.angle/2)/h
    new = np.full_like(old,64.)
    owner = np.full(old.shape,-1,dtype=np.int32)
    for j in range(h):
        y = (h/2-j-.5)*scale
        for i in range(w):
            hit, _, face, _ = tree.ray_cast(eye,rot @ Vector(((i+.5-w/2)*scale,y,-1)))
            if hit is not None:
                new[j,i] = (hit-eye).dot(fwd)
                owner[j,i] = face
    changed, risk, core = plan.check(camera,old,new)
    print(cid,'relief pixels',changed.sum(),'review',risk.sum(),'centre',core.sum(),flush=True)
    if core.any():
        from collections import Counter
        flagged = Counter(sources[i] if i >= 0 else 'outside' for i in owner[core])
        print('Check these surfaces', flagged.most_common(12), flush=True)
    stats = {'w':w,'h':h,'changed':runs(changed),'risk':runs(risk),'core':runs(core),
             'plan':runs(plan.centres),'body':runs(plan.body),'shape':plan.body.shape,
             'camera':cid,'room':folder.name,'guide':cid+('_guide_powered.png' if powered else '_guide.png')}
    template = Path(__file__).with_suffix('.html').read_text(encoding='utf8')
    (target/(cid+('_review_powered.html' if powered else '_review.html'))).write_text(template.replace('/*DATA*/',json.dumps(stats)),encoding='utf8')
