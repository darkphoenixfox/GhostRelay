# Staff dorms (`lz_dorms`)

Act I, The Lazaret. Draft room (D-290): primitives only, ready for its backdrops.

**In play:** Supplies, the armory code (3091) and the first hint of who Noor was.

## The room

Staff dormitory: double bunks along both long walls, personal lockers between them, clothes and photos left behind, a small table with a kettle, curtains made from sheets. Warm, low light from bunk lamps, most of the room in shadow.

Size: 8 m wide (x) by 10 m deep (z), walls 3.0 m high. North is the far wall (z = -5.0), south the near wall (z = +5.0).

Doors:
- to **B3 research lab**: the door to the lab

Not part of the backdrop (3D models drawn live over it, listed in ToDo): enemies, pickups, and meshes (bucket, cardboard_box, plastic_chair, stool).

## Camera a

From (-3.7, 2.75, 0.0) looking at (-1.552, 0.6, -2.125), field of view 60 degrees vertical, 1920x1080.

On the west wall at the middle, looking north-east: the northern bunks of both walls, bunk-lamp light pools, the far end in shadow.

In view, nearest first:
- a steel double bunk with rumpled bedding (centre, 1.8 m)
- a steel double bunk with rumpled bedding (left, 3.3 m)
- a steel double bunk, a sheet hung as a curtain (right, 6.3 m)
- a steel double bunk, a sheet hung as a curtain (centre, 7.8 m)

## Camera b

From (3.7, 2.75, 4.7) looking at (1.478, 0.6, 2.652), field of view 60 degrees vertical, 1920x1080.

From the south-east corner looking north-west: the lockers and the kettle table in the foreground, the curtained bunk with the photo, the door to the lab on the east wall.

In view, nearest first:
- the door to the lab (right, 1.7 m)
- a lower bunk with a photo tucked into the frame (right, 3.3 m)
- a steel double bunk, a sheet hung as a curtain (right, 3.6 m)
- a small table with a kettle and mugs (centre, 4.0 m)
- a steel double bunk, a sheet hung as a curtain (right, 5.0 m)
- a bank of personal lockers, some forced open (left, 5.9 m)
- a steel double bunk, a sheet hung as a curtain (right, 6.3 m)
- a steel double bunk with rumpled bedding (left, 7.1 m)
- a steel double bunk with rumpled bedding (centre, 8.5 m)
- a steel double bunk with rumpled bedding (centre, 9.9 m)

## Camera fight

From (0.0, 2.85, 4.8) looking at (0.0, 0.6, 0.998), field of view 72 degrees vertical, 1920x1080. A fight camera: used while fighting in its zone (the room's middle), so it shows the whole floor from high up.

High over the middle of the south wall, wide: the whole floor at once, for fights. Both lines of bunks and the floor between them.

In view, nearest first:
- a small table with a kettle and mugs (centre, 2.5 m)
- a steel double bunk with rumpled bedding (left, 3.8 m)
- a lower bunk with a photo tucked into the frame (right, 4.1 m)
- a steel double bunk, a sheet hung as a curtain (right, 4.7 m)
- a steel double bunk with rumpled bedding (left, 6.0 m)
- a steel double bunk, a sheet hung as a curtain (right, 6.8 m)
- a steel double bunk with rumpled bedding (left, 8.1 m)
- a steel double bunk, a sheet hung as a curtain (right, 9.0 m)

## Paint notes

- Keep the greybox framing: the depth map (`cam_<id>_depth.png`) is made from these primitives, so walls, floor and large furniture must stay where they are. Detail, texture, dirt and light are free.
- Doors are painted closed; the door transition shows them opening.
- Glass props (see-through) need the glass layer in the PSD (D-042).
