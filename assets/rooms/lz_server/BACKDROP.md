# Server room (`lz_server`)

Act I, The Lazaret. Compiled interior, pending director review.

**In play**  Rest at the relay chair or read the terminal log about the training system.

## The room

Two equipment banks sit side by side along the north wall. Cold air drifts through the cooling grille. A cable cage on the east wall catches blue status lights. A small terminal stands in the northwest corner.

The floor spans 7 m east to west and 7 m north to south. The walls are 3 m high. North is negative z. Coordinates are in metres.

### Exits

- **B3 west corridor** at (-3.225, 0)

Leave enemies and pickups out of the painting. The game also draws `cardboard_box`, `office_chair`, `relay_chair`, `relay_node`, `relay_tank`.

## Camera a

From (-1.85, 1.58, 3.32) looking at (0.24, 1.03, -1.47), vertical FOV 49 degrees. Zone from (-1.58, -3.5) to (3.5, 0.4) in (x, z).

From the west entry, the rack faces lead to the relay cage. Keep the tank door and waking position clear.

## Camera b

From (-1.42, 2.38, -2.36) looking at (0.8, 0.81, 1.81), vertical FOV 57 degrees. Zone from (-1.58, 0.28) to (3.5, 3.5) in (x, z).

Look back from the racks to reveal the chair and cooling grille. Keep the route past the node visible.

## Camera c

From (1.66, 1.9, -0.47) looking at (-2.85, 0.99, 0.1), vertical FOV 65 degrees. Zone from (-3.5, -1.81) to (-1.34, 3.5) in (x, z).

Frame the west return and log terminal between the rack ends and the duct. The relay is still out of view.

## Camera d

From (-2.28, 2.52, 0.07) looking at (-2.79, 0.94, -2.62), vertical FOV 61 degrees. Zone from (-3.5, -3.5) to (-1.34, -1.57) in (x, z).

Look along the gap between the terminal and rack. Cut before the rack hides the player in C.

## Paint notes

- Render at 2560x1440 with registered 1920x1080 depth.
- Keep the render and its depth map aligned. Preserve the floor outline, wall edges and furniture silhouettes.
- Show functional doors closed and keep their thresholds clear.

## Act I visual target

[ImageGen study for camera a](../../../scripts/room_art/library/inset_study_server.png)

Server. Cold dark square data vault. Two broad tall dense banks of vertical equipment racks against far wall, precise pinlights, network wires braided from trays above. Cyan-lit relay chair inside a mesh enclosure right, amber log terminal on left near door. Raised steel perforated floor and low cooling mist, bundled patch cables.

Use the generated diagnostic display at the log terminal. Mesh guards the cable wall behind the live relay equipment, leaving the chair accessible.

Rebuild with the [room art compiler](../../../scripts/room_art/README.md). The editor owns camera framing and lighting. The service_routes module adds fixed detail.

## Geometry and dressing

The diagnostic_wing footprint extends the terminal desk towards the racks. Leave the west approach to the relay chair open under the canopy. Camera A includes the amber workstation, cooling pipework and tank. Rebuild with the service_routes module through the room art compiler. Regenerate projection guides after camera edits.
