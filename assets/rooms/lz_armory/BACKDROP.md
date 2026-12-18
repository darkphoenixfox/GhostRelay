# Armory (`lz_armory`)

Act I, The Lazaret. Draft room (D-290): primitives only, ready for its backdrops.

**In play:** A reward room: ammunition and healing.

## The room

A small armory: steel gun racks (mostly empty), ammunition crates, a workbench with a vice, body armour hanging on hooks. One caged ceiling lamp.

Size: 7.0 m wide (x) by 9.8 m deep (z), walls 3.0 m high. North is the far wall (z = -4.9), south the near wall (z = +4.9).

Doors:
- to **Security wing**: a door

Not part of the backdrop (3D models drawn live over it, listed in ToDo): enemies, pickups, and meshes (cardboard_box, crate).

## Camera a

From (-3.2, 2.75, 0.0) looking at (-1.182, 0.6, -2.249), field of view 60 degrees vertical, 1920x1080.

From high over the middle of the west wall, looking north-east: the gun racks on the north wall, the vests on hooks on the east wall.

In view, nearest first:
- body armour vests hanging on hooks (right, 5.0 m)
- steel gun racks along the north wall, mostly empty (centre, 5.6 m)

## Camera b

From (3.2, 2.75, 4.6) looking at (1.176, 0.6, 2.356), field of view 60 degrees vertical, 1920x1080.

From high in the south-east corner, looking north-west: the ammunition crates in the foreground, the workbench, the door to security on the west wall.

In view, nearest first:
- a door (right, 1.8 m)
- body armour vests hanging on hooks (right, 4.0 m)
- a workbench with a vice and tools (left, 5.6 m)
- steel gun racks along the north wall, mostly empty (right, 8.4 m)

## Paint notes

- Keep the greybox framing: the depth map (`cam_<id>_depth.png`) is made from these primitives, so walls, floor and large furniture must stay where they are. Detail, texture, dirt and light are free.
- Doors are painted closed; the door transition shows them opening.
- Glass props (see-through) need the glass layer in the PSD (D-042).
