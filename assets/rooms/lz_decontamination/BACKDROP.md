# Decontamination (`lz_decontamination`)

Act I, The Lazaret. Painted room.

**In play**  Use the wall control and collect the data core from the case before leaving B4.

## The room

Red emergency strips run across the narrow metal airlock. Six pressure outlets connect to vertical pipes on the walls. Edge drains follow the passage between the numbered doors. A cold lamp picks out the purge control.

The floor spans 2.75 m east to west and 9.75 m north to south. The walls are 3 m high. North is negative z. Coordinates are in metres.

### Exits

- **Tank room** at (0, 1.725)
- **B4 east corridor** at (0, -7.475)

Leave enemies and pickups out of the painting. The game also draws `data_case`.

## Camera a

From (-0.05, 2.05, -5.85) looking at (-0.1, 0.45, -0.5), field of view 55 degrees vertical. Render colour at 2560x1440 against the registered 1920x1080 depth grid.

Look south toward door 04. Show the back of the pedestal and the open strip beside it.

In view, nearest first

- decontamination control panel (right, 2.6 m)
- control pedestal (right, 2.9 m)
- tank room door (center, 7.9 m)

## Camera b

From (1.35, 1.05, -0.6) looking at (0.05, 0.9, -4.4), field of view 55 degrees vertical. Render colour at 2560x1440 against the registered 1920x1080 depth grid.

The low reverse view faces door 03. The active face of the control panel is on the left. Leave space by the far door for the case.

In view, nearest first

- decontamination control panel (left, 3.8 m)
- control pedestal (left, 3.9 m)
- door trim (right, 4.3 m)
- B4 corridor door (center, 7.3 m)

## Paint notes

- Keep the render and its depth map aligned. Preserve the floor and walls. Check raised details against walkable space from every camera with the clearance overlay.
- Show functional doors closed and keep their thresholds clear.
