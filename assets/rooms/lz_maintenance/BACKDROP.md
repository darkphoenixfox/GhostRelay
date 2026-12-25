# Maintenance passage (`lz_maintenance`)

Act I, The Lazaret. Compiled facility pass, pending director review.

**In play**  Rest at the relay or take the maintenance shortcut down to the pharmacy.

## The room

Amber light falls across the grated sump. Pipes and a recessed panel line the west side. The relay equipment casts cyan light beside them. A short bank of lockers leaves the eastern passage clear.

The floor spans 7.23 m east to west and 5.8 m north to south. The walls are 3 m high. North is negative z. Coordinates are in metres.

### Exits

- **B3 north corridor** at (-0.715, -2.625)
- **B3 east corridor** at (3.34, 0)
- **Pharmacy store** via the open floor hatch at (-2.5, -2.45). Approach from the south and return at (-2.5, -1.4).

Leave enemies and pickups out of the painting. The game also draws `bucket`, `gas_canister`, `relay_chair`, `relay_node`, `relay_tank`.

## Camera a

From (0.38, 2.85, 3.75) looking at (0.11, 0.556, -1.366), field of view 63.4 degrees vertical. Render colour at 2560x1440 against the registered 1920x1080 depth grid.

Distinguish the two north accesses. The western one descends to the pharmacy, the other returns to the north corridor.

In view, nearest first

- grate (center, 4.4 m)
- ducts e (right, 4.8 m)
- B3 east corridor door (right, 5.2 m)
- pipes w (left, 5.4 m)
- lockers (right, 6.7 m)
- alcove (left, 6.8 m)
- B3 lift (center, 6.9 m)
- B4 pharmacy hatch with yellow handrails (left, 7.4 m)

## Camera b

From (0.75, 2.84, -3.42) looking at (0.227, 0.549, 1.564), field of view 62.6 degrees vertical. Render colour at 2560x1440 against the registered 1920x1080 depth grid.

Look over the grate to the chair and tank area. Keep the route to the east corridor clear.

In view, nearest first

- B3 lift (right, 2.3 m)
- lockers (left, 3.5 m)
- ducts e (left, 4.3 m)
- B3 east corridor door (left, 4.8 m)
- grate (center, 4.8 m)
- alcove (right, 4.9 m)
- pipes w (right, 5.4 m)

## Paint notes

- Keep the render and its depth map aligned. Preserve the floor outline, wall edges and furniture silhouettes.
- Show functional doors closed and keep their thresholds clear.

## Act I visual target

[ImageGen study for camera a](../../../scripts/room_art/library/inset_study_maintenance.png)

Maintenance. A squat pump room with two closely spaced doors at back left, a side exit on right. Huge insulated pipework and red handwheels down left side, a luminous cyan relay chair in a service alcove. Grated rectangular sump midfloor with an oily wet edge, slim tall grey lockers along right, warning yellow edge paint, industrial gauges and hot amber practical lighting.

Keep the pharmacy descent and its yellow posts. Keep the relay tank and respawn in the southwest, with the chair lit separately by the northeast lockers. Place pressure gauges and return valves by the west risers, with oily seepage only against the sump.

Rebuild with the [room art compiler](../../../scripts/room_art/README.md). The editor owns camera framing and lighting. The service_routes module adds fixed detail. Its open_hatch function cuts the floor tiles and underlay inside the door_lz_pharmacy blocker and builds the shaft, ladder and raised lid. Keep the interaction zone outside the south rim. Refresh the guides, compile both views with depth, install the final job and rebuild env.png.

## Geometry and dressing

Keep the pump_skid footprint aligned with the return motor. Its housing and valve are built around the editor prop. The relay canopy sits behind the rest chair. Preserve the ladder opening, canister and southern tank access. Rebuild with the service_routes module through the room art compiler. Regenerate projection guides after camera edits.
