# Armory (`lz_armory`)

Act I, The Lazaret. The room measures 7 × 9.8 m with a 3 m ceiling. North is negative Z. Security opens into the southeast aisle.

## Gameplay

The four locked banks along the north wall respond independently to inspection. Keep every stored weapon behind mesh. The shotgun is the only loose firearm. Godot places it, six slugs and Blodex on the west bench and two magazines on the southeast cases. Both silhouette targets are movable. Leave these items and targets out of the baked colour and depth.

## Cameras

- A looks down the two aisles toward the illuminated cages. Keep the two staggered targets clear of the bench silhouette.
- B looks back toward the Security door and the magazine cases.
- C covers the near side of the bench so the pickup is visible before collection.

## Rebuild

Save layout, camera zones, lights and actions in the editor. Render all cameras with the industrial armory profile and install them together with depth. The compiler builds the cases, cages and workstation in `scripts/room_art/armory.py`. The reference atlas supplies the safety posters, monitor and target print.

After changing a Forma source, run these commands from the project root using the installed Forma and Blender binaries.

```powershell
foreach ($id in 'target','cage') {
    & C:/Users/Phoenixfox/dev/forma/target/release/forma.exe eval --strict --scene --out scripts/room_art/library/$id.glb --render temp/room-art/$id.png scripts/room_art/library/$id.forma
}
& C:/dev/Blender/blender.exe -b --factory-startup --python-exit-code 1 --python scripts/tools/armory_target.py
```
