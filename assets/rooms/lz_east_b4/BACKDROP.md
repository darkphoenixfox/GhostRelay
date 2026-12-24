# B4 east service corridor (`lz_east_b4`)

Act I, The Lazaret. Chilled-water return, interrupted repair.

**In play**  Connects the north junction to the generator room and the service bay shortcut.

## The room

Bare concrete, sweating pipes and cable trays replace the clinical panels. Reflections collect in a shallow puddle below a leaking joint. Keep the long floor strip free of debris.

The floor spans 3.2 m east to west and 24.71 m north to south. The walls are 3 m high. North is negative z. Coordinates are in metres.

### Exits

- **B4 north corridor** at (0, -12.08)
- **Generator room** at (-1.325, -0.055)
- **Service bay** at (0, 12.08)

The game draws the worker, specimen carrier and movable bucket.

## Sightlines

Coming from Service, I can see the red return alarm but I have to pass the cart and the leaking joint before I can tell which door leads to the generator.

- A frames the cold north threshold and specimen spill.
- B keeps a low sightline toward the worker with red light crossing the passage.
- C shows the generator opposite the water shutter.
- D is a close cut under the broken flange, looking toward Service.
- E holds the approach to the Service Bay.

## Rebuild

Save the room in the editor. Keep the cart footprint clear of the drains and the full central lane open. The rupture emitter positions the pipe end, rings and runoff mesh. Move the mist, vapor, bucket and ambience with it if relocating the leak. The deck, valve stations, distribution panels and light housings are assembled in scripts/room_art/utilities.py with the Service Bay trolley and East B3 coolant assembly. The editor lights drive both actors and the bake.

Refresh guides with build_room.py --renders-only, then use scripts/room_art/README.md for the final batch, install and environment refresh. Install all five reflect_runoff masks alongside art depth, including black masks for angles outside the spill. Verify the low shot and the cart approach from both directions.
