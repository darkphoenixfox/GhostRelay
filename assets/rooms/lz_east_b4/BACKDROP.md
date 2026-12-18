# B4 east service corridor (`lz_east_b4`)

Act I, The Lazaret. Draft room (D-290): primitives only, ready for its backdrops.

**In play:** The back way: the generator room, and the service bay behind the hall.

## The room

A narrow service corridor of bare concrete and pipe runs, cable trays overhead, puddles under dripping joints.

Size: 3.2 m wide (x) by 24.71 m deep (z), walls 3.0 m high. North is the far wall (z = -12.355), south the near wall (z = +12.355).

Doors:
- to **B4 north corridor**: a door
- to **Generator room**: a door
- to **Service bay**: a door

Not part of the backdrop (3D models drawn live over it, listed in ToDo): enemies, pickups, and meshes (bucket).

## Camera a

From (-1.3, 2.75, -7.413) looking at (0.016, 0.6, -10.133), field of view 60 degrees vertical, 1920x1080.

In view, nearest first:
- a door (centre, 5.0 m)

## Camera b

From (1.3, 2.15, -2.471) looking at (-0.136, 0.6, -5.44), field of view 60 degrees vertical, 1920x1080.

In view, nearest first:
- a door (right, 9.0 m)

## Camera c

From (-1.3, 2.75, 2.471) looking at (0.016, 0.6, -0.249), field of view 60 degrees vertical, 1920x1080.

In view, nearest first:
- a door (left, 2.7 m)
- pipe runs along the east wall (right, 2.9 m)
- a shut door to the water treatment: a plant room door, welded (right, 3.8 m)
- a door (left, 12.3 m)

## Camera d

From (1.3, 2.15, 7.413) looking at (-0.136, 0.6, 4.444), field of view 60 degrees vertical, 1920x1080.

In view, nearest first:
- a puddle under a dripping joint (centre, 5.0 m)
- pipe runs along the east wall (right, 5.9 m)
- a shut door to the water treatment: a plant room door, welded (right, 6.4 m)
- a door (centre, 7.7 m)
- a door (right, 17.0 m)

## Camera e

From (-1.3, 2.75, 12.055) looking at (0.093, 0.6, 9.374), field of view 60 degrees vertical, 1920x1080.

In view, nearest first:
- a puddle under a dripping joint (left, 8.6 m)
- a door (left, 9.6 m)
- a shut door to the water treatment: a plant room door, welded (centre, 10.7 m)
- a door (left, 19.1 m)

## Paint notes

- Keep the greybox framing: the depth map (`cam_<id>_depth.png`) is made from these primitives, so walls, floor and large furniture must stay where they are. Detail, texture, dirt and light are free.
- Doors are painted closed; the door transition shows them opening.
- Glass props (see-through) need the glass layer in the PSD (D-042).
