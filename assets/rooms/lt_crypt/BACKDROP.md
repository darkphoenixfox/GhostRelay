# Crypt (`lt_crypt`)

Act II, Lowtide. Draft room (D-290): primitives only, ready for its backdrops.

**In play:** Relapses, and an elder one. The back way into the Orison post, up through a storm drain.

## The room

Late 22nd century Lowtide, a drowned cyberpunk city in endless rain: towers choked in black cable, neon signs in a dozen scripts bleeding into puddles, rust, wet concrete and plastic sheeting. The church's crypt: a low vaulted ceiling, ossuary niches in the walls, stone tombs, water on the floor, black cable pushed through cracks in the vault. Under the storm drain at the north end, a heap of grey-wired bodies dumped from the Orison post above. Candlelight and a sick green glow from the wire.

Size: 8 m wide (x) by 10 m deep (z), walls 3.5 m high. North is the far wall (z = -5.0), south the near wall (z = +5.0).

Doors:
- to **St Ysolde's**: the stairs up to the church
- to **Orison post**: a rusted ladder up through a storm drain grate

Not part of the backdrop (3D models drawn live over it, listed in ToDo): enemies, pickups, and meshes (bucket).

## Camera a

From (-3.7, 3.25, 0.0) looking at (-1.489, 0.6, -2.188), field of view 60 degrees vertical, 1920x1080.

From high on the west side, looking north-east: the cable through the vault, the carved tomb on the right, the heap of grey-wired bodies under the drain, the east niches, the rusted ladder up to the drain grate ahead.

In view, nearest first:
- a stone tomb, its lid cracked (centre, 3.5 m)
- water on the crypt floor (right, 3.6 m)
- ossuary niches along the east wall (right, 5.2 m)
- a heap of grey-wired bodies under the storm drain, burned, dumped from the post above (centre, 6.2 m)
- a rusted ladder up through a storm drain grate (centre, 7.1 m)

## Camera b

From (3.7, 3.25, 4.7) looking at (1.413, 0.6, 2.591), field of view 60 degrees vertical, 1920x1080.

From the south-east corner, looking north-west: the carved tomb near, the stairs up to the church on the left, water on the floor, the cracked tomb, the heap of bodies on the right, the west niches.

In view, nearest first:
- ossuary niches along the east wall (right, 3.5 m)
- the stairs up to the church (left, 4.4 m)
- a stone tomb with a carved effigy (centre, 4.9 m)
- water on the crypt floor (centre, 6.1 m)
- a rusted ladder up through a storm drain grate (right, 7.3 m)
- a stone tomb, its lid cracked (centre, 7.7 m)
- ossuary niches along the west wall, skulls and candles (centre, 7.7 m)
- a heap of grey-wired bodies under the storm drain, burned, dumped from the post above (right, 8.6 m)

## Camera fight

From (0.0, 3.35, 4.8) looking at (0.0, 0.6, 0.902), field of view 72 degrees vertical, 1920x1080. A fight camera: used while fighting in its zone (the room's middle), so it shows the whole floor from high up.

High over the middle of the south wall, wide (fov 72), looking down across the whole room for fights: both tombs, the niches either side, the water, the heap of bodies lit green and the ladder at the far end.

In view, nearest first:
- black cable forced through the cracks of the vault (centre, 3.9 m)
- a stone tomb with a carved effigy (centre, 4.6 m)
- ossuary niches along the east wall (right, 5.0 m)
- ossuary niches along the west wall, skulls and candles (left, 5.0 m)
- water on the crypt floor (centre, 5.0 m)
- a stone tomb, its lid cracked (centre, 6.4 m)
- a heap of grey-wired bodies under the storm drain, burned, dumped from the post above (centre, 9.1 m)
- a rusted ladder up through a storm drain grate (centre, 9.3 m)

## Paint notes

- Keep the greybox framing: the depth map (`cam_<id>_depth.png`) is made from these primitives, so walls, floor and large furniture must stay where they are. Detail, texture, dirt and light are free.
- Doors are painted closed; the door transition shows them opening.
- Glass props (see-through) need the glass layer in the PSD (D-042).
