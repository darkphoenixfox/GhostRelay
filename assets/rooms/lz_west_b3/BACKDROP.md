# B3 west corridor (`lz_west_b3`)

Act I, The Lazaret. Compiled facility pass, pending director review.

**In play**  Connects the north junction to research, the dorms and the server room.

## The room

White wall panels and handrails follow the long corridor. A torn strip of insulation clings to the east ceiling edge. The records door at the south end is sealed.

The floor spans 3.2 m east to west and 16.8 m north to south. The walls are 3 m high. North is negative z. Coordinates are in metres.

### Exits

- **B3 north corridor** at (0, -8.125)
- **B3 research lab** at (-1.325, -2.5)
- **Staff dorms** at (-1.325, 5.9)
- **Server room** at (1.325, 4.9)

Leave enemies and pickups out of the painting.

## Camera a

From (-0.82, 2.78, -1.35) looking at (0.266, 0.235, -6.241), field of view 45.1 degrees vertical. Render colour at 2560x1440 against the registered 1920x1080 depth grid.

Read the north junction at the end of the run with the laboratory branch nearby.

In view, nearest first

- B3 research lab door (left, 2.2 m)
- B3 north corridor door (center, 7.3 m)

## Camera b

From (-0.84, 1.56, 2.85) looking at (0.19, 0.67, -2.08), field of view 46 degrees vertical. Render colour at 2560x1440 against the registered 1920x1080 depth grid.

Show the lab threshold on the west wall from beneath the intact ceiling.

## Camera c

From (-0.38, 2.78, -2.85) looking at (0.122, 0.86, 2.088), field of view 43.7 degrees vertical. Render colour at 2560x1440 against the registered 1920x1080 depth grid.

Use the damaged overhead panel as a landmark on the way to the dorms.

In view, nearest first

- Server room door (center, 8.2 m)
- Staff dorms door (right, 9.0 m)
- sealed records access (center, 11.3 m)

## Camera d

From (-0.38, 2.5, 1.35) looking at (0.122, 0.304, 6.288), field of view 42.7 degrees vertical. Render colour at 2560x1440 against the registered 1920x1080 depth grid.

Frame the dorm and server entrances opposite each other before the sealed records door.

In view, nearest first

- Server room door (left, 4.3 m)
- Staff dorms door (right, 4.9 m)
- sealed records access (center, 7.2 m)

## Paint notes

- Show the sealed records entrance as solid double doors with a red reader and a matching red light above.
- Keep the render and its depth map aligned. Preserve the floor outline, wall edges and furniture silhouettes.
- Show functional doors closed and keep their thresholds clear.

## Act I visual target

[ImageGen study for camera c](../../../scripts/room_art/library/inset_study_west_b3.png)

West B3. Long narrow research corridor. Cold white light, white steel wall panels, continuous handrails, sealed records archive door at end. Torn foil faced yellow insulation hanging from exposed right ceiling cable tray and chunks below. Color coded direction signs DORMS and SERVER, bundled exposed wiring.

Use the east cable bay for the foil tear and floor fragments. Keep the existing west dorms and east server doors. The shot looks south, which reverses their screen positions relative to the concept.

Rebuild with the [room art compiler](../../../scripts/room_art/README.md). The editor owns camera framing and lighting. The service_routes module adds fixed detail.
