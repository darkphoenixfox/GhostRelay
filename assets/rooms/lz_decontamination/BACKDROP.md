# Decontamination (`lz_decontamination`)

Act I, The Lazaret. Compiled facility pass, pending director review.

**In play**  Use the wall control and collect the data core from the case before leaving B4.

## The room

Coming from the Tank Room I can see the purge switch and hanging suits, but I have to pass the strip curtain to see inside the case.

Red emergency strips run across the narrow metal airlock. Two stainless basins sit beneath the inspection light on the west wall. The two suit rails hang on the east wall. Leave the passage between them clear. Six pressure outlets connect to vertical pipes on the walls. Edge drains follow the passage between the numbered doors. A cold lamp picks out the purge control.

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

From (0.41, 1.15, 0.04) looking at (-0.06, 1.01, -4.4), field of view 56 degrees vertical. Render colour at 2560x1440 against the registered 1920x1080 depth grid.

The low reverse view faces door 03. The active face of the control panel is on the left. Leave space by the far door for the case.

## Camera c

From (-1.23, 2.77, -6.62) looking at (0.12, 0.64, -6.5), 72 degrees vertical. Keep door 03 on the left, the case against the far wall and the live curtain on the right. B holds until z = -5.36 on entry. C holds until z = -5.13 on return. The worker starts down on the B4 side and wakes at the controls.

## Rebuilding the washbay

The compiler uses `scripts/room_art/washbay.py` and the room profile. To update the bowl run `forma eval --scene --strict --out scripts/room_art/library/wash.glb scripts/room_art/library/wash.forma`. Rebuild the live curtain with `blender -b --factory-startup --python scripts/tools/pvc_strips.py`. Keep it out of the baked depth and paintings. The curtain at z = -5.22 parts in play and cuts away near Camera A.

## Paint notes

- Keep the render and its depth map aligned. Preserve the floor and walls. Check raised details against walkable space from every camera with the clearance overlay.
- Show functional doors closed and keep their thresholds clear.
