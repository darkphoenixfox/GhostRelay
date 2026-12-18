# Kitchen (`lz_kitchen`)

Act I, The Lazaret. Draft room (D-290): primitives only, ready for its backdrops.

**In play:** A short fight with a Grey brute guarding the second fuse.

## The room

The cafeteria's kitchen: stainless steel prep counters, a range of industrial hobs, an extractor hood, a walk-in freezer door on the east wall standing ajar with frost on its seal, pans on the floor. Dim, one fluorescent tube buzzing over the counters, the freezer's pale blue light spilling out.

Size: 6 m wide (x) by 6 m deep (z), walls 3.0 m high. North is the far wall (z = -3.0), south the near wall (z = +3.0).

Doors:
- to **Cafeteria**: the swing door to the cafeteria

Not part of the backdrop (3D models drawn live over it, listed in ToDo): enemies, pickups, and meshes (none).

## Camera a

From (-2.65, 2.75, 2.7) looking at (0.72, 0.7, -2.1), field of view 60 degrees vertical, 1920x1080.

From above the door, the kitchen: the prep counter on the left, the range and hood on the far wall, the walk-in freezer door ajar on the right spilling cold blue light.

In view, nearest first:
- a stainless steel prep counter (centre, 3.4 m)
- the walk-in freezer's door standing ajar, frost on its seal, pale blue light inside (right, 5.3 m)
- the extractor hood (centre, 5.9 m)
- an industrial range of hobs under an extractor hood (centre, 6.6 m)

## Paint notes

- Keep the greybox framing: the depth map (`cam_<id>_depth.png`) is made from these primitives, so walls, floor and large furniture must stay where they are. Detail, texture, dirt and light are free.
- Doors are painted closed; the door transition shows them opening.
- Glass props (see-through) need the glass layer in the PSD (D-042).
