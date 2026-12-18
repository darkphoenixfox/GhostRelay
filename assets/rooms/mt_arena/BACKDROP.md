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

From (-6.7, 7.35, -2.333) looking at (-3.273, 0.6, -6.137), field of view 60 degrees vertical, 1920x1080.

From high over the middle of the west wall, looking north-east: the dome's ribs overhead, ropes of cable hanging, the round black fighting floor under its one hard spotlight, the north tiers ahead, the east tiers far off.

In view, nearest first:
- the round sunken fighting floor of scarred black stone, blade marks across it (right, 7.5 m)
- tiers of empty seats along the north side (centre, 9.6 m)

## Camera b

From (-6.7, 7.35, 2.333) looking at (-3.273, 0.6, -1.471), field of view 60 degrees vertical, 1920x1080.

From high over the middle of the west wall, looking north-east: ropes of cable, the south tiers on the left, the spotlit fighting floor, the north tiers on the right, the black doors to the antechamber on the far west wall.

In view, nearest first:
- the black doors to the antechamber (left, 6.4 m)
- the round sunken fighting floor of scarred black stone, blade marks across it (right, 9.6 m)
- tiers of seats on the east side, cable spilling down them (right, 11.4 m)
- tiers of empty seats along the north side (centre, 11.7 m)

## Camera c

From (-6.7, 7.35, 6.7) looking at (-3.263, 0.6, 2.906), field of view 60 degrees vertical, 1920x1080.

From high in the south-west corner, looking north-east: the dome's ribs, the south tiers below, the cable ropes, the fighting floor and its blade marks on the left, the east tiers with cable spilling down them far off.

In view, nearest first:
- the black doors to the antechamber (left, 8.3 m)
- tiers of empty seats along the south side (right, 8.4 m)
- the round sunken fighting floor of scarred black stone, blade marks across it (centre, 11.6 m)
- tiers of seats on the east side, cable spilling down them (right, 13.4 m)
- tiers of empty seats along the north side (centre, 13.7 m)

## Paint notes

- Keep the greybox framing: the depth map (`cam_<id>_depth.png`) is made from these primitives, so walls, floor and large furniture must stay where they are. Detail, texture, dirt and light are free.
- Doors are painted closed; the door transition shows them opening.
- Glass props (see-through) need the glass layer in the PSD (D-042).
