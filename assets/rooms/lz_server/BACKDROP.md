# Server room (`lz_server`)

Act I, The Lazaret. Draft room (D-290): primitives only, ready for its backdrops.

**In play:** A relay node (save). A log on what the training terminal sends up the relay.

## The room

A server room: racks of blinking servers in two rows, a raised floor with perforated tiles, cold air fog, a relay node standing in a cage of cables against the east wall glowing soft cyan. Blue status lights; the calmest room in the Lazaret.

Size: 7.0 m wide (x) by 7.0 m deep (z), walls 3.0 m high. North is the far wall (z = -3.5), south the near wall (z = +3.5).

Doors:
- to **B3 west corridor**: a door

Not part of the backdrop (3D models drawn live over it, listed in ToDo): enemies, pickups, and meshes (cardboard_box, office_chair, relay_node).

## Camera a

From (3.2, 2.75, 3.2) looking at (-1.5, 0.6, -1.5), field of view 60 degrees vertical, 1920x1080.

From high in the south-east corner, looking north-west: the two rows of server racks running away along the north-west, fog curling off the floor, the console terminal in the far corner, the door to the lab on the west wall, and close on the right, against the east wall, the relay node in its cage of cables, glowing cyan.

In view, nearest first:
- a cage of cables on the east wall around the relay node, glowing cyan (right, 2.6 m)
- perforated raised floor tiles, cold fog curling up (centre, 5.2 m)
- a row of server racks running north-south, blinking blue status lights (centre, 6.3 m)
- a door (left, 7.1 m)
- a row of server racks running north-south, blinking blue status lights (centre, 7.5 m)
- a console terminal (centre, 9.2 m)

## Paint notes

- Keep the greybox framing: the depth map (`cam_<id>_depth.png`) is made from these primitives, so walls, floor and large furniture must stay where they are. Detail, texture, dirt and light are free.
- Doors are painted closed; the door transition shows them opening.
- Glass props (see-through) need the glass layer in the PSD (D-042).
