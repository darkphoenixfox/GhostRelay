# Server cafe (`lt_server_cafe`)

Act II, Lowtide. Draft room (D-290): primitives only, ready for its backdrops.

**In play:** A relay node (save) before the bridge. Greys slumped in the booths.

## The room

Late 22nd century Lowtide, a drowned cyberpunk city in endless rain: towers choked in black cable, neon signs in a dozen scripts bleeding into puddles, rust, wet concrete and plastic sheeting. A net cafe turned server hall: rows of terminal booths with screens still scrolling, a counter with a dead noodle machine, the ceiling a jungle of black cable, a relay node in a cable cage on the east wall glowing cyan. Blue screen light, everything else in shadow.

Size: 8 m wide (x) by 7 m deep (z), walls 3.2 m high. North is the far wall (z = -3.5), south the near wall (z = +3.5).

Doors:
- to **Orison post**: a steel back door with a bar across the far side (starts locked)
- to **Cable yard**: the cafe's glass street door

Not part of the backdrop (3D models drawn live over it, listed in ToDo): enemies, pickups, and meshes (office_chair, relay_node, trash_can).

## Camera a

From (-3.7, 2.75, 3.2) looking at (-1.563, 0.6, 1.063), field of view 60 degrees vertical, 1920x1080.

From high in the south-west corner, looking north-east: the steel back door close on the left, black cable hanging from the ceiling (sparking where one is cut), the tables, the glowing booths along the north wall, the glass street door and the relay node's cable cage far right.

In view, nearest first:
- the cafe counter, a dead noodle machine and a tip jar (right, 3.6 m)
- the cafe's glass street door (left, 5.6 m)
- a middle row of terminal tables, chairs pushed back (centre, 5.8 m)
- the booths' screens (left, 6.1 m)
- a row of terminal booths along the north wall, screens still scrolling (centre, 7.3 m)
- a cage of cables on the east wall round the relay node, glowing cyan (centre, 8.1 m)

## Camera b

From (3.7, 2.75, 3.2) looking at (1.563, 0.6, 1.063), field of view 60 degrees vertical, 1920x1080.

From high in the south-east corner, looking north-west: the glass street door close on the right, the relay node in its cage, the tables, the booths, the back door on the far west wall.

In view, nearest first:
- the cafe counter, a dead noodle machine and a tip jar (left, 3.6 m)
- a cage of cables on the east wall round the relay node, glowing cyan (right, 3.7 m)
- a steel back door with a bar across the far side (left, 4.6 m)
- a middle row of terminal tables, chairs pushed back (centre, 5.8 m)
- a row of terminal booths along the north wall, screens still scrolling (right, 6.5 m)
- the booths' screens (centre, 7.3 m)
- the cafe's glass street door (centre, 8.3 m)

## Camera fight

From (0.0, 2.75, 3.3) looking at (0.0, 0.6, -0.511), field of view 72 degrees vertical, 1920x1080. A fight camera: used while fighting in its zone (the room's middle), so it shows the whole floor from high up.

A fight camera, wide. From high over the middle of the south wall, looking north: the tables and booths ahead, the back door on the left, the street door and the relay node on the right, the cable jungle overhead.

In view, nearest first:
- a jungle of black cable hanging from the ceiling (centre, 2.7 m)
- a middle row of terminal tables, chairs pushed back (centre, 4.7 m)
- a cage of cables on the east wall round the relay node, glowing cyan (right, 5.3 m)
- a row of terminal booths along the north wall, screens still scrolling (centre, 6.5 m)
- the booths' screens (centre, 6.5 m)
- the cafe's glass street door (left, 6.7 m)

## Paint notes

- Keep the greybox framing: the depth map (`cam_<id>_depth.png`) is made from these primitives, so walls, floor and large furniture must stay where they are. Detail, texture, dirt and light are free.
- Doors are painted closed; the door transition shows them opening.
- Glass props (see-through) need the glass layer in the PSD (D-042).
