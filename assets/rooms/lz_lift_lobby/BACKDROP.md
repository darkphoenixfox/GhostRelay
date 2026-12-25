# Lift lobby (`lz_lift_lobby`)

Act I, The Lazaret. Compiled facility pass, pending director review.

**In play**  A Termininja guards the lift while a Containment Officer watches the checkpoint entrance. Biobank evacuation mode requires the lift key and the sealed data core. The scanner directs the player to B4 Decontamination if the core is missing.

## The room

A cold waiting area with a west-wall bench and an evacuation map. A heavy gated lift occupies the south wall, its amber switch beside the doors. A cylindrical metal planter stands empty near the checkpoint entrance.

The floor spans 8 m east to west and 4.09 m north to south. The walls are 3 m high. North is negative z. Coordinates are in metres.

### Exits

- **Orison checkpoint** at (3.725, 0)
- **Lift shaft** at (-2, 1.77) (initially locked)

Leave enemies and pickups out of the painting. The game also draws `cardboard_box`, `trash_can`.

## Camera a

From (2.65, 2.68, -1.23) looking at (-1.947, 0.51, 0.172), field of view 47.3 degrees vertical. Render colour at 2560x1440 against the registered 1920x1080 depth grid.

Draw attention to the actual lift opening and switch beside the waiting bench.

In view, nearest first

- key switch (left, 4.8 m)
- lift doors (left, 5.8 m)
- Lift shaft door (left, 5.8 m)
- map (center, 6.8 m)
- benches (center, 6.9 m)

## Camera b

From (-2.65, 2.5, 0.58) looking at (1.991, 0.257, -0.064), field of view 50.4 degrees vertical. Render colour at 2560x1440 against the registered 1920x1080 depth grid.

Show the checkpoint return door between the waiting area and the empty metal planter.

In view, nearest first

- lift doors (right, 2.0 m)
- key switch (right, 2.6 m)
- empty planter (right, 6.4 m)
- Orison checkpoint door (center, 6.8 m)

## Paint notes

- Keep the render and its depth map aligned. Preserve the floor outline, wall edges and furniture silhouettes.
- Show functional doors closed and keep their thresholds clear.

## Act I visual target

[ImageGen study for camera a](../../../scripts/room_art/library/inset_study_lift_lobby.png)

Lift Lobby. Long shallow waiting area. A heavy gated industrial elevator with glowing amber key switch at left of far wall. Number B3, evacuation map above steel bench on adjacent wall, abandoned luggage, evacuation tickets, empty steel planter near checkpoint doorway, soft cold fluorescent light interrupted by amber over lift.

The switch and map must read independently of the lift indicator. Keep the bench ammunition and the combat floor clear. The live box and loose papers mark the abandoned queue.

Rebuild with the [room art compiler](../../../scripts/room_art/README.md). The editor owns camera framing and lighting. The service_routes module adds fixed detail.
