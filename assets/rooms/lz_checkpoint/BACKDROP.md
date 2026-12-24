# Orison checkpoint (lz_checkpoint)

Act I, The Lazaret. The 7 m inspection hall keeps the original floor outline and three links. The upper galleries are scenic. The playable floor stays at ground level.

## Movement and encounter

North B3 enters under the west mezzanine. Walk along the shutter side of the baggage conveyor and through either security arch. From East B3, take the wide aisle east of the destroyed turret. Keep both paths clear for the full player capsule. The lift lobby door is west of reception. The shutter with three red lights stays closed.

The first camera that frames the white Alter Ego spawn starts the cinematic and music. Defeat her, then operate gate_controls beside the turret to unlock the lift lobby. The legacy bodies block keeps the original 2 by 1 m combat footprint at (0.873, 1.73). Its gun, ammunition and tripod are static. Godot supplies the damaged receiver's fire, smoke and sparks, two seated guards, the chair and the ammunition pickup. Leave the pre-rendered reveal movie independent of room art.

## Views

- Entry and Queue cut through the west wall under the gallery to keep the player in front of the metal detectors.
- C faces the entrance and keeps the boss off camera during the south approach.
- B shows the screening lane, barricade, reception and Orison sign together.
- A covers reception. The Lift camera takes over inside the west alcove from both A and Queue. Keep it on the room side of the west wall so the lift door stays visible when the player interacts.
- Fight provides overhead coverage between the scanner lane and the east aisle.

## Rebuild

Save the room in the editor. Keep the two lintels centred over their posts, and the gallery pieces above head height with blocking disabled. The booth, banner, columns, arches, luggage scanner, kiosks, cases, barricade and gallery dimensions live in spec.json. The checkpoint facility in scripts/room_art/checkpoint.py adds trim, glass, localized damage and seeded debris. The director's checkpoint.png supplies the display inserts. The sign and its light falloff share orison.py with the other corporate marks.

Render Final in Backdrops and install the complete job including all camera depths and door portraits. Alternatively, run the following from the project root using an unused job ID.

```powershell
python scripts/room_art/batch.py --job inspection01 --final lz_checkpoint
Push-Location editor
node --import tsx server/src/installArt.ts lz_checkpoint inspection01
Pop-Location
python scripts/tools/room_env.py lz_checkpoint --force
powershell -ExecutionPolicy Bypass -File scripts/test.ps1
```
