# B4 stairwell (`lz_stairwell`)

Act I, The Lazaret. Painted pass, pending director review.

**In play**  Restart the generator to bring the B3 lift online.

## The room

Two flights of steel stairs rise along the west and north walls of a tall concrete well. Yellow nosings catch the red emergency light. A fire hose cabinet faces the lower flight. The west flight has collapsed below the elevated exit. Twisted rails and a red crossbar close off the missing steps. The south wall has a split steel lift to B3 beside the B4 corridor door.

The floor spans 8 m east to west and 8.09 m north to south. The walls are 6 m high. North is negative z. Coordinates are in metres.

### Exits

- **B4 north corridor** at (0, 3.77)
- **B3 north corridor** at (1.6, 3.77) (initially locked)

Leave enemies and pickups out of the painting. The game also draws `bucket`, `cardboard_box`.

## Camera a

From (1.62, 4.4, 3.85) looking at (0.363, 0.198, -2.099), field of view 56.2 degrees vertical. Render colour at 2560x1440 against the registered 1920x1080 depth grid.

Show the upper landing and shutter above the dark stair structure. Keep the central floor readable under the stairs.

In view, nearest first

- hose (right, 4.4 m)
- flight (left, 6.1 m)
- flight (center, 7.0 m)
- shutter (right, 7.9 m)
- landing (left, 8.0 m)
- landing support (left, 8.4 m)

## Camera b

From (1.72, 2.57, -3.64) looking at (0.419, 0.139, 2.117), field of view 64.6 degrees vertical. Render colour at 2560x1440 against the registered 1920x1080 depth grid.

Look out from beneath the flight toward the two south thresholds. The B3 lift on the left has a red indicator on standby and cyan when powered. Keep the B4 corridor door on its right.

In view, nearest first

- landing support (right, 3.9 m)
- hose (left, 5.7 m)
- flight (right, 6.9 m)
- B3 lift (center, 7.8 m)
- B4 north corridor door (center, 8.0 m)
- B4 marker (right, 8.4 m)

## Paint notes

- Keep the render and its depth map aligned. Preserve the floor outline, wall edges and furniture silhouettes.
- Show functional doors closed and keep their thresholds clear.
- For the `powered` variant, bring up the white work lights without moving any geometry.
