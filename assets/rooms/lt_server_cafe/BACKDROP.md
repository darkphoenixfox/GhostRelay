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

From (-3.7, 2.95, 3.2) looking at (-1.55, 0.6, 1.05), field of view 60 degrees vertical, 1920x1080.

From the south-west corner, looking north-east: the steel back door close on the left, black cable hanging from the ceiling (sparking where one is cut), the tables, the glowing booths along the north wall, the glass street door and the relay node's cable cage far right.

In view, nearest first:
- a steel back door with a bar across the far side (left, 2.2 m)
- the cafe counter, a dead noodle machine and a tip jar (right, 3.7 m)
- a middle row of terminal tables, chairs pushed back (centre, 5.9 m)
- the booths' screens (left, 6.2 m)
- a row of terminal booths along the north wall, screens still scrolling (left, 6.4 m)
- the cafe's glass street door (right, 6.6 m)
- a cage of cables on the east wall round the relay node, glowing cyan (centre, 8.0 m)

## Camera b

From (3.7, 2.95, 3.2) looking at (1.55, 0.6, 1.05), field of view 60 degrees vertical, 1920x1080.

From the south-east corner, looking north-west: the glass street door close on the right, the relay node in its cage, the tables, the booths, the back door on the far west wall.

In view, nearest first:
- the cafe's glass street door (right, 2.2 m)
- the cafe counter, a dead noodle machine and a tip jar (left, 3.7 m)
- a cage of cables on the east wall round the relay node, glowing cyan (right, 3.8 m)
- a middle row of terminal tables, chairs pushed back (centre, 5.9 m)
- a steel back door with a bar across the far side (left, 6.6 m)
- the booths' screens (centre, 7.3 m)
- a row of terminal booths along the north wall, screens still scrolling (centre, 7.5 m)

## Camera fight

From (0.0, 3.05, 3.3) looking at (0.0, 0.6, -0.519), field of view 72 degrees vertical, 1920x1080. A fight camera: used while fighting in its zone (the room's middle), so it shows the whole floor from high up.

High over the middle of the south wall, wide (fov 72), looking down across the whole room for fights: the tables and booths ahead, the back door on the left, the street door and the relay node on the right, the cable jungle overhead.

In view, nearest first:
- a jungle of black cable hanging from the ceiling (centre, 2.8 m)
- a steel back door with a bar across the far side (left, 3.0 m)
- the cafe's glass street door (right, 3.0 m)
- a middle row of terminal tables, chairs pushed back (centre, 4.9 m)
- a cage of cables on the east wall round the relay node, glowing cyan (right, 5.4 m)
- the booths' screens (centre, 6.5 m)
- a row of terminal booths along the north wall, screens still scrolling (centre, 6.5 m)

## Paint notes

- Keep the greybox framing: the depth map (`cam_<id>_depth.png`) is made from these primitives, so walls, floor and large furniture must stay where they are. Detail, texture, dirt and light are free.
- Doors are painted closed; the door transition shows them opening.
- Glass props (see-through) need the glass layer in the PSD (D-042).
