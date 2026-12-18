# Lift shaft (`lz_exit_shaft`)

Act I, The Lazaret. Draft room (D-290): primitives only, ready for its backdrops.

**In play:** The end of the act: the lift climbs to Lowtide.

## The room

Inside a service lift car: scratched steel walls, a control panel, a grille ceiling with the shaft above, a single caged light.

Size: 4.0 m wide (x) by 4.0 m deep (z), walls 3.0 m high. North is the far wall (z = -2.0), south the near wall (z = +2.0).

Doors:
- to **Lift lobby**: a door

Not part of the backdrop (3D models drawn live over it, listed in ToDo): enemies, pickups, and meshes (none).

## Camera a

From (-1.7, 2.75, 1.7) looking at (0.346, 0.6, -0.523), field of view 60 degrees vertical, 1920x1080.

From high in the south-west corner, looking north-east: Inside the lift car from a top corner: scratched steel walls, the control panel, the grille ceiling.

In view, nearest first:
- a shut door to the north corridor: welded shut (right, 1.7 m)
- a door (centre, 4.1 m)
- the lift's control panel (centre, 4.4 m)

## Paint notes

- Keep the greybox framing: the depth map (`cam_<id>_depth.png`) is made from these primitives, so walls, floor and large furniture must stay where they are. Detail, texture, dirt and light are free.
- Doors are painted closed; the door transition shows them opening.
- Glass props (see-through) need the glass layer in the PSD (D-042).
