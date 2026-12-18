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

Not part of the backdrop (3D models drawn live over it, listed in ToDo): enemies, pickups, and meshes (none).

## Camera a

From (-3.7, 2.75, -3.15) looking at (-0.6, 0.7, 0.84), field of view 60 degrees vertical, 1920x1080.

From the south-east corner: the console desk under the wall of CCTV monitors, the Orison logo, the armory door on the east wall and the checkpoint door on the north wall (left).

In view, nearest first:
- the long console desk (left, 3.3 m)
- the reinforced door to the lab (right, 3.9 m)
- a holding cell of steel bars in the south-west corner, its door open (right, 4.7 m)
- a steel door with a keypad: ARMORY (left, 7.3 m)
- the captain's wall safe with a keypad (left, 8.5 m)
- a service door marked MAINTENANCE (centre, 8.7 m)

## Camera b

From (3.7, 2.75, 3.15) looking at (0.6, 0.7, -0.84), field of view 60 degrees vertical, 1920x1080.

From the north-west looking back: the holding cell in the south-west corner, the captain's wall safe on the east wall, the doors to the lab (west) and to maintenance (south).

In view, nearest first:
- a steel door with a keypad: ARMORY (right, 2.8 m)
- a holding cell of steel bars in the south-west corner, its door open (left, 5.2 m)
- the reinforced door to the lab (left, 6.2 m)
- the Orison logo on the wall (right, 6.2 m)
- the monitors' glow (centre, 7.3 m)
- the long console desk (centre, 7.3 m)
- a wall bank of CCTV monitors, some showing static, some empty corridors (centre, 7.5 m)
- a heavy door to the checkpoint (centre, 8.7 m)

## Paint notes

- Keep the greybox framing: the depth map (`cam_<id>_depth.png`) is made from these primitives, so walls, floor and large furniture must stay where they are. Detail, texture, dirt and light are free.
- Doors are painted closed; the door transition shows them opening.
- Glass props (see-through) need the glass layer in the PSD (D-042).
