# The uplink (`mt_uplink`)

Act III, The Mast. Draft room (D-290): primitives only, ready for its backdrops.

**In play:** The end: three consoles, three endings.

## The room

The uplink room at the very top of the Mast: a round chamber around the base of the antenna mast, which rises through the ceiling into the storm. Three consoles in a crescent before it, each still lit. Cable runs up the mast like roots. Rain drips through the ceiling ring; lightning outside; the consoles' glow.

Size: 7 m wide (x) by 7 m deep (z), walls 4.0 m high. North is the far wall (z = -3.5), south the near wall (z = +3.5).

Doors:
- to **The Choir**: the door down to the Choir

Not part of the backdrop (3D models drawn live over it, listed in ToDo): enemies, pickups, and meshes (none).

## Camera a

From (-3.2, 3.75, -3.2) looking at (-0.954, 0.6, -0.8), field of view 60 degrees vertical, 1920x1080.

From high in the north-west corner, looking south-east: the ceiling ring dripping rain, the antenna mast rising through it, the cyan console in front of the mast and the white console on the right.

In view, nearest first:
- the base of the antenna mast, rising through the ceiling into the storm, cable up it like roots (centre, 3.8 m)
- a console lit red: SIGNAL / SEVER (centre, 4.3 m)
- a console lit cyan: RELAY / ROUTING (centre, 5.8 m)
- a console lit white: UPLOAD / ACCEPT (centre, 6.5 m)
- the door down to the Choir (centre, 6.9 m)

## Camera b

From (3.2, 3.75, 0.3) looking at (0.954, 0.6, 2.7), field of view 60 degrees vertical, 1920x1080.

From high over the middle of the east wall, looking south-west: the white console just below, the door to the Choir on the left, the cyan console, the mast rising through the ceiling ring into the storm, the red console on the far side.

In view, nearest first:
- a console lit cyan: RELAY / ROUTING (right, 4.0 m)
- a console lit red: SIGNAL / SEVER (right, 4.6 m)
- the door down to the Choir (centre, 5.1 m)

## Paint notes

- Keep the greybox framing: the depth map (`cam_<id>_depth.png`) is made from these primitives, so walls, floor and large furniture must stay where they are. Detail, texture, dirt and light are free.
- Doors are painted closed; the door transition shows them opening.
- Glass props (see-through) need the glass layer in the PSD (D-042).
