# Kitchen (`lz_kitchen`)

Act I, The Lazaret. Compiled facility pass, pending director review.

**In play**  A Grey brute guards a power core and Blodex.

## The room

A stainless prep island runs north to south, facing a bank of hobs under an extractor. Cold light leaks around the freezer seal on the east wall. The damaged screen hangs just off the island's east edge. A blood pool below the cutting board leads into fading prints toward the cafeteria door. Opposite the range the wash station has a twin basin and a knife rack. The aisle stays open around the island.

The floor spans 6 m east to west and 8 m north to south. The walls are 3 m high. North is negative z. Coordinates are in metres.

### Exits

- **Cafeteria** at (2.725, 0)

Keep the brute, pickups, torn screen, fire, smoke, bucket, cardboard box and stool in the game layer. Keep the south end of the island clear for Blodex and the floor by the east bulkhead clear for the power core.

## Camera a

From (0.72, 2.14, 3.04) looking at (-0.18, 0.83, -1.57), field of view 62 degrees vertical. Frame the stove, extractor and freezer, with the prep island in the foreground.

## Camera b

From (0.66, 2.38, -3.015) looking at (-0.12, 0.58, 1.55), field of view 67 degrees vertical. Keep the wash station, cafeteria door and route around the island legible.

## Build notes

- Preserve the Act I wall finish, steel worktops and sliding cafeteria door. The freezer, hob, wash light and overhead strip drive the scene with 5% character sky fill.
- Use the editor's final room art command for both cameras. Refresh the reflections with `python scripts/tools/room_env.py lz_kitchen`. The detail pass in `scripts/room_art/commissary.py` uses the supplied galley image in `scripts/room_art/library/inset_commissary.png` for equipment faces. Keep its 1344 x 756 framing.
- To rebuild the separate nonblocking screen, run `blender -b --factory-startup --python scripts/tools/pvc_strips.py -- --torn` from the repository root and reimport the GLB in Godot. Reposition the screen, stool and pickup together if moving the island.

Use `["blood_steps", "floor", start_x, 0, start_z, end_x, end_z, count, strength]` in the room profile to lay out alternating prints. Specify the centreline in metres in the direction of travel. Use approximately 0.6 m between steps. The compiler derives the toe direction, mirrors alternate soles and fades the trail.
