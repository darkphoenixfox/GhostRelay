# The arena (`mt_arena`)

Act III, The Mast. Draft room (D-290): primitives only, ready for its backdrops.

**In play:** The act's boss fight: the First Hollow, alone. Its death unseals the Choir.

## The room

Vey's private training hall, the First Hollow's arena: a round sunken floor of scarred black stone ringed by tiers of empty seats, a high dome ribbed with steel and grown through with Greywire, cable hanging in long ropes. Old blade marks cut across the floor. One hard white spotlight from the dome on the centre, cyan cable glow at the edges.

Size: 14 m wide (x) by 14 m deep (z), walls 8.0 m high. North is the far wall (z = -7.0), south the near wall (z = +7.0).

Doors:
- to **Choir antechamber**: the black doors to the antechamber

Not part of the backdrop (3D models drawn live over it, listed in ToDo): enemies, pickups, and meshes (none).

## Camera a

From (-6.7, 7.75, -2.333) looking at (-2.877, 0.6, -6.063), field of view 60 degrees vertical, 1920x1080.

From high on the west wall, north of centre, looking east: the dome's ribs overhead, ropes of cable hanging, the round black fighting floor under its one hard spotlight, the north tiers ahead, the east tiers far off.

In view, nearest first:
- the round sunken fighting floor of scarred black stone, blade marks across it (right, 8.1 m)
- tiers of empty seats along the north side (centre, 10.0 m)
- tiers of seats on the east side, cable spilling down them (right, 10.1 m)

## Camera b

From (6.7, 7.75, 2.333) looking at (2.877, 0.6, -1.397), field of view 60 degrees vertical, 1920x1080.

From high on the east wall, south of centre, looking west: ropes of cable, the south tiers on the left, the spotlit fighting floor, the north tiers on the right, the black doors to the antechamber on the far west wall.

In view, nearest first:
- tiers of seats on the east side, cable spilling down them (centre, 7.0 m)
- tiers of empty seats along the south side (left, 7.0 m)
- the round sunken fighting floor of scarred black stone, blade marks across it (centre, 10.0 m)
- tiers of empty seats along the north side (centre, 12.0 m)
- the black doors to the antechamber (left, 12.2 m)

## Camera c

From (-6.7, 7.75, 6.7) looking at (-2.738, 0.6, 3.119), field of view 60 degrees vertical, 1920x1080.

From high in the south-west corner over the south tiers, looking east: the dome's ribs, the south tiers below, the cable ropes, the fighting floor and its blade marks on the left, the east tiers with cable spilling down them far off.

In view, nearest first:
- the black doors to the antechamber (left, 7.9 m)
- tiers of empty seats along the south side (right, 8.9 m)
- the round sunken fighting floor of scarred black stone, blade marks across it (centre, 11.9 m)
- tiers of empty seats along the north side (left, 13.7 m)
- tiers of seats on the east side, cable spilling down them (centre, 13.9 m)

## Camera fight

From (0.0, 7.85, 6.8) looking at (0.0, 0.6, 0.119), field of view 72 degrees vertical, 1920x1080. A fight camera: used while fighting in its zone (the room's middle), so it shows the whole floor from high up.

A fight camera high over the middle of the south wall, wide, looking north over the whole fighting floor: the cable ropes, the doors to the antechamber on the west wall (left), the east tiers on the right, the north tiers beyond.

In view, nearest first:
- tiers of empty seats along the south side (centre, 5.9 m)
- long ropes of cable hanging from the dome (centre, 6.8 m)
- the black doors to the antechamber (left, 9.6 m)
- tiers of seats on the east side, cable spilling down them (right, 9.9 m)
- the round sunken fighting floor of scarred black stone, blade marks across it (centre, 10.4 m)
- tiers of empty seats along the north side (centre, 13.9 m)

## Paint notes

- Keep the greybox framing: the depth map (`cam_<id>_depth.png`) is made from these primitives, so walls, floor and large furniture must stay where they are. Detail, texture, dirt and light are free.
- Doors are painted closed; the door transition shows them opening.
- Glass props (see-through) need the glass layer in the PSD (D-042).
