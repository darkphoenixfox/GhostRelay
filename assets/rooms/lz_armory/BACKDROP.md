# Armory (`lz_armory`)

Act I, The Lazaret. Draft room (D-290): primitives only, ready for its backdrops.

**In play:** A reward room: ammunition and healing.

## The room

A small armory: steel gun racks (mostly empty), ammunition crates, a workbench with a vice, body armour hanging on hooks. One caged ceiling lamp.

Size: 5 m wide (x) by 6 m deep (z), walls 3.0 m high. North is the far wall (z = -3.0), south the near wall (z = +3.0).

Doors:
- to **Security wing**: the steel door to security

Not part of the backdrop (3D models drawn live over it, listed in ToDo): enemies, pickups, and meshes (cardboard_box, crate).

## Camera a

From (-2.2, 2.75, 0.0) looking at (0.083, 0.6, -1.979), field of view 60 degrees vertical, 1920x1080.

On the west wall at the middle, looking north-east: the gun racks on the north wall, the vests on hooks on the east wall.

In view, nearest first:
- steel gun racks along the north wall, mostly empty (centre, 3.8 m)
- body armour vests hanging on hooks (right, 3.9 m)

## Camera b

From (2.2, 2.75, 2.7) looking at (-0.208, 0.6, 0.874), field of view 60 degrees vertical, 1920x1080.

From the south-east corner looking north-west: the ammunition crates in the foreground, the workbench, the door to security on the west wall.

In view, nearest first:
- a workbench with a vice and tools (centre, 4.4 m)
- steel gun racks along the north wall, mostly empty (right, 5.1 m)
- the steel door to security (centre, 5.3 m)

## Paint notes

- Keep the greybox framing: the depth map (`cam_<id>_depth.png`) is made from these primitives, so walls, floor and large furniture must stay where they are. Detail, texture, dirt and light are free.
- Doors are painted closed; the door transition shows them opening.
- Glass props (see-through) need the glass layer in the PSD (D-042).
