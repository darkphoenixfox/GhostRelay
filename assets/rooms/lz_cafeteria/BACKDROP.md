# Cafeteria (`lz_cafeteria`)

Act I, The Lazaret. Compiled facility pass, pending director review.

**In play**  Cross to the kitchen or read the birthday card on the noticeboard for the medbay clue.

## The room

Four tables form two rows on either side of a clear east-west aisle. One weak ceiling light picks out a dropped tray. The two other fixtures have shattered above the south tables. Warm spill picks out the clue and meal counter. A serving counter lines the north wall and a damaged vending machine with a faulty red light stands near the east entrance. A low barricade occupies the southeast corner.

The floor spans 9.07 m east to west and 8 m north to south. The walls are 3 m high. North is negative z. Coordinates are in metres.

### Exits

- **B4 east corridor** at (4.26, 0)
- **Kitchen** at (-4.26, 0)

Leave enemies and pickups out of the painting. The game draws the chairs, the slumped worker, the bin, the utility trolley, the pail and the red electrical bursts. Keep the magazine and the birthday card accessible.

## Camera a

From (3.25, 1.88, -2.67) looking at (-2.22, 0.78, -0.29), field of view 64 degrees vertical. Render colour at 2560x1440 against the registered 1920x1080 depth grid.

Look toward the kitchen door and the cards pinned beside it. Keep the middle aisle uninterrupted.

## Camera b

From (-4.19, 2.38, -1.62) looking at (2.27, 0.28, 0.18), field of view 64 degrees vertical. Render colour at 2560x1440 against the registered 1920x1080 depth grid.

Lead back to the corridor entrance past the vending machine, with the barricade offset from the door.

## Camera fight

From (0.16, 2.69, 6.12) looking at (0.025, 0.24, -0.1), field of view 60.4 degrees vertical. Render colour at 2560x1440 against the registered 1920x1080 depth grid. Combat view.

Show both rows and the lateral escape lanes around the table ends. Leave the chairs to the game.

## Paint notes

The four tables have thin brushed steel tops, corner legs, recessed panels and low crossbars. The gaps beneath them show only floor inside their footprints. Three sealed meal hatches line the wall above the counter. The third is empty. Keep the cracked graphite vending machine, yellow-striped steel barricade and red birthday card consistent between views. The south wall reads MESS / 04. Cyan aisle lights lead between paired sliding doors. Warm light picks out the noticeboard beside the kitchen.

- Test each raised tray and cup against the opposite aisle and the combat view. Keep the magazine position clear on the northeast table. Leave room to pass both ends of the serving canopy.
- Show functional doors closed and keep their thresholds clear.

Match the dark steel split slider in lz_corridor, including the center seam and recessed grips.

- Render the fallen cup, drink spill and wall damage. Leave the staff member on the table to the dynamic mesh layer.

## Rebuild

Run `python scripts/tools/fallen_chair.py` after changing the source chair. Reimport the GLB in Godot. Use the editor's final room art command for all three views, then `python scripts/tools/room_env.py lz_cafeteria`. The industrial profile sets the broken fittings and floor stains. The meal details in mess.py follow the tables. Keep the static red spill, vending trim and neon_fault effect in sync. Sky fill is 5%.
