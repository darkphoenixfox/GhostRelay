# Security wing (`lz_security`)

The west wall holds eight CCTV feeds and an L-shaped duty station. The captain's clue stays on the desk. Armory access uses 3091 and the safe beside the cell uses 1206 for the lift key. Keep the route past the west end of the barred partition open to the armory.

## Holding cell

Fixed grilles wrap from the armory passage to the safe. Render them in colour and depth. The cot is against the side bars. A custody form on the back bench can be read and kept in Notes. The door starts closed and unlocked. On interaction it slides 1.14 m left along the outside rail and remains open. Keep the parked leaf aligned with the left fixed panel. Godot draws it and the two desk chairs.

## Rebuild

Save the room in the editor and render all five cameras together. A frames the CCTV wall and cell, B faces intake, fight covers the shared aisle, door covers the armory approach, and cell looks over the bench. The industrial profile uses scripts/room_art/custody.py and the supplied inset_custody.png for display and sign artwork.

After changing the gate, rebuild from the repository root and import with Godot.

```powershell
& C:/Users/Phoenixfox/dev/forma/target/release/forma.exe eval --strict --scene --out scripts/room_art/library/custody.glb --render temp/room-art/custody.png scripts/room_art/library/custody.forma
python scripts/tools/custody_gate.py
```
