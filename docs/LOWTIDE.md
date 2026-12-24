# Lowtide subway review

Only `lt_subway` is active. The Lazaret handoff uses `from_lazaret`. A floor cut and a recessed slope mark the lower stairwell. See [Room modelling](ROOM_MODELLING.md). The wedge reserves the Station Road exit. Neither stair is traversable. The right turnstile lane is clear. The older Act II generators target retired layouts.

## Editor

**Outdoor skyline (no roof)** removes the ceiling. The lit editor view uses a sky sphere. Wall height controls the parapet. Place blocking buildings, wrecks and other solids as props. The final static views use the city and waterfront paintings beyond the playable perimeter. The sky has no collision.

**Dark room light** selects a library item. The game darkens the scene and projects a cone along the player's facing direction while the item is carried. It cannot be dropped inside the dark room. Gate each outside approach with the same missing-item condition, a message and Stop. Keep an unrestricted way back to the pickup. The shader lights visible surfaces using axial depth. It does not ray-trace shadows toward the beam source.

The 85 views are locked. Adjacent exploration zones overlap by roughly half a metre. Combat cameras cover their own zones. Live characters, loose furniture, pickups and event meshes remain separate. Use the editor to change geometry or cameras, then rebuild the affected views together with depth.

## Bake from the repository root

ImageGen supplied the panoramic paintings, paving, interior surfaces, door faces, scenic details and skyline in `assets/source/lowtide`. Blender projects the same source artwork across cuts and bakes the 3D dressing, lights and occluders. Each final view is a 2560 × 1440 perspective render. Source panels are sampled at render resolution. The workbench guide and packed depth are 1920 × 1080. The roof has a lit set. The canal and sluice have drained sets.

```powershell
$blender = 'C:\dev\Blender\blender.exe'
& $blender -b --factory-startup --python-exit-code 1 -P scripts/tools/lowtide.py -- market quay
& $blender -b --factory-startup --python-exit-code 1 -P scripts/tools/lowtide.py -- --guides market quay
& $env:USERPROFILE\Dev\Godot\Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://scripts/tools/lowtide_doors.gd
& $env:USERPROFILE\Dev\forma\target\release\forma.exe eval --scene --out assets/models/items/flashlight.glb --render temp/flash.png assets/source/items/flashlight.forma
python scripts/tools/audit_lowtide.py
scripts/test.ps1
```

Omit room names for the full act. Append `+a` or `+fight` to select an angle. Blender uses Cycles with OptiX. Keep the two door style tables in sync when changing a portal. Door sprites share a mask and reverse face. The room spec sets swing direction and hinge position or shutter travel. Keep the names of the scenic props stable because they select the dressing in `setpiece`.

The audit samples walkable space at 10 cm intervals and checks projection from the floor to 1.95 m. Its percentages indicate where both torso and head samples fall behind scenery. Bracketed spawn names require review. The grid approximates collision with padded bounding boxes. It cannot certify every pose or camera change.
