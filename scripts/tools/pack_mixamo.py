"""Import a folder of matching skinned FBXs as one Blender motion library.
Run Blender with --python pack_mixamo.py -- <folder> <output.blend>.
Actions are named after their source stems. The character body is kept separately.
"""
import bpy
import sys
from pathlib import Path

folder, dest = map(Path, sys.argv[sys.argv.index("--")+1:])
bpy.ops.wm.read_factory_settings(use_empty=True)
rig = None
actions = set()
for path in sorted(folder.glob("*.fbx")):
    before = set(bpy.context.scene.objects)
    bpy.ops.import_scene.fbx(filepath=str(path.resolve()))
    objects = set(bpy.context.scene.objects) - before
    arm, = [o for o in objects if o.type == "ARMATURE"]
    action = arm.animation_data.action
    action.name = path.stem
    assert action.name == path.stem
    actions.add(action)
    signature = [(b.name, tuple(b.head_local), tuple(b.tail_local)) for b in arm.data.bones]
    if rig is None:
        rig = arm
        rest = signature
    assert signature == rest and arm.matrix_world == rig.matrix_world, path
    arm.animation_data_clear()
    for obj in objects - {rig}:
        bpy.data.objects.remove(obj, do_unlink=True)
if not actions:
    raise ValueError("No clips")
bpy.data.libraries.write(str(dest.resolve()), actions | {rig}, fake_user=True, compress=True)
print("Packed", len(actions), "clips")
