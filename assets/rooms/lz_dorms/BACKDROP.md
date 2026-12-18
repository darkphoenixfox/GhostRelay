# Staff dorms (`lz_dorms`)

Act I, The Lazaret. Draft room (D-290): primitives only, ready for its backdrops.

**In play:** Supplies, the armory code (3091) and the first hint of who Noor was.

## The room

Staff dormitory: double bunks along both long walls, personal lockers between them, clothes and photos left behind, a small table with a kettle, curtains made from sheets. Warm, low light from bunk lamps, most of the room in shadow.

Size: 15.07 m wide (x) by 9.91 m deep (z), walls 3.0 m high. North is the far wall (z = -4.955), south the near wall (z = +4.955).

Doors:
- to **B3 west corridor**: a door

Not part of the backdrop (3D models drawn live over it, listed in ToDo): enemies, pickups, and meshes (bucket, cardboard_box, plastic_chair, stool).

## Camera a

From (-5.023, 2.75, -4.655) looking at (-5.023, 0.6, -1.633), field of view 60 degrees vertical, 1920x1080.

From high in the north-west corner, looking south: the northern bunks of both walls, bunk-lamp light pools, the far end in shadow.

In view, nearest first:
- a steel double bunk with rumpled bedding (right, 2.0 m)
- a steel double bunk with rumpled bedding (right, 4.1 m)
- a steel double bunk with rumpled bedding (centre, 6.1 m)
- a bank of personal lockers, some forced open (centre, 7.9 m)
- a small table with a kettle and mugs (left, 7.9 m)
- a shut door to the showers and lockers: hazard tape, a quarantine notice (left, 8.8 m)

## Camera b

From (0.0, 2.75, -4.655) looking at (0.0, 0.6, -1.633), field of view 60 degrees vertical, 1920x1080.

From high over the middle of the north wall, looking south: the lockers and the kettle table in the foreground, the curtained bunk with the photo, the door to the lab on the east wall.

In view, nearest first:
- a bank of personal lockers, some forced open (right, 7.9 m)
- a small table with a kettle and mugs (centre, 7.9 m)
- a shut door to the showers and lockers: hazard tape, a quarantine notice (centre, 8.8 m)

## Camera c

From (2.812, 2.75, -4.655) looking at (2.812, 0.6, -1.633), field of view 60 degrees vertical, 1920x1080.

In view, nearest first:
- a steel double bunk, a sheet hung as a curtain (left, 3.3 m)
- a steel double bunk, a sheet hung as a curtain (left, 5.3 m)
- a lower bunk with a photo tucked into the frame (left, 6.4 m)
- a small table with a kettle and mugs (centre, 7.9 m)
- a shut door to the showers and lockers: hazard tape, a quarantine notice (centre, 8.8 m)

## Camera fight

From (-3.768, 2.85, 4.755) looking at (-2.392, 0.6, 1.21), field of view 72 degrees vertical, 1920x1080. A fight camera: used while fighting in its zone (the room's middle), so it shows the whole floor from high up.

A fight camera, wide. From high in the south-west corner, looking north: the whole floor at once, for fights. Both lines of bunks and the floor between them.

In view, nearest first:
- a small table with a kettle and mugs (right, 3.9 m)
- a steel double bunk with rumpled bedding (left, 4.6 m)
- a steel double bunk with rumpled bedding (left, 6.6 m)
- a lower bunk with a photo tucked into the frame (right, 7.2 m)
- a steel double bunk, a sheet hung as a curtain (right, 7.7 m)
- a steel double bunk, a sheet hung as a curtain (right, 9.3 m)
- a door (right, 10.2 m)
- a steel double bunk, a sheet hung as a curtain (right, 11.7 m)

## Paint notes

- Keep the greybox framing: the depth map (`cam_<id>_depth.png`) is made from these primitives, so walls, floor and large furniture must stay where they are. Detail, texture, dirt and light are free.
- Doors are painted closed; the door transition shows them opening.
- Glass props (see-through) need the glass layer in the PSD (D-042).
