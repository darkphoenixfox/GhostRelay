# Pawnshop (`lt_pawnshop`)

Act II, Lowtide. Draft room (D-290): primitives only, ready for its backdrops.

**In play:** The bolt cutters in the cage behind the counter; taking them springs a Picker ambush. The ledger has the hymnal (314).

## The room

Late 22nd century Lowtide, a drowned cyberpunk city in endless rain: towers choked in black cable, neon signs in a dozen scripts bleeding into puddles, rust, wet concrete and plastic sheeting. A cramped pawnshop: a counter behind a scratched bulletproof screen, a mesh cage of hocked tools behind it, shelves of junk (cyberdecks, prosthetic hands in jars, a saxophone), a WE BUY PARTS neon sign. One buzzing yellow tube and the pink sign; everything smells of oil and wet cardboard.

Size: 6 m wide (x) by 6 m deep (z), walls 3.0 m high. North is the far wall (z = -3.0), south the near wall (z = +3.0).

Doors:
- to **Night market**: the barred door to the market

Not part of the backdrop (3D models drawn live over it, listed in ToDo): enemies, pickups, and meshes (bucket, cardboard_box).

## Camera a

From (-2.7, 2.75, 0.0) looking at (-0.417, 0.6, -1.979), field of view 60 degrees vertical, 1920x1080.

From high on the west wall beside the door, looking north-east: the ledger open on the counter behind its bulletproof screen, the mesh cage of tools behind, the junk shelves on the right (east wall).

In view, nearest first:
- the pawn ledger lying open on the counter (centre, 2.6 m)
- the bulletproof screen over the counter, a slot at its foot (right, 3.1 m)
- the pawn counter under a scratched bulletproof screen (right, 3.7 m)
- a mesh cage behind the counter full of hocked tools; a pair of bolt cutters hangs inside (centre, 5.0 m)

## Camera b

From (2.7, 2.75, 2.7) looking at (0.292, 0.6, 0.874), field of view 60 degrees vertical, 1920x1080.

From the south-east corner, looking north-west: the pink WE BUY PARTS sign near on the left, the counter and its screen on the right with the ledger, the barred door to the market on the far west wall.

In view, nearest first:
- shelves of hocked junk: cyberdecks, prosthetic hands in jars, a saxophone (right, 1.6 m)
- a pink neon WE BUY PARTS sign on the south wall (left, 1.8 m)
- the bulletproof screen over the counter, a slot at its foot (right, 3.9 m)
- a mesh cage behind the counter full of hocked tools; a pair of bolt cutters hangs inside (right, 4.4 m)
- the pawn counter under a scratched bulletproof screen (centre, 4.5 m)
- the pawn ledger lying open on the counter (centre, 5.0 m)
- the barred door to the market (centre, 6.0 m)

## Paint notes

- Keep the greybox framing: the depth map (`cam_<id>_depth.png`) is made from these primitives, so walls, floor and large furniture must stay where they are. Detail, texture, dirt and light are free.
- Doors are painted closed; the door transition shows them opening.
- Glass props (see-through) need the glass layer in the PSD (D-042).
