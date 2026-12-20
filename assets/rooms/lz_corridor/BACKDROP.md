# B4 east corridor (`lz_corridor`)

Act I, The Lazaret. Painted pass, pending director review.

**In play**  Connects decontamination, the cafeteria, medbay, morgue and north junction. Runners return after power is restored.

## The room

Red emergency lamps wash white clinical panels and yellow floor stripes. A gurney is parked along the west wall clear of the paired doors. Blood trails north toward a stack of cartons and a small trolley. Ceiling pipes follow the corridor.

The floor spans 3.2 m east to west and 16.8 m north to south. The walls are 3 m high. North is negative z. Coordinates are in metres.

### Exits

- **Decontamination** at (0, 8.125)
- **Cafeteria** at (-1.325, 4.4)
- **Morgue** at (-1.325, -4)
- **Medbay** at (1.325, 4.9)
- **B4 north corridor** at (0, -8.125)

Leave enemies and pickups out of the painting. The game also draws `bucket`, `cardboard_box`, `gas_canister`, `iv_stand`.

## Camera a

From (-0.82, 2.78, -1.35) looking at (0.266, 0.235, -6.241), field of view 45.1 degrees vertical. Render colour at 2560x1440 against the registered 1920x1080 depth grid.

Frame the north junction past the trolley with the morgue approach on the left.

In view, nearest first

- Morgue door (left, 3.2 m)
- sealed lab4b access (right, 3.6 m)
- cart (center, 6.2 m)
- sign b4 (center, 7.0 m)
- B4 north corridor door (center, 7.3 m)

## Camera b

From (0.58, 2.55, 2.85) looking at (-0.187, 0.27, -2.071), field of view 43.6 degrees vertical. Render colour at 2560x1440 against the registered 1920x1080 depth grid.

Use the cartons and the sealed lab door to distinguish the morgue end from the dining end.

In view, nearest first

- gurney (left, 2.8 m)
- blood trail (center, 3.2 m)
- crates (center, 5.9 m)
- sealed lab4b access (right, 6.6 m)
- Morgue door (center, 7.3 m)
- cart (right, 9.8 m)
- B4 north corridor door (center, 11.3 m)

## Camera c

From (-0.38, 2.78, -2.85) looking at (0.122, 0.307, 2.088), field of view 43.7 degrees vertical. Render colour at 2560x1440 against the registered 1920x1080 depth grid.

Follow the floor smear toward the parked gurney, with open space on its east side.

In view, nearest first

- blood trail (center, 4.8 m)
- gurney (right, 5.5 m)
- Cafeteria door (right, 7.5 m)
- Medbay door (center, 8.2 m)
- decontamination door (center, 11.3 m)

## Camera d

From (0.88, 2.55, 1.35) looking at (-0.285, 0.226, 6.232), field of view 44.4 degrees vertical. Render colour at 2560x1440 against the registered 1920x1080 depth grid.

Keep both side doors in view on the approach to decontamination.

In view, nearest first

- gurney (right, 3.0 m)
- Medbay door (left, 3.9 m)
- Cafeteria door (right, 4.2 m)
- decontamination door (center, 7.2 m)

## Paint notes

- Show the sealed Lab 4B entrance as solid double doors with a red reader and a matching red light above.
- Keep the render and its depth map aligned. Preserve the floor outline, wall edges and furniture silhouettes.
- Show functional doors closed and keep their thresholds clear.

Match the dark steel split slider seen from lz_cafeteria. Use twin recessed grips, a cyan header and CAFETERIA on this face.
