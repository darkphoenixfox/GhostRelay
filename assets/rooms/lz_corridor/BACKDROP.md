# B4 east corridor (`lz_corridor`)

Act I, The Lazaret. Draft room (D-290): primitives only, ready for its backdrops.

**In play:** The spine of B4. Every B4 room opens off it; Greys come back here once the power is on.

## The room

A long clinical corridor of the Lazaret, Orison's underground quarantine lab: white composite wall panels streaked with grime and dried blood, a grey epoxy floor with yellow hazard lines along its edges, a suspended ceiling with half its panels missing and cable bundles hanging through. Strip lights are dead except the red emergency lamps every few metres. Late 22nd century, cyberpunk, abandoned for weeks.

Size: 3.2 m wide (x) by 16 m deep (z), walls 3.0 m high. North is the far wall (z = -8.0), south the near wall (z = +8.0).

Doors:
- to **Lab Storage**: the decontamination airlock door back to Lab Storage, steel with a round window
- to **Cafeteria**: double swing doors with porthole windows, CAFETERIA above
- to **Medbay**: a white door with a red cross and MEDBAY
- to **Morgue**: a heavy steel door marked MORTUARY, NO ENTRY
- to **B4 stairwell**: a fire door to the stairwell, B4 painted beside it

Not part of the backdrop (3D models drawn live over it, listed in ToDo): enemies, pickups, and meshes (bucket, cardboard_box, gas_canister, iv_stand).

## Camera a

From (-1.3, 2.75, -2.667) looking at (-0.075, 0.6, -5.429), field of view 60 degrees vertical, 1920x1080.

Hung on the west side halfway up the corridor, looking north: the north stretch, the morgue's steel door on the left, the crate barricade, the sparking ceiling panel, the stairwell fire door at the end under the B4 sign.

In view, nearest first:
- a heavy steel door marked MORTUARY, NO ENTRY (left, 3.0 m)
- a medicine trolley on its side (centre, 4.9 m)
- a fire door to the stairwell, B4 painted beside it (centre, 5.3 m)

## Camera b

From (1.3, 2.75, 2.667) looking at (0.075, 0.6, -0.095), field of view 60 degrees vertical, 1920x1080.

On the east side at the corridor's middle, looking north: the medbay door on the right, the cafeteria's double doors behind on the left, the crate barricade ahead.

In view, nearest first:
- double swing doors with porthole windows, CAFETERIA above (left, 2.4 m)
- a long blood smear on the floor, dragged toward the medbay (centre, 3.3 m)
- a white door with a red cross and MEDBAY (right, 3.6 m)
- a failed barricade of supply crates against the west wall (centre, 6.3 m)
- a heavy steel door marked MORTUARY, NO ENTRY (centre, 8.0 m)
- a medicine trolley on its side (right, 8.2 m)
- a fire door to the stairwell, B4 painted beside it (centre, 9.3 m)

## Camera c

From (-1.3, 2.75, 7.7) looking at (-0.006, 0.6, 4.969), field of view 60 degrees vertical, 1920x1080.

From the south end by the decontamination door, looking north: the overturned gurney on the right, the long blood smear, the IV stand, the cafeteria doors on the left.

In view, nearest first:
- an overturned hospital gurney against the east wall (centre, 4.4 m)
- double swing doors with porthole windows, CAFETERIA above (left, 5.1 m)
- a long blood smear on the floor, dragged toward the medbay (centre, 7.0 m)
- a white door with a red cross and MEDBAY (centre, 8.4 m)
- a failed barricade of supply crates against the west wall (left, 9.3 m)
- a heavy steel door marked MORTUARY, NO ENTRY (left, 10.6 m)
- a medicine trolley on its side (centre, 12.6 m)
- a fire door to the stairwell, B4 painted beside it (left, 12.9 m)

## Paint notes

- Keep the greybox framing: the depth map (`cam_<id>_depth.png`) is made from these primitives, so walls, floor and large furniture must stay where they are. Detail, texture, dirt and light are free.
- Doors are painted closed; the door transition shows them opening.
- Glass props (see-through) need the glass layer in the PSD (D-042).
