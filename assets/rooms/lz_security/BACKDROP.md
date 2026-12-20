# Security wing (`lz_security`)

Act I, The Lazaret. Painted pass, pending director review.

**In play**  The armory keypad takes 3091. The captain's safe holds the lift key and opens with 1206.

## The room

A bank of CCTV monitors casts blue static across the north console. The armory door is west of the desk. A barred holding cell occupies the southwest corner across from a recessed wall safe.

The floor spans 7.23 m east to west and 11 m north to south. The walls are 3 m high. North is negative z. Coordinates are in metres.

### Exits

- **B3 east corridor** at (3.34, 0)
- **Armory** at (-3.34, -3.5) (initially locked)

Leave enemies and pickups out of the painting. The game also draws `dispatch_desk`, `booking_desk`, `office_chair`, `trash_can`.

## Camera a

From (0.64, 2.86, 3.49) looking at (0.083, 0.081, -2.757), field of view 64 degrees vertical. Render colour at 2560x1440 against the registered 1920x1080 depth grid.

Give the console and armory approach separate silhouettes under the CCTV glow.

In view, nearest first

- B3 east corridor door (right, 4.9 m)
- Armory door (left, 8.4 m)
- desk (center, 8.5 m)
- monitor glow (center, 8.7 m)
- monitors (center, 8.9 m)
- logo (center, 9.0 m)

## Camera b

From (0.7, 2.73, -3.56) looking at (0.082, 0.087, 2.758), field of view 63.4 degrees vertical. Render colour at 2560x1440 against the registered 1920x1080 depth grid.

Look south between the wall safe and the holding cell. Leave the center open for the guard encounter.

In view, nearest first

- B3 east corridor door (left, 4.9 m)
- safe (left, 7.4 m)
- cell (right, 8.5 m)

## Camera fight

From (1, 2.83, 6.2) looking at (0.267, -0.293, 0.009), field of view 53.9 degrees vertical. Render colour at 2560x1440 against the registered 1920x1080 depth grid. Combat view.

Show the approaches from the office entrance to the console and both sides of the central floor.

In view, nearest first

- safe (right, 4.3 m)
- cell (left, 4.6 m)
- B3 east corridor door (right, 6.9 m)
- Armory door (left, 10.9 m)
- desk (center, 11.1 m)
- monitor glow (center, 11.4 m)
- monitors (center, 11.6 m)
- logo (center, 11.7 m)

## Paint notes

- Keep the render and its depth map aligned. Preserve the floor outline, wall edges and furniture silhouettes.
- Show functional doors closed and keep their thresholds clear.
