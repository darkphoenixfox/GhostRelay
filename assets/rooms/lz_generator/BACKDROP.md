# Generator room (`lz_generator`)

Act I, The Lazaret. Draft room (D-290): primitives only, ready for its backdrops.

**In play:** The fuse box: three fuses bring the power back, open the stairwell's shutter and wake the corridor.

## The room

An industrial plant room: two big cylindrical backup generators in yellow-and-black housings, a steel catwalk along the east wall, thick cable trays overhead, a fuse box on the north wall, warning signage, an oil-stained floor with drain grates. Dark except a few red lamps; when powered, the generators' status lights glow green and work lights come on.

Size: 7.23 m wide (x) by 9.0 m deep (z), walls 4.0 m high. North is the far wall (z = -4.5), south the near wall (z = +4.5).

Doors:
- to **B4 east service corridor**: a door

Not part of the backdrop (3D models drawn live over it, listed in ToDo): enemies, pickups, and meshes (barrel, fuse_box, gas_canister).

## Camera a

From (-3.315, 3.75, -4.2) looking at (-1.104, 0.6, -1.768), field of view 60 degrees vertical, 1920x1080.

From high in the north-west corner, looking south-east: the first generator below, the fuse box on the north wall, the catwalk along the east wall, cable trays overhead. Variant 'powered': green status lights, work lights on, exhaust smoke from the generator.

In view, nearest first:
- a backup generator in a yellow-and-black housing (centre, 4.1 m)
- a second backup generator (right, 6.0 m)
- a drain grate in an oil stain (centre, 7.0 m)
- a door (centre, 7.4 m)

## Camera b

From (3.315, 2.05, 0.3) looking at (0.983, 0.6, 2.865), field of view 60 degrees vertical, 1920x1080.

From high over the middle of the east wall, looking south-west: the steel drums and the catwalk on the right, both generators, the sparking cut cable, the plant room door on the west wall. Variant 'powered' as for a.

In view, nearest first:
- a drain grate in an oil stain (right, 2.6 m)
- a second backup generator (right, 4.7 m)

## Paint notes

- Keep the greybox framing: the depth map (`cam_<id>_depth.png`) is made from these primitives, so walls, floor and large furniture must stay where they are. Detail, texture, dirt and light are free.
- Doors are painted closed; the door transition shows them opening.
- Glass props (see-through) need the glass layer in the PSD (D-042).
