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

From (-5.7, 3.25, -2.0) looking at (-3.436, 0.6, -4.133), field of view 60 degrees vertical, 1920x1080.

From high on the west wall, north of centre, looking east: the cable-wrapped server rows on the right, the blast door with its red HEAT LOCK display on the north wall (ahead, left), the cooling plant door on the east wall, the maintenance terminal far off. Variant 'cooled': no shimmer, cold blue light, the display green.

In view, nearest first:
- a blast door to the stair up to the top floor, a red HEAT LOCK display beside it (centre, 6.6 m)
- the blast door's HEAT LOCK display, red (green in the 'cooled' variant) (centre, 7.0 m)
- a maintenance terminal (right, 9.3 m)

## Camera b

From (5.7, 3.25, 2.0) looking at (3.436, 0.6, -0.133), field of view 60 degrees vertical, 1920x1080.

From high on the east wall, south of centre, looking west: the server rows, the cables thick as arms across the floor on the left, the blast door and its HEAT LOCK display on the right, the relay node glowing cyan in its nest of cable on the far west wall. Variant 'cooled': cold blue light, the display green.

In view, nearest first:
- a row of black server racks wrapped in Greywire like ivy, blue status lights under the cable (centre, 3.1 m)
- a row of black server racks wrapped in Greywire like ivy, blue status lights under the cable (left, 4.7 m)
- a maintenance terminal (right, 5.2 m)
- a row of black server racks wrapped in Greywire like ivy, blue status lights under the cable (left, 6.7 m)
- the blast door's HEAT LOCK display, red (green in the 'cooled' variant) (right, 7.6 m)
- a blast door to the stair up to the top floor, a red HEAT LOCK display beside it (centre, 8.7 m)
- a nest of cable on the west wall around the relay node, glowing cyan (left, 9.0 m)

## Camera c

From (-5.7, 3.25, 5.7) looking at (-3.341, 0.6, 3.673), field of view 60 degrees vertical, 1920x1080.

From high in the south-west corner, looking east: the west server row on the left, the stair door to the vats ahead on the south wall, the cables across the floor, the far rows, the HEAT LOCK display (left) and the cooling plant door far off. Variant 'cooled' as above.

In view, nearest first:
- the stair door down to the vats (right, 4.6 m)
- a row of black server racks wrapped in Greywire like ivy, blue status lights under the cable (centre, 5.8 m)
- cables thick as arms across the raised floor (right, 6.2 m)
- a row of black server racks wrapped in Greywire like ivy, blue status lights under the cable (centre, 7.8 m)
- a row of black server racks wrapped in Greywire like ivy, blue status lights under the cable (centre, 9.5 m)
- a plant room door, COOLING, frost on its window (right, 10.0 m)
- a blast door to the stair up to the top floor, a red HEAT LOCK display beside it (left, 10.5 m)
- a maintenance terminal (centre, 13.3 m)

## Camera fight

From (0.0, 3.35, 5.8) looking at (0.0, 0.6, 1.902), field of view 72 degrees vertical, 1920x1080. A fight camera: used while fighting in its zone (the room's middle), so it shows the whole floor from high up.

A fight camera high over the middle of the south wall, wide, looking north over the whole floor: the cables across the floor below, the three cable-wrapped server rows, the relay node's glowing nest on the left, the terminal on the right, the blast door and its HEAT LOCK display on the far north wall. Variant 'cooled' as above.

In view, nearest first:
- cables thick as arms across the raised floor (centre, 3.3 m)
- a plant room door, COOLING, frost on its window (right, 4.4 m)
- a row of black server racks wrapped in Greywire like ivy, blue status lights under the cable (centre, 5.6 m)
- a row of black server racks wrapped in Greywire like ivy, blue status lights under the cable (left, 5.6 m)
- a row of black server racks wrapped in Greywire like ivy, blue status lights under the cable (right, 5.6 m)
- a nest of cable on the west wall around the relay node, glowing cyan (left, 6.7 m)
- a maintenance terminal (right, 10.0 m)
- the blast door's HEAT LOCK display, red (green in the 'cooled' variant) (centre, 10.6 m)
- a blast door to the stair up to the top floor, a red HEAT LOCK display beside it (centre, 10.9 m)

## Paint notes

- Keep the greybox framing: the depth map (`cam_<id>_depth.png`) is made from these primitives, so walls, floor and large furniture must stay where they are. Detail, texture, dirt and light are free.
- Doors are painted closed; the door transition shows them opening.
- Glass props (see-through) need the glass layer in the PSD (D-042).
