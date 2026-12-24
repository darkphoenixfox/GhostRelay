# Generator room (lz_generator)

Install three power cores on the west face of the central service column to restore power and restart the stairwell lift. Keep both approaches around the column open. The editor spec owns its footprint, the live array placement, camera zones, lights, particles and events.

## Shots

- A covers the north lane from above the entrance side.
- B looks south at shoulder height.
- C looks through the west cutaway between the induction stacks. Keep the cabinet, inserted cores, indicator and open hatch live in both lighting states. The label and inspection light are baked above the controls.

## Rebuild

Render final and install in Blender room art. Keep the two motor sockets, array_column and the fuse_box mesh together. The standby and powered variants share depth. The restored light recipe in scripts/room_art/compiler.py and game/rooms/room_main.gd uses the same lamp positions, sRGB (0.72, 0.94, 1) and 1.55 times the standby energy.

From the project root rebuild each edited Forma asset (power_core or rotor) with the following PowerShell commands. The core bake builds the cabinet and its staged animations. The standalone pickup uses `assets/models/items/power_core.glb` (D-600). Reimport in Godot afterward.

~~~powershell
foreach ($part in 'power_core','rotor') {
    forma eval --strict --scene --out scripts/room_art/library/$part.glb scripts/room_art/library/$part.forma
}
& C:/dev/Blender/blender.exe -b --factory-startup --python-exit-code 1 --python scripts/tools/power_cores.py
python scripts/tools/room_env.py lz_generator
~~~
