"""Blender -b --factory-startup -P scripts/tools/hatches.py
Render both registered layers for doors with the intake kit, staged under temp/night.
"""
import json
import sys
from pathlib import Path
import bpy
sys.path.insert(0,str(Path(__file__).parent))
from scenic import Set, palette, finish
from intake import hatch
import build_room

def render(spec,d):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc=bpy.context.scene
    sc.render.engine='CYCLES'
    sc.cycles.samples=6
    sc.cycles.use_denoising=True
    sc.render.resolution_x=720
    sc.render.resolution_y=1200
    sc.render.resolution_percentage=100
    sc.render.film_transparent=True
    sc.render.image_settings.color_mode='RGBA'
    sc.camera=build_room.camera({'pos':[0,1.17,4],'look':[0,1.17,0],'id':'threshold'})
    sc.camera.data.type='ORTHO'
    sc.camera.data.ortho_scale=2.4
    m=palette()
    hues={'red':(1,.045,.009),'warm':(1,.5,.16),'pink':(1,.095,.47),'ice':(.66,.95,1)}
    hue=finish('Lamp',hues[d['hatch']],glow=5)
    rig=Set((0,0,0),0)
    hatch(rig,m,d,hue,1.1)
    if d.get('bolt') == 'release':
        rig.box(0,-.078,.87,.82,.055,.16,m.dark)
        side = -1 if d['look']['hinge'] > 360 else 1
        rig.box(-side*.124,-.112,.87,.56,.052,.096,m.steel)
        rig.box(side*.08,-.16,.81,.05,.06,.20,m.amber)
    for x,power in [(-1.6,100),(1.2,45)]:
        bpy.ops.object.light_add(type='AREA',location=(x,-2,2.4))
        ob=bpy.context.object
        ob.rotation_euler=(rig.pos-ob.location).to_track_quat('-Z','Y').to_euler()
        ob.data.energy=power
        ob.data.size=2
    path=Path(__file__).resolve().parents[2]/'temp/night/doors'/spec['id']
    path.mkdir(parents=True,exist_ok=True)
    for frame in (True,False):
        for o in rig.root.children:
            if o.type=='LIGHT':continue
            jamb=abs(o.location.x)>.54 or o.location.z>2.19
            o.hide_render=frame!=jamb
        sc.render.filepath=str(path/('door_'+d['id']+('_frame' if frame else '')+'.png'))
        bpy.ops.render.render(write_still=True)

# A pair must agree before rendering. A one-way exit has no opposing face.
only = set(sys.argv[sys.argv.index('--')+1:]) if '--' in sys.argv else set()
for p in Path("assets/rooms").glob("*/spec.json"):
    if only and p.parent.name not in only:
        continue
    spec=json.loads(p.read_text(encoding="utf-8-sig"))
    for d in spec.get("doors",[]):
        if d.get("hatch"):
            other = p.parent.parent / d['to'] / 'spec.json'
            if other.exists():
                reverse = [r for r in json.loads(other.read_text(encoding="utf-8-sig")).get('doors',[])
                           if r['to'] == spec['id']]
                if len(reverse) == 1:
                    back = reverse[0]
                    front_fit, back_fit = d.get('look',{}), back.get('look',{})
                    if (not back.get('hatch') or
                            front_fit.get('type') != 'swing' or back_fit.get('type') != 'swing' or
                            (front_fit.get('hinge',0) > 360) == (back_fit.get('hinge',0) > 360) or
                            bool(front_fit.get('push')) == bool(back_fit.get('push'))):
                        raise ValueError(f"{spec['id']} / {d['id']}: reverse handle and swing on {d['to']} / {back['id']}")
            render(spec,d)
