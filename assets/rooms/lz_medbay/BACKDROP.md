# Medbay (`lz_medbay`)

Act I, The Lazaret. Compiled facility pass, pending director review.

**In play**  The rota note and the cafeteria birthday card give the drug cabinet code, 0417. The cabinet holds a power core.

## The room

Keep the Lazaret wall panels and flooring. A warm backup lamp beside the nursing counter picks out a tray of instruments and a live monitor. Three stained beds stand against the north wall. Torn curtain remnants hang high from ceiling rails. A glass drug cabinet projects from the east wall opposite the entrance. A rota board hangs on the west wall and the nursing counter runs along the south side. Only the south bank by the nursing station is powered. The two broken housings hang over the gaps between beds. Keep the strips and their silhouettes out of baked colour and depth.

The floor spans 7 m east to west and 7 m north to south. The walls are 3 m high. North is negative z. Coordinates are in metres.

### Exits

- **B4 east corridor** at (-3.225, 0)

Leave enemies and pickups out of the painting. The game also draws `iv_stand`, `med_cart`, `stool`.

## Camera a

From (-1.65, 2.13, 3.35) looking at (0.15, 0.88, -1.14), field of view 64 degrees vertical. Render colour at 2560x1440 against the registered 1920x1080 depth grid.

Keep the three bed ends distinct and the aisle across them open. The drug cabinet is on the right.

## Camera b

From (0.36, 2.52, -3.16) looking at (0.096, 0.471, 1.755), field of view 67 degrees vertical. Render colour at 2560x1440 against the registered 1920x1080 depth grid.

Look between the rails toward the nursing counter and the note board beside the exit. Reserve the counter for Blodex.

## Live isolation curtains

Two adjacent light-frost PVC strip meshes span the foot of the beds at z = -1.15. Both shots show the strips. Keep the IV stands at the head of the beds and the two prone zombies in the aisles. Approaching within 63 cm of the curtain wakes the pair. Sky fill is 5%.

The industrial profile sets broken_lights and powered_from_z in metres. Only keep editor lights on the powered side. Rebuild both views with the editor's final room art command and refresh the panorama with `python scripts/tools/room_env.py lz_medbay`.

## Paint notes

- Raised pillows, bedding and service panels can use the space against the north wall. Protect the aisles and foot ends from both cameras. The glass cabinet holds separate bottles behind a keypad and the nursing station leaves the Blodex position clear.
- Show functional doors closed and keep their thresholds clear.
- Keep transparent surfaces on the glass layer and preserve the matching depth behind them.

- Blood below the strip between beds 01 and 02 leads into a fading trail toward the corridor. Preserve the cabinet lock. The locked medicine cabinet has independent backup power for its lettering, buttons and red lock display.
