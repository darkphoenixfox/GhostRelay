# Generator room (`lz_generator`)

Act I, The Lazaret. Draft room (D-290): primitives only, ready for its backdrops.

**In play:** The fuse box: three fuses bring the power back, open the stairwell's shutter and wake the corridor.

## The room

An industrial plant room: two big cylindrical backup generators in yellow-and-black housings, a steel catwalk along the east wall, thick cable trays overhead, a fuse box on the north wall, warning signage, an oil-stained floor with drain grates. Dark except a few red lamps; when powered, the generators' status lights glow green and work lights come on.

Size: 7 m wide (x) by 9 m deep (z), walls 4.0 m high. North is the far wall (z = -4.5), south the near wall (z = +4.5).

Doors:
- to **B4 stairwell**: the plant room door to the stairwell

Not part of the backdrop (3D models drawn live over it, listed in ToDo): enemies, pickups, and meshes (fuse_box).

## Camera a

From (-3.15, 3.75, -4.2) looking at (0.84, 0.7, -0.675), field of view 60 degrees vertical, 1920x1080.

From the south end high on the catwalk side: the two big generators on the left, the fuse box on the far north wall, cable trays overhead. Variant 'powered': status lights green, work lights on.

In view, nearest first:
- a backup generator in a yellow-and-black housing (centre, 3.9 m)
- thick cable trays overhead (centre, 4.6 m)
- the plant room door to the stairwell (right, 4.7 m)
- a second backup generator (right, 6.0 m)
- a drain grate in an oil stain (centre, 7.0 m)
- a steel catwalk along the east wall with a railing (centre, 7.1 m)

## Camera b

From (3.15, 3.75, 4.2) looking at (-0.84, 0.7, 0.675), field of view 60 degrees vertical, 1920x1080.

From the north end looking south: the fuse box below the camera, the generators on the right, the catwalk on the left, the door to the stairwell on the far west wall.

In view, nearest first:
- a steel catwalk along the east wall with a railing (right, 3.3 m)
- thick cable trays overhead (centre, 4.6 m)
- a second backup generator (centre, 5.4 m)
- a drain grate in an oil stain (centre, 5.6 m)
- the plant room door to the stairwell (left, 6.9 m)
- a backup generator in a yellow-and-black housing (centre, 7.6 m)

## Paint notes

- Keep the greybox framing: the depth map (`cam_<id>_depth.png`) is made from these primitives, so walls, floor and large furniture must stay where they are. Detail, texture, dirt and light are free.
- Doors are painted closed; the door transition shows them opening.
- Glass props (see-through) need the glass layer in the PSD (D-042).
