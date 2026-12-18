# Choir antechamber (`mt_choir_antechamber`)

Act III, The Mast. Draft room (D-290): primitives only, ready for its backdrops.

**In play:** The top floor's hub: Vey's office (west), the arena (east, Vey's badge), the Choir (north, sealed until the First Hollow dies).

## The room

The antechamber outside the Choir, at the top of the Mast: once a grand executive vestibule of black marble and brass, now almost buried in Greywire. Cable covers the walls in thick braids, hangs from the ceiling in loops, and has swallowed the furniture into soft black mounds. The Choir's tall doors on the north wall pulse with faint cyan light along their seams. Dim; cyan light leaking from the cable, a red lamp over the east door.

Size: 12 m wide (x) by 12 m deep (z), walls 5.0 m high. North is the far wall (z = -6.0), south the near wall (z = +6.0).

Doors:
- to **Server floor**: the blast door down to the server floor, half buried in cable
- to **Vey's office**: a tall door of pale wood, H. VEY
- to **The arena**: black double doors with a badge reader and a red lamp above (starts locked)
- to **The Choir**: the Choir's tall doors, cyan light pulsing along their seams (starts locked)

Not part of the backdrop (3D models drawn live over it, listed in ToDo): enemies, pickups, and meshes (crate, trash_can).

## Camera a

From (5.7, 3.65, -2.0) looking at (3.51, 0.6, -4.398), field of view 60 degrees vertical, 1920x1080.

From high over the middle of the east wall, looking north-west: loops of cable hanging from the ceiling, the black marble and its cable roots, the Choir's tall doors with their pulsing cyan seams (left), the cable mound that was a desk, the black badge doors under their red lamp on the east wall (right).

In view, nearest first:
- a mound of cable over what was a reception desk (left, 4.0 m)
- cyan light pulsing along the seams of the Choir's doors (left, 5.5 m)
- the Choir's tall doors, cyan light pulsing along their seams (centre, 6.7 m)

## Camera b

From (-5.7, 3.65, 2.0) looking at (-3.51, 0.6, -0.398), field of view 60 degrees vertical, 1920x1080.

From high over the middle of the west wall, looking north-east: the blast door down to the servers on the left, the hanging loops, the cable mounds, the Choir's tall doors on the right, the door to Vey's office and the cable-braided west wall far off ahead.

In view, nearest first:
- a tall door of pale wood, H. VEY (left, 3.0 m)
- a soft black mound of cable that was once a sofa (right, 3.3 m)
- thick braids of Greywire cable covering the west wall (left, 3.9 m)
- black marble floor, cable roots across it (right, 6.4 m)
- black double doors with a badge reader and a red lamp above (right, 8.6 m)
- a mound of cable over what was a reception desk (centre, 8.8 m)
- the Choir's tall doors, cyan light pulsing along their seams (centre, 8.8 m)

## Camera c

From (-5.7, 3.65, 5.7) looking at (-3.501, 0.6, 3.31), field of view 60 degrees vertical, 1920x1080.

In view, nearest first:
- the blast door down to the server floor, half buried in cable (right, 4.4 m)
- a tall door of pale wood, H. VEY (left, 4.9 m)
- a soft black mound of cable that was once a sofa (centre, 5.3 m)
- black marble floor, cable roots across it (centre, 8.4 m)
- a mound of cable over what was a reception desk (centre, 10.7 m)

## Camera fight

From (0.0, 3.65, 5.8) looking at (0.0, 0.6, 1.782), field of view 72 degrees vertical, 1920x1080. A fight camera: used while fighting in its zone (the room's middle), so it shows the whole floor from high up.

A fight camera, wide. From high over the middle of the south wall, looking north: the hanging loops, the sofa-mound on the left, Vey's office door on the west wall (left), the badge doors under the red lamp on the east wall (right), the Choir's tall doors on the far north wall.

In view, nearest first:
- a soft black mound of cable that was once a sofa (left, 4.3 m)
- a red lamp over the east doors (right, 5.2 m)
- black double doors with a badge reader and a red lamp above (right, 6.2 m)
- a tall door of pale wood, H. VEY (left, 6.6 m)
- black marble floor, cable roots across it (centre, 6.8 m)
- thick braids of Greywire cable covering the west wall (left, 7.5 m)
- a mound of cable over what was a reception desk (centre, 8.7 m)
- cyan light pulsing along the seams of the Choir's doors (centre, 9.6 m)
- the Choir's tall doors, cyan light pulsing along their seams (centre, 10.9 m)

## Paint notes

- Keep the greybox framing: the depth map (`cam_<id>_depth.png`) is made from these primitives, so walls, floor and large furniture must stay where they are. Detail, texture, dirt and light are free.
- Doors are painted closed; the door transition shows them opening.
- Glass props (see-through) need the glass layer in the PSD (D-042).
