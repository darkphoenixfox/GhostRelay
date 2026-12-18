# Service bay (`lz_service`)

Act I, The Lazaret. Draft room (D-290): primitives only, ready for its backdrops.

**In play:** Behind the hall: its fire door to the hall is bolted on this side (a shortcut back to the start).

## The room

A cramped service bay: tool racks, a parked electric cart, coolant pipes running east into the pump room.

Size: 5.7 m wide (x) by 9.5 m deep (z), walls 3.0 m high. North is the far wall (z = -4.75), south the near wall (z = +4.75).

Doors:
- to **Hall**: a door (starts locked)
- to **B4 east service corridor**: a door

Not part of the backdrop (3D models drawn live over it, listed in ToDo): enemies, pickups, and meshes (none).

## Camera a

From (-2.55, 2.75, 0.0) looking at (-0.529, 0.6, -2.246), field of view 60 degrees vertical, 1920x1080.

In view, nearest first:
- a shut door to the coolant pumps: a plant room door, welded (right, 3.9 m)
- tool racks against the east wall (right, 4.9 m)
- a door (centre, 5.9 m)

## Camera b

From (2.55, 2.75, 4.45) looking at (0.523, 0.6, 2.209), field of view 60 degrees vertical, 1920x1080.

In view, nearest first:
- a shut door to the coolant pumps: a plant room door, welded (right, 3.5 m)
- a parked electric service cart (centre, 4.6 m)
- tool racks against the east wall (right, 5.0 m)
- a door (centre, 6.2 m)
- a door (right, 7.2 m)

## Paint notes

- Keep the greybox framing: the depth map (`cam_<id>_depth.png`) is made from these primitives, so walls, floor and large furniture must stay where they are. Detail, texture, dirt and light are free.
- Doors are painted closed; the door transition shows them opening.
- Glass props (see-through) need the glass layer in the PSD (D-042).
