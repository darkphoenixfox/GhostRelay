# Server floor (`mt_server_floor`)

Act III, The Mast. Draft room (D-290): primitives only, ready for its backdrops.

**In play:** A relay node (save). The stair up to the top is held shut by a heat lock until the cooling plant runs.

## The room

A server floor grown over: rows of black server racks wrapped in Greywire cable like ivy, cables thick as arms across a raised floor, heat shimmer in the air. A blast door on the north wall with a red HEAT LOCK display; a relay node in a nest of cable on the west wall, glowing cyan. Red warning light and the racks' blue status lights. Variant 'cooled': the shimmer gone, cold blue light, the heat lock display green.

Size: 12 m wide (x) by 12 m deep (z), walls 3.5 m high. North is the far wall (z = -6.0), south the near wall (z = +6.0).

Doors:
- to **Hollow vats**: the stair door down to the vats
- to **Cooling plant**: a plant room door, COOLING, frost on its window
- to **Choir antechamber**: a blast door to the stair up to the top floor, a red HEAT LOCK display beside it (starts locked)

Not part of the backdrop (3D models drawn live over it, listed in ToDo): enemies, pickups, and meshes (cardboard_box, crate, office_chair, relay_node, trash_can).

## Camera a

From (-4.5, 3.25, 5.7) looking at (-4.5, 0.6, 2.589), field of view 60 degrees vertical, 1920x1080.

From high in the south-west corner, looking north: the cables thick as arms across the floor below, then the aisle between the west wall and the first cable-wrapped server row, the relay node glowing cyan in its nest of cable on the west wall (left), the north wall far off. Variant 'cooled': no heat shimmer, cold blue light.

In view, nearest first:
- a plant room door, COOLING, frost on its window (centre, 4.6 m)
- a row of black server racks wrapped in Greywire like ivy, blue status lights under the cable (right, 5.3 m)
- a row of black server racks wrapped in Greywire like ivy, blue status lights under the cable (right, 5.3 m)
- a nest of cable on the west wall around the relay node, glowing cyan (centre, 6.3 m)
- a maintenance terminal (right, 9.5 m)
- a blast door to the stair up to the top floor, a red HEAT LOCK display beside it (right, 10.3 m)

## Camera b

From (-0.75, 3.25, 5.7) looking at (-0.75, 0.6, 2.589), field of view 60 degrees vertical, 1920x1080.

From high over the middle of the south wall, looking north: cables across the floor below, the two rows of black racks wrapped in Greywire like ivy, blue status lights under the cable, and at the far end the blast door with its red HEAT LOCK display. Variant 'cooled': cold blue light, the display green.

In view, nearest first:
- cables thick as arms across the raised floor (centre, 3.3 m)
- a row of black server racks wrapped in Greywire like ivy, blue status lights under the cable (centre, 5.3 m)
- a row of black server racks wrapped in Greywire like ivy, blue status lights under the cable (centre, 5.3 m)
- a row of black server racks wrapped in Greywire like ivy, blue status lights under the cable (right, 5.3 m)
- a nest of cable on the west wall around the relay node, glowing cyan (left, 6.3 m)
- a maintenance terminal (right, 9.5 m)
- a blast door to the stair up to the top floor, a red HEAT LOCK display beside it (centre, 10.3 m)

## Camera c

From (2.5, 3.25, 5.7) looking at (2.5, 0.6, 2.589), field of view 60 degrees vertical, 1920x1080.

From high in the south-east corner, looking north: the racks close on both sides, and the HEAT LOCK display's red glow far off on the left. Variant 'cooled' as above.

In view, nearest first:
- cables thick as arms across the raised floor (left, 3.3 m)
- a row of black server racks wrapped in Greywire like ivy, blue status lights under the cable (centre, 5.3 m)
- a row of black server racks wrapped in Greywire like ivy, blue status lights under the cable (centre, 5.3 m)
- a row of black server racks wrapped in Greywire like ivy, blue status lights under the cable (left, 5.3 m)
- a maintenance terminal (centre, 9.5 m)
- a blast door to the stair up to the top floor, a red HEAT LOCK display beside it (centre, 10.3 m)

## Camera d

From (5.25, 3.25, 5.7) looking at (5.25, 0.6, 2.589), field of view 60 degrees vertical, 1920x1080.

From high in the south-east corner, looking north: the third server row on the left, the cooling plant door on the east wall (right), the maintenance terminal at the far end. Variant 'cooled' as above.

In view, nearest first:
- a row of black server racks wrapped in Greywire like ivy, blue status lights under the cable (centre, 5.3 m)
- a row of black server racks wrapped in Greywire like ivy, blue status lights under the cable (left, 5.3 m)
- a maintenance terminal (centre, 9.5 m)
- a blast door to the stair up to the top floor, a red HEAT LOCK display beside it (left, 10.3 m)

## Paint notes

- Keep the greybox framing: the depth map (`cam_<id>_depth.png`) is made from these primitives, so walls, floor and large furniture must stay where they are. Detail, texture, dirt and light are free.
- Doors are painted closed; the door transition shows them opening.
- Glass props (see-through) need the glass layer in the PSD (D-042).
