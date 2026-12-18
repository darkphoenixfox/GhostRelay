# Security post (`mt_security`)

Act III, The Mast. Draft room (D-290): primitives only, ready for its backdrops.

**In play:** The lockdown lever that opens the turnstiles; the first Mast Greys in uniform; supplies.

## The room

The Mast's ground-floor security post: a console desk under a wall of CCTV screens showing the lobby, the atrium and floors high above, a weapons locker, a lockdown panel with a heavy lever on the north wall, Orison's logo in brushed steel. Grey carpet tiles, stained. Harsh white light, the screens casting blue.

Size: 7 m wide (x) by 6 m deep (z), walls 3.0 m high. North is the far wall (z = -3.0), south the near wall (z = +3.0).

Doors:
- to **Mast lobby**: the door to the lobby

Not part of the backdrop (3D models drawn live over it, listed in ToDo): enemies, pickups, and meshes (cardboard_box, lever, office_chair, trash_can).

## Camera a

From (-3.2, 2.75, 2.7) looking at (-1.063, 0.6, 0.563), field of view 60 degrees vertical, 1920x1080.

From high in the south-west corner, looking north-east: the door to the lobby just below on the left, the console desk under the wall of CCTV screens on the far north wall, the red lockdown panel and its lever beside them, Orison's steel logo above.

In view, nearest first:
- the door to the lobby (left, 2.4 m)
- the lockdown panel on the north wall, red, with a heavy lever (left, 4.6 m)
- a steel weapons locker, its door hanging open (right, 5.3 m)
- the screens' blue glow (centre, 5.7 m)
- a wall of CCTV screens: the lobby, the atrium, cable-choked floors high above (centre, 5.9 m)
- the security console desk, a cold coffee and an open duty log on it (centre, 6.2 m)

## Camera b

From (3.2, 2.75, 2.7) looking at (1.063, 0.6, 0.563), field of view 60 degrees vertical, 1920x1080.

From high in the south-east corner, looking north-west: the Orison logo on the right, the console desk and the CCTV screens on the north wall, the red lockdown panel at the far left end of that wall, the door to the lobby on the west wall.

In view, nearest first:
- a steel weapons locker, its door hanging open (right, 1.6 m)
- the screens' blue glow (right, 5.1 m)
- a wall of CCTV screens: the lobby, the atrium, cable-choked floors high above (right, 5.3 m)
- the security console desk, a cold coffee and an open duty log on it (centre, 5.6 m)
- the door to the lobby (left, 6.3 m)
- the lockdown panel on the north wall, red, with a heavy lever (centre, 7.2 m)

## Camera fight

From (0.0, 2.85, 2.8) looking at (0.0, 0.6, -1.002), field of view 72 degrees vertical, 1920x1080. A fight camera: used while fighting in its zone (the room's middle), so it shows the whole floor from high up.

A fight camera, wide. From high over the middle of the south wall, looking north: the door to the lobby on the left, the console and the wall of CCTV screens ahead, the lockdown panel on the left of the north wall, the logo on the right.

In view, nearest first:
- the door to the lobby (left, 3.3 m)
- the screens' blue glow (centre, 5.2 m)
- Orison's logo in brushed steel (right, 5.2 m)
- a wall of CCTV screens: the lobby, the atrium, cable-choked floors high above (centre, 5.4 m)
- the security console desk, a cold coffee and an open duty log on it (centre, 5.4 m)
- the lockdown panel on the north wall, red, with a heavy lever (left, 5.7 m)

## Paint notes

- Keep the greybox framing: the depth map (`cam_<id>_depth.png`) is made from these primitives, so walls, floor and large furniture must stay where they are. Detail, texture, dirt and light are free.
- Doors are painted closed; the door transition shows them opening.
- Glass props (see-through) need the glass layer in the PSD (D-042).
