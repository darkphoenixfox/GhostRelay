# Elevator hall (`mt_elevator_hall`)

Act III, The Mast. Draft room (D-290): primitives only, ready for its backdrops.

**In play:** The office floor's hub. The private lift needs two executive keys; the public lifts are full of cable.

## The room

The office floor's elevator hall: brushed-steel lift doors set in black glass, a polished stone floor, recessed light strips. One public lift's doors have been forced and a mass of Greywire cable spills out of the shaft across the floor. The private lift in the middle is brass and steel with two key slots. Doors to the offices (west), the boardroom (east) and the archive (north). Cool white light, one strip flickering.

Size: 10 m wide (x) by 6 m deep (z), walls 3.5 m high. North is the far wall (z = -3.0), south the near wall (z = +3.0).

Doors:
- to **Atrium**: the glass doors down to the atrium's escalator
- to **R&D lab**: the private lift: brass and steel doors with two executive key slots (starts locked)
- to **Records archive**: a plain grey door, RECORDS, with an access terminal
- to **Open-plan offices**: glass doors to the open-plan offices
- to **Boardroom**: tall double doors of dark wood, BOARDROOM in brass

Not part of the backdrop (3D models drawn live over it, listed in ToDo): enemies, pickups, and meshes (cardboard_box, trash_can).

## Camera a

From (-4.7, 3.25, 2.7) looking at (-2.5, 0.6, 0.5), field of view 60 degrees vertical, 1920x1080.

From high in the south-west corner, looking north-east: the glass doors to the offices just below on the left, the forced public lift and its spill of cable, the brass private lift and its key panel ahead, the archive door further along the north wall, the boardroom doors on the east wall (right), the bench on the right.

In view, nearest first:
- glass doors to the open-plan offices (left, 2.7 m)
- a big abstract canvas, slashed (right, 3.5 m)
- the glass doors down to the atrium's escalator (right, 3.8 m)
- a public lift, its doors forced apart, black cable pouring out of the shaft (left, 4.9 m)
- a mound of Greywire cable spilled across the floor from the public lift (left, 5.2 m)
- a black leather bench (right, 5.5 m)
- the private lift: brass and steel doors with two executive key slots (centre, 6.4 m)
- a brass panel beside the private lift with two key slots (centre, 7.0 m)
- tall double doors of dark wood, BOARDROOM in brass (right, 8.0 m)
- a plain grey door, RECORDS, with an access terminal (centre, 8.7 m)

## Camera b

From (4.7, 3.25, 2.7) looking at (2.5, 0.6, 0.5), field of view 60 degrees vertical, 1920x1080.

From high in the south-east corner, looking north-west: the boardroom doors below on the right, the bench on the left, the archive door, the brass private lift and its key panel ahead, the cable spill and the forced public lift far off, the glass doors to the offices on the west wall.

In view, nearest first:
- tall double doors of dark wood, BOARDROOM in brass (right, 2.7 m)
- a big abstract canvas, slashed (left, 3.5 m)
- the glass doors down to the atrium's escalator (left, 3.8 m)
- a black leather bench (left, 3.8 m)
- a plain grey door, RECORDS, with an access terminal (right, 5.2 m)
- a brass panel beside the private lift with two key slots (centre, 6.6 m)
- the private lift: brass and steel doors with two executive key slots (centre, 7.5 m)
- glass doors to the open-plan offices (left, 8.0 m)
- a mound of Greywire cable spilled across the floor from the public lift (centre, 8.7 m)
- a public lift, its doors forced apart, black cable pouring out of the shaft (centre, 9.0 m)

## Paint notes

- Keep the greybox framing: the depth map (`cam_<id>_depth.png`) is made from these primitives, so walls, floor and large furniture must stay where they are. Detail, texture, dirt and light are free.
- Doors are painted closed; the door transition shows them opening.
- Glass props (see-through) need the glass layer in the PSD (D-042).
