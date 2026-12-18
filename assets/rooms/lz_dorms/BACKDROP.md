# Staff dorms (`lz_dorms`)

Act I, The Lazaret. Draft room (D-290): primitives only, ready for its backdrops.

**In play:** Supplies, the armory code (3091) and the first hint of who Noor was.

## The room

Staff dormitory: double bunks along both long walls, personal lockers between them, clothes and photos left behind, a small table with a kettle, curtains made from sheets. Warm, low light from bunk lamps, most of the room in shadow.

Size: 8 m wide (x) by 10 m deep (z), walls 3.0 m high. North is the far wall (z = -5.0), south the near wall (z = +5.0).

Doors:
- to **B3 research lab**: the door to the lab

Not part of the backdrop (3D models drawn live over it, listed in ToDo): enemies, pickups, and meshes (none).

## Camera a

From (-3.65, 2.75, -4.7) looking at (0.96, 0.7, -0.75), field of view 60 degrees vertical, 1920x1080.

From the south-east corner: the two lines of bunks receding north, the lockers and the kettle table in the foreground, warm bunk-lamp light pools.

In view, nearest first:
- a steel double bunk with rumpled bedding (right, 3.1 m)
- a steel double bunk with rumpled bedding (right, 4.6 m)
- a steel double bunk, a sheet hung as a curtain (left, 5.8 m)
- a steel double bunk, a sheet hung as a curtain (left, 7.3 m)
- a small table with a kettle and mugs (right, 8.7 m)
- a steel double bunk, a sheet hung as a curtain (centre, 8.9 m)
- a lower bunk with a photo tucked into the frame (centre, 9.7 m)
- the door to the lab (centre, 10.7 m)

## Camera b

From (3.65, 2.75, 4.7) looking at (-0.96, 0.7, 0.75), field of view 60 degrees vertical, 1920x1080.

From the north end looking back south: the bunks, the curtained bunk on the left with the photo, the door to the lab on the east wall.

In view, nearest first:
- a lower bunk with a photo tucked into the frame (right, 2.9 m)
- a steel double bunk, a sheet hung as a curtain (right, 3.4 m)
- a small table with a kettle and mugs (centre, 3.8 m)
- a steel double bunk, a sheet hung as a curtain (right, 4.9 m)
- a bank of personal lockers, some forced open (left, 6.4 m)
- a steel double bunk, a sheet hung as a curtain (right, 6.4 m)
- a steel double bunk with rumpled bedding (centre, 7.6 m)
- a steel double bunk with rumpled bedding (centre, 9.2 m)
- a steel double bunk with rumpled bedding (centre, 10.7 m)

## Paint notes

- Keep the greybox framing: the depth map (`cam_<id>_depth.png`) is made from these primitives, so walls, floor and large furniture must stay where they are. Detail, texture, dirt and light are free.
- Doors are painted closed; the door transition shows them opening.
- Glass props (see-through) need the glass layer in the PSD (D-042).
