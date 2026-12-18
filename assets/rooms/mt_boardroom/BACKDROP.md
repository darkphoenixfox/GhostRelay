# Boardroom (`mt_boardroom`)

Act III, The Mast. Draft room (D-290): primitives only, ready for its backdrops.

**In play:** A Hollow elite sits at the head of the table; it carries the second executive key.

## The room

Orison's boardroom: a long table of black stone with twelve leather chairs, a wall screen showing a looping Orison logo, a drinks cabinet, a window wall on the north side with the storm. Dark wood panelling, brass details. The chairs are full: the board are still sitting there, grey and cabled into their seats. Low warm light from a pendant over the table.

Size: 9 m wide (x) by 7 m deep (z), walls 3.5 m high. North is the far wall (z = -3.5), south the near wall (z = +3.5).

Doors:
- to **Elevator hall**: the dark wood doors to the elevator hall

Not part of the backdrop (3D models drawn live over it, listed in ToDo): enemies, pickups, and meshes (office_chair).

## Camera a

From (-4.2, 3.25, 3.2) looking at (-2.0, 0.6, 1.0), field of view 60 degrees vertical, 1920x1080.

From high in the south-west corner, looking north-east: the doors to the elevator hall just below on the left, the long black table and its rows of cabled board members, the chairman's chair and the looping wall screen on the right, the window wall and the storm ahead.

In view, nearest first:
- the dark wood doors to the elevator hall (left, 3.0 m)
- a leather chair, its occupant slumped in cable (centre, 4.2 m)
- a leather chair, its occupant slumped in cable (centre, 4.9 m)
- a leather chair, a grey board member cabled into it (centre, 5.5 m)
- a leather chair, its occupant slumped in cable (right, 5.6 m)
- a long table of black stone (centre, 6.0 m)
- a leather chair, a grey board member cabled into it (centre, 6.2 m)
- a leather chair, its occupant slumped in cable (right, 6.3 m)
- the window wall, the storm beyond (centre, 6.9 m)
- a leather chair, a grey board member cabled into it (centre, 6.9 m)
- a wall screen looping Orison's logo (right, 7.4 m)
- the chairman's high-backed chair at the table's head (right, 7.6 m)
- a leather chair, a grey board member cabled into it (centre, 7.6 m)

## Camera b

From (4.2, 3.25, 3.2) looking at (2.0, 0.6, 1.0), field of view 60 degrees vertical, 1920x1080.

From high in the south-east corner, looking north-west: the wall screen and the chairman's chair just below, the table and its rows of cabled occupants, the doors to the elevator hall on the left, the window wall and the storm beyond.

In view, nearest first:
- a wall screen looping Orison's logo (right, 2.6 m)
- the chairman's high-backed chair at the table's head (right, 3.7 m)
- a leather chair, its occupant slumped in cable (centre, 3.8 m)
- a leather chair, its occupant slumped in cable (centre, 4.5 m)
- a leather chair, a grey board member cabled into it (right, 5.2 m)
- a leather chair, its occupant slumped in cable (left, 5.2 m)
- a long table of black stone (centre, 5.7 m)
- a leather chair, a grey board member cabled into it (centre, 5.9 m)
- a leather chair, its occupant slumped in cable (left, 5.9 m)
- a drinks cabinet, decanters smashed (left, 6.1 m)
- a leather chair, a grey board member cabled into it (centre, 6.6 m)
- the window wall, the storm beyond (centre, 6.9 m)
- a leather chair, a grey board member cabled into it (centre, 7.3 m)
- the dark wood doors to the elevator hall (left, 7.8 m)

## Camera fight

From (0.0, 3.35, 3.3) looking at (0.0, 0.6, -0.598), field of view 72 degrees vertical, 1920x1080. A fight camera: used while fighting in its zone (the room's middle), so it shows the whole floor from high up.

A fight camera, wide. From high over the middle of the south wall, looking north: the backs of the south row of chairs below, the table, the chairman's chair and the wall screen on the right, the doors to the elevator hall on the left, the window wall ahead.

In view, nearest first:
- a leather chair, its occupant slumped in cable (centre, 3.3 m)
- a leather chair, its occupant slumped in cable (centre, 3.3 m)
- a leather chair, its occupant slumped in cable (left, 3.3 m)
- a leather chair, its occupant slumped in cable (right, 3.3 m)
- a wall screen looping Orison's logo (right, 3.7 m)
- the dark wood doors to the elevator hall (left, 4.0 m)
- the chairman's high-backed chair at the table's head (right, 4.3 m)
- a long table of black stone (centre, 4.4 m)
- a leather chair, a grey board member cabled into it (centre, 5.3 m)
- a leather chair, a grey board member cabled into it (centre, 5.3 m)
- a leather chair, a grey board member cabled into it (centre, 5.3 m)
- a leather chair, a grey board member cabled into it (right, 5.3 m)
- the window wall, the storm beyond (centre, 6.5 m)

## Paint notes

- Keep the greybox framing: the depth map (`cam_<id>_depth.png`) is made from these primitives, so walls, floor and large furniture must stay where they are. Detail, texture, dirt and light are free.
- Doors are painted closed; the door transition shows them opening.
- Glass props (see-through) need the glass layer in the PSD (D-042).
