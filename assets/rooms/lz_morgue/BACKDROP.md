# Morgue (`lz_morgue`)

Act I, The Lazaret. Draft room (D-290): primitives only, ready for its backdrops.

**In play:** The third fuse in drawer 7 (the clipboard says so); drawer 3 holds a Grey.

## The room

The Lazaret morgue: a wall of eight square steel body drawers on the west wall, two steel autopsy tables with drains, a hanging scale, a clipboard on a hook, tiled walls in pale green. Very cold, breath-fog light: one surgical lamp over the tables, the rest dark.

Size: 6 m wide (x) by 8 m deep (z), walls 3.0 m high. North is the far wall (z = -4.0), south the near wall (z = +4.0).

Doors:
- to **B4 east corridor**: the steel door to the corridor

Not part of the backdrop (3D models drawn live over it, listed in ToDo): enemies, pickups, and meshes (bucket, med_cart).

## Camera a

From (-2.7, 2.75, 0.0) looking at (-0.501, 0.6, -2.072), field of view 60 degrees vertical, 1920x1080.

From the west wall at the room's middle, looking north-east: the upper body drawers beside the camera, the first autopsy table under the surgical lamp, the north wall's tiles.

In view, nearest first:
- body drawer 6, a square steel door with a handle and a name slot (left, 1.5 m)
- body drawer 2, a square steel door with a handle and a name slot (left, 2.1 m)
- body drawer 5, a square steel door with a handle and a name slot (left, 2.1 m)
- body drawer 1, a square steel door with a handle and a name slot (left, 2.7 m)
- a steel autopsy table with a drain (centre, 4.0 m)
- a clipboard hanging on a hook (right, 4.3 m)

## Camera b

From (2.7, 2.75, 3.7) looking at (0.408, 0.6, 1.731), field of view 60 degrees vertical, 1920x1080.

From the south-east corner looking north-west: the steel door to the corridor on the right, the sheet-covered table, the wall of eight drawers on the far left, the clipboard on the east wall.

In view, nearest first:
- the steel door to the corridor (right, 1.7 m)
- a second autopsy table, a sheet over a shape (centre, 3.9 m)
- a steel autopsy table with a drain (right, 5.5 m)
- body drawer 8, a square steel door with a handle and a name slot (centre, 5.7 m)
- body drawer 4, a square steel door with a handle and a name slot (centre, 6.3 m)
- body drawer 7, a square steel door with a handle and a name slot (centre, 6.3 m)
- body drawer 3, a square steel door with a handle and a name slot (centre, 6.9 m)
- body drawer 6, a square steel door with a handle and a name slot (centre, 6.9 m)
- body drawer 2, a square steel door with a handle and a name slot (centre, 7.5 m)
- body drawer 5, a square steel door with a handle and a name slot (centre, 7.5 m)
- body drawer 1, a square steel door with a handle and a name slot (centre, 8.1 m)

## Paint notes

- Keep the greybox framing: the depth map (`cam_<id>_depth.png`) is made from these primitives, so walls, floor and large furniture must stay where they are. Detail, texture, dirt and light are free.
- Doors are painted closed; the door transition shows them opening.
- Glass props (see-through) need the glass layer in the PSD (D-042).
