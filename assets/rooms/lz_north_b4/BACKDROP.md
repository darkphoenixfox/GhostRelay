# B4 north corridor (`lz_north_b4`)

Act I, The Lazaret. Draft room (D-290): primitives only, ready for its backdrops.

**In play:** Joins the west corridor, the stairwell, the east service corridor and the pharmacy store.

## The room

A long low service corridor: scuffed linoleum, conduit along the ceiling, fire doors, red emergency light.

Size: 20.63 m wide (x) by 3.2 m deep (z), walls 3.0 m high. North is the far wall (z = -1.6), south the near wall (z = +1.6).

Doors:
- to **B4 east corridor**: a door
- to **B4 stairwell**: a door
- to **B4 east service corridor**: a door
- to **Pharmacy store**: a door (starts locked)

Not part of the backdrop (3D models drawn live over it, listed in ToDo): enemies, pickups, and meshes (cardboard_box).

## Camera a

From (-10.015, 2.75, 1.3) looking at (-7.878, 0.6, -0.837), field of view 60 degrees vertical, 1920x1080.

In view, nearest first:
- a shut door to the coolant plant: a plant room door, welded (left, 1.6 m)
- a door (right, 1.6 m)
- a door (centre, 4.7 m)
- a shut door to the lift shaft: welded shut (right, 8.2 m)
- an abandoned laundry trolley (right, 9.8 m)

## Camera b

From (-4.857, 2.75, -0.3) looking at (-1.835, 0.6, -0.3), field of view 60 degrees vertical, 1920x1080.

In view, nearest first:
- a shut door to the lift shaft: welded shut (centre, 4.7 m)
- a door (centre, 7.8 m)
- an abandoned laundry trolley (centre, 8.9 m)
- a door (centre, 12.0 m)

## Camera c

From (2.579, 2.75, 1.3) looking at (2.579, 0.6, -1.722), field of view 60 degrees vertical, 1920x1080.

In view, nearest first:
- a shut door to the lift shaft: welded shut (left, 3.3 m)

## Camera d

From (10.015, 2.75, 1.3) looking at (7.878, 0.6, -0.837), field of view 60 degrees vertical, 1920x1080.

In view, nearest first:
- a door (left, 1.6 m)
- a door (left, 4.6 m)
- an abandoned laundry trolley (left, 4.7 m)
- a shut door to the lift shaft: welded shut (left, 8.6 m)
- a door (left, 12.0 m)
- a shut door to the coolant plant: a plant room door, welded (left, 13.4 m)

## Paint notes

- Keep the greybox framing: the depth map (`cam_<id>_depth.png`) is made from these primitives, so walls, floor and large furniture must stay where they are. Detail, texture, dirt and light are free.
- Doors are painted closed; the door transition shows them opening.
- Glass props (see-through) need the glass layer in the PSD (D-042).
