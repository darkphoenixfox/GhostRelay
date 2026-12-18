# B3 west corridor (`lz_west_b3`)

Act I, The Lazaret. Draft room (D-290): primitives only, ready for its backdrops.

**In play:** The research lab, the staff dorms and the server room open off it.

## The room

A research corridor: white wall panels, handrails, a burst ceiling panel trailing insulation.

Size: 3.2 m wide (x) by 16.8 m deep (z), walls 3.0 m high. North is the far wall (z = -8.4), south the near wall (z = +8.4).

Doors:
- to **B3 north corridor**: a door
- to **B3 research lab**: a door
- to **Staff dorms**: a door
- to **Server room**: a door

Not part of the backdrop (3D models drawn live over it, listed in ToDo): enemies, pickups, and meshes (none).

## Camera a

From (-1.3, 2.75, -4.2) looking at (0.223, 0.6, -6.81), field of view 60 degrees vertical, 1920x1080.

In view, nearest first:
- a door (centre, 4.4 m)

## Camera b

From (1.3, 2.75, 0.0) looking at (-0.223, 0.6, -2.61), field of view 60 degrees vertical, 1920x1080.

In view, nearest first:
- a door (centre, 3.9 m)
- a door (right, 7.4 m)

## Camera c

From (-1.3, 2.75, 4.2) looking at (0.223, 0.6, 1.59), field of view 60 degrees vertical, 1920x1080.

In view, nearest first:
- a door (left, 5.6 m)
- a door (left, 10.3 m)

## Camera d

From (1.3, 2.75, 8.1) looking at (-0.322, 0.6, 5.551), field of view 60 degrees vertical, 1920x1080.

In view, nearest first:
- a door (right, 3.0 m)
- a door (centre, 3.7 m)
- a door (right, 9.5 m)
- a door (right, 12.8 m)

## Paint notes

- Keep the greybox framing: the depth map (`cam_<id>_depth.png`) is made from these primitives, so walls, floor and large furniture must stay where they are. Detail, texture, dirt and light are free.
- Doors are painted closed; the door transition shows them opening.
- Glass props (see-through) need the glass layer in the PSD (D-042).
