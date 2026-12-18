# Security wing (`lz_security`)

Act I, The Lazaret. Draft room (D-290): primitives only, ready for its backdrops.

**In play:** The armory (3091) and the captain's safe (1206) with the lift key.

## The room

The security office: a bank of CCTV monitors on the north wall showing static and empty corridors, a long desk with a console, the captain's wall safe with a keypad, a holding cell with bars in the corner, an Orison logo on the wall. Harsh white light, some monitors casting blue.

Size: 8 m wide (x) by 7 m deep (z), walls 3.0 m high. North is the far wall (z = -3.5), south the near wall (z = +3.5).

Doors:
- to **B3 research lab**: the reinforced door to the lab
- to **Armory**: a steel door with a keypad: ARMORY (starts locked)
- to **Maintenance passage**: a service door marked MAINTENANCE
- to **Orison checkpoint**: a heavy door to the checkpoint

Not part of the backdrop (3D models drawn live over it, listed in ToDo): enemies, pickups, and meshes (office_chair, trash_can).

## Camera a

From (-3.7, 2.75, 3.2) looking at (-1.563, 0.6, 1.063), field of view 60 degrees vertical, 1920x1080.

From the south-west corner looking north-east: the holding cell beside the camera, the console desk under the CCTV wall, the reinforced door to the lab in the west wall.

In view, nearest first:
- a holding cell of steel bars in the south-west corner, its door open (centre, 1.7 m)
- the reinforced door to the lab (left, 3.2 m)
- a service door marked MAINTENANCE (right, 4.1 m)
- the monitors' glow (left, 6.0 m)
- the captain's wall safe with a keypad (right, 6.0 m)
- a wall bank of CCTV monitors, some showing static, some empty corridors (left, 6.1 m)
- the long console desk (centre, 6.4 m)
- a steel door with a keypad: ARMORY (right, 7.2 m)
- a heavy door to the checkpoint (centre, 8.4 m)

## Camera b

From (3.7, 2.75, 3.2) looking at (1.563, 0.6, 1.063), field of view 60 degrees vertical, 1920x1080.

From the south-east corner looking north-west: the CCTV monitors (one sparking), the Orison logo, the checkpoint door in the north wall, the armory door and the captain's safe on the east wall.

In view, nearest first:
- the captain's wall safe with a keypad (right, 1.5 m)
- a service door marked MAINTENANCE (left, 1.8 m)
- a steel door with a keypad: ARMORY (right, 2.7 m)
- a holding cell of steel bars in the south-west corner, its door open (left, 5.4 m)
- a heavy door to the checkpoint (right, 5.4 m)
- the monitors' glow (centre, 6.6 m)
- a wall bank of CCTV monitors, some showing static, some empty corridors (centre, 6.7 m)
- the long console desk (centre, 7.0 m)
- the reinforced door to the lab (centre, 7.8 m)

## Camera fight

From (0.0, 2.85, 3.3) looking at (0.0, 0.6, -0.502), field of view 72 degrees vertical, 1920x1080. A fight camera: used while fighting in its zone (the room's middle), so it shows the whole floor from high up.

High over the middle of the south wall, wide: the whole floor at once, for fights. The desk, the monitors, the cell and every door.

In view, nearest first:
- a steel door with a keypad: ARMORY (right, 3.7 m)
- the reinforced door to the lab (left, 4.6 m)
- the Orison logo on the wall (centre, 6.0 m)
- the monitors' glow (centre, 6.0 m)
- the long console desk (centre, 6.2 m)
- a wall bank of CCTV monitors, some showing static, some empty corridors (centre, 6.2 m)
- a heavy door to the checkpoint (right, 6.7 m)

## Paint notes

- Keep the greybox framing: the depth map (`cam_<id>_depth.png`) is made from these primitives, so walls, floor and large furniture must stay where they are. Detail, texture, dirt and light are free.
- Doors are painted closed; the door transition shows them opening.
- Glass props (see-through) need the glass layer in the PSD (D-042).
