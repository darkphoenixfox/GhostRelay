# B3 north corridor (`lz_north_b3`)

Act I, The Lazaret. Draft room (D-290): primitives only, ready for its backdrops.

**In play:** The top of the stairs: the observation room, the west corridor, maintenance and the checkpoint.

## The room

A clean research corridor gone dark: white panels, glass doors with frosted labels, a security camera hanging by its cable.

Size: 16.0 m wide (x) by 3.2 m deep (z), walls 3.0 m high. North is the far wall (z = -1.6), south the near wall (z = +1.6).

Doors:
- to **B4 stairwell**: a door (starts locked)
- to **Observation room**: a door
- to **B3 west corridor**: a door
- to **Orison checkpoint**: a door
- to **Maintenance passage**: a door

Not part of the backdrop (3D models drawn live over it, listed in ToDo): enemies, pickups, and meshes (none).

## Camera a

From (-7.7, 2.75, 1.3) looking at (-5.563, 0.6, -0.837), field of view 60 degrees vertical, 1920x1080.

In view, nearest first:
- a door (left, 1.6 m)
- a door (right, 1.6 m)
- a security camera hanging by its cable (centre, 4.5 m)
- a door (centre, 5.7 m)
- a door (right, 10.7 m)

## Camera b

From (-2.367, 2.75, -0.3) looking at (0.655, 0.6, -0.3), field of view 60 degrees vertical, 1920x1080.

In view, nearest first:
- a door (centre, 7.0 m)
- a door (centre, 9.4 m)

## Camera c

From (5.333, 2.75, 1.3) looking at (5.333, 0.6, -1.722), field of view 60 degrees vertical, 1920x1080.

## Paint notes

- Keep the greybox framing: the depth map (`cam_<id>_depth.png`) is made from these primitives, so walls, floor and large furniture must stay where they are. Detail, texture, dirt and light are free.
- Doors are painted closed; the door transition shows them opening.
- Glass props (see-through) need the glass layer in the PSD (D-042).
