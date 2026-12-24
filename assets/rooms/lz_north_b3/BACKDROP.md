# B3 north corridor (`lz_north_b3`)

Act I, The Lazaret. Compiled facility pass, pending director review.

**In play**  Links the B4 lift, observation, the west corridor, maintenance and the checkpoint.

## The room

The B4 lift faces a north wing directory. An overturned instrument trolley and spilled vials interrupt the route to Observation. The broken north window opens onto the Lowtide lift shaft. The cold inspection light on the lintel catches fractured glass, guide rails and ropes. A caged amber marker lights the east return beside the counterweight. The rest falls into shadow. Two failed ceiling lights leave a gap between the lit ends. A blood trail crosses the broken glass and ends under the red Maintenance threshold.

The floor spans 16 m east to west and 3.2 m north to south. The walls are 3 m high. North is negative z. Coordinates are in metres.

### Exits

- **B4 stairwell** at (-2.4, -1.325) (initially locked)
- **Observation room** at (-7.725, 0)
- **B3 west corridor** at (-6.4, 1.325)
- **Orison checkpoint** at (7.725, 0)
- **Maintenance passage** at (5.1, 1.325)

Leave enemies and pickups out of the painting.

## Camera a

From (0.18, 2.4, -0.79) looking at (-5.24, 0.78, 0.28), field of view 48 degrees vertical. Render colour at 2560x1440 against the registered 1920x1080 depth grid.

Show observation at the west end and the nearby turn into the west corridor.

In view, nearest first

- B4 lift (right, 3.2 m)
- camera (right, 3.3 m)
- B3 west corridor door (center, 7.2 m)
- Observation room door (center, 8.4 m)

## Camera b

From (-5.517, 1.11, 0.75) looking at (-0.043, 0.76, -0.27), field of view 44 degrees vertical. Render colour at 2560x1440 against the registered 1920x1080 depth grid.

Keep the stairwell threshold readable across the junction.

## Camera c

From (0.64, 1.48, 0.24) looking at (5.47, 0.76, -0.07), field of view 48 degrees vertical. Render colour at 2560x1440 against the registered 1920x1080 depth grid.

Show the checkpoint straight ahead with the maintenance turn on the right.

In view, nearest first

- Maintenance door (right, 5.9 m)
- Orison checkpoint door (center, 8.3 m)

## Paint notes

- Keep the render and its depth map aligned. Preserve the floor outline, wall edges and furniture silhouettes.
- Show functional doors closed and keep their thresholds clear.
