# Armory (`lz_armory`)

Act I, The Lazaret. Draft room (D-290): primitives only, ready for its backdrops.

**In play:** A reward room: ammunition and healing.

## The room

A small armory: steel gun racks (mostly empty), ammunition crates, a workbench with a vice, body armour hanging on hooks. One caged ceiling lamp.

Size: 5 m wide (x) by 6 m deep (z), walls 3.0 m high. North is the far wall (z = -3.0), south the near wall (z = +3.0).

Doors:
- to **Security wing**: the steel door to security

Not part of the backdrop (3D models drawn live over it, listed in ToDo): enemies, pickups, and meshes (none).

## Camera a

From (-2.15, 2.75, 2.7) looking at (0.6, 0.7, -2.1), field of view 60 degrees vertical, 1920x1080.

From the door's corner: gun racks on the north wall, the workbench on the left, ammunition crates on the right, vests on hooks; one caged lamp.

In view, nearest first:
- the steel door to security (left, 2.6 m)
- olive ammunition crates (right, 3.4 m)
- body armour vests hanging on hooks (right, 5.2 m)
- steel gun racks along the north wall, mostly empty (centre, 6.0 m)

## Paint notes

- Keep the greybox framing: the depth map (`cam_<id>_depth.png`) is made from these primitives, so walls, floor and large furniture must stay where they are. Detail, texture, dirt and light are free.
- Doors are painted closed; the door transition shows them opening.
- Glass props (see-through) need the glass layer in the PSD (D-042).
