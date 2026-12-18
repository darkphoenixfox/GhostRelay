# Generator room (`lz_generator`)

Act I, The Lazaret. Draft room (D-290): primitives only, ready for its backdrops.

**In play:** The fuse box: three fuses bring the power back, open the stairwell's shutter and wake the corridor.

## The room

An industrial plant room: two big cylindrical backup generators in yellow-and-black housings, a steel catwalk along the east wall, thick cable trays overhead, a fuse box on the north wall, warning signage, an oil-stained floor with drain grates. Dark except a few red lamps; when powered, the generators' status lights glow green and work lights come on.

Size: 7 m wide (x) by 9 m deep (z), walls 4.0 m high. North is the far wall (z = -4.5), south the near wall (z = +4.5).

Doors:
- to **B4 stairwell**: the plant room door to the stairwell

Not part of the backdrop (3D models drawn live over it, listed in ToDo): enemies, pickups, and meshes (barrel, fuse_box, gas_canister).

## Camera a

From (-3.2, 3.75, 0.0) looking at (-0.838, 0.6, -2.287), field of view 60 degrees vertical, 1920x1080.

High on the west wall at the middle, looking north-east: the first generator below, the fuse box on the north wall, the catwalk along the east wall, cable trays overhead. Variant 'powered': green status lights, work lights on, exhaust smoke from the generator.

In view, nearest first:
- a backup generator in a yellow-and-black housing (centre, 3.4 m)
- the plant room door to the stairwell (left, 3.5 m)
- a steel catwalk along the east wall with a railing (right, 4.2 m)
- a drain grate in an oil stain (right, 4.3 m)

## Camera b

From (3.2, 3.75, 4.2) looking at (0.749, 0.6, 2.01), field of view 60 degrees vertical, 1920x1080.

High in the south-east corner looking north-west: the steel drums and the catwalk on the right, both generators, the sparking cut cable, the plant room door on the west wall. Variant 'powered' as for a.

In view, nearest first:
- a steel catwalk along the east wall with a railing (right, 3.2 m)
- a second backup generator (centre, 5.3 m)
- a drain grate in an oil stain (centre, 5.8 m)
- a backup generator in a yellow-and-black housing (centre, 7.0 m)
- the plant room door to the stairwell (centre, 9.2 m)

## Paint notes

- Keep the greybox framing: the depth map (`cam_<id>_depth.png`) is made from these primitives, so walls, floor and large furniture must stay where they are. Detail, texture, dirt and light are free.
- Doors are painted closed; the door transition shows them opening.
- Glass props (see-through) need the glass layer in the PSD (D-042).
