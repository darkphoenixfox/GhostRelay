# Kitchen (`lz_kitchen`)

Act I, The Lazaret. Draft room (D-290): primitives only, ready for its backdrops.

**In play:** A short fight with a Grey brute guarding the second fuse.

## The room

The cafeteria's kitchen: stainless steel prep counters, a range of industrial hobs, an extractor hood, a walk-in freezer door on the east wall standing ajar with frost on its seal, pans on the floor. Dim, one fluorescent tube buzzing over the counters, the freezer's pale blue light spilling out.

Size: 6 m wide (x) by 8.0 m deep (z), walls 3.0 m high. North is the far wall (z = -4.0), south the near wall (z = +4.0).

Doors:
- to **Cafeteria**: a door

Not part of the backdrop (3D models drawn live over it, listed in ToDo): enemies, pickups, and meshes (bucket, cardboard_box, stool).

## Camera a

From (-2.7, 2.75, 0.0) looking at (-0.662, 0.6, -2.231), field of view 60 degrees vertical, 1920x1080.

From high over the middle of the west wall, looking north-east: the prep counter below, the range under its hood on the north wall with a burner still alight, the walk-in freezer's door on the east wall spilling blue light.

In view, nearest first:
- the extractor hood (centre, 4.0 m)
- a door (right, 4.1 m)
- the walk-in freezer's door standing ajar, frost on its seal, pale blue light inside (right, 4.9 m)
- an industrial range of hobs under an extractor hood (centre, 5.1 m)

## Camera b

From (2.7, 2.75, 3.7) looking at (0.654, 0.6, 1.477), field of view 60 degrees vertical, 1920x1080.

From high in the south-east corner, looking north-west: the freezer door close on the right, the prep counter, the hob fire and hood beyond.

In view, nearest first:
- a door (right, 3.0 m)
- the walk-in freezer's door standing ajar, frost on its seal, pale blue light inside (right, 4.2 m)
- a stainless steel prep counter (centre, 5.9 m)
- an industrial range of hobs under an extractor hood (right, 7.0 m)

## Paint notes

- Keep the greybox framing: the depth map (`cam_<id>_depth.png`) is made from these primitives, so walls, floor and large furniture must stay where they are. Detail, texture, dirt and light are free.
- Doors are painted closed; the door transition shows them opening.
- Glass props (see-through) need the glass layer in the PSD (D-042).
