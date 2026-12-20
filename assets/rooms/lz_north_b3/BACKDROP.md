# B3 north corridor (`lz_north_b3`)

Act I, The Lazaret. Painted pass, pending director review.

**In play**  Links the B4 lift, observation, the west corridor, maintenance and the checkpoint.

## The room

White research panels break at the junctions. A security camera hangs by its cable. Frosted door labels and dirty tracks distinguish the five branches.

The floor spans 16 m east to west and 3.2 m north to south. The walls are 3 m high. North is negative z. Coordinates are in metres.

### Exits

- **B4 stairwell** at (-2.4, -1.325) (initially locked)
- **Observation room** at (-7.725, 0)
- **B3 west corridor** at (-6.4, 1.325)
- **Orison checkpoint** at (7.725, 0)
- **Maintenance passage** at (5.1, 1.325)

Leave enemies and pickups out of the painting.

## Camera a

From (0.183, 2.78, -0.82) looking at (-5.248, 0.01, 0.385), field of view 46.1 degrees vertical. Render colour at 2560x1440 against the registered 1920x1080 depth grid.

Show observation at the west end and the nearby turn into the west corridor.

In view, nearest first

- B4 lift (right, 3.2 m)
- camera (right, 3.3 m)
- B3 west corridor door (center, 7.2 m)
- Observation room door (center, 8.4 m)

## Camera b

From (-5.517, 2.55, 0.58) looking at (-0.043, 0.055, -0.273), field of view 44.4 degrees vertical. Render colour at 2560x1440 against the registered 1920x1080 depth grid.

Keep the stairwell threshold readable across the junction.

In view, nearest first

- camera (left, 3.2 m)
- B4 lift (left, 4.0 m)
- B3 ladder (right, 10.8 m)
- Orison checkpoint door (center, 13.6 m)

## Camera c

From (-0.183, 2.78, -0.38) looking at (5.315, 0.084, 0.179), field of view 44.8 degrees vertical. Render colour at 2560x1440 against the registered 1920x1080 depth grid.

Show the checkpoint straight ahead with the maintenance turn on the right.

In view, nearest first

- B3 ladder (right, 5.9 m)
- Orison checkpoint door (center, 8.3 m)

## Paint notes

- Keep the render and its depth map aligned. Preserve the floor outline, wall edges and furniture silhouettes.
- Show functional doors closed and keep their thresholds clear.
