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

Not part of the backdrop (3D models drawn live over it, listed in ToDo): enemies, pickups, and meshes (none).

## Camera a

From (-1.25, 2.75, -7.7) looking at (0.384, 0.7, -3.467), field of view 60 degrees vertical, 1920x1080.

Looking north from the south end: the decontamination door behind the viewer, the overturned gurney and the blood smear, the cafeteria's double doors on the left.

In view, nearest first:
- a heavy steel door marked MORTUARY, NO ENTRY (right, 2.4 m)
- a medicine trolley on its side (left, 2.7 m)
- a failed barricade of supply crates against the west wall (centre, 5.0 m)
- pipes along the west wall near the ceiling (right, 6.5 m)
- a white door with a red cross and MEDBAY (centre, 7.3 m)
- pipes along the east wall near the ceiling (centre, 7.5 m)
- double swing doors with porthole windows, CAFETERIA above (right, 8.8 m)
- a long blood smear on the floor, dragged toward the medbay (centre, 8.9 m)
- an overturned hospital gurney against the east wall (centre, 12.0 m)
- the decontamination airlock door back to Lab Storage, steel with a round window (centre, 14.4 m)

## Camera b

From (1.25, 2.75, -2.367) looking at (-0.384, 0.7, 1.867), field of view 60 degrees vertical, 1920x1080.

The middle stretch: the medbay door on the right, the cafeteria doors on the left behind, the failed crate barricade ahead on the left.

In view, nearest first:
- a white door with a red cross and MEDBAY (left, 1.7 m)
- pipes along the east wall near the ceiling (left, 2.0 m)
- pipes along the west wall near the ceiling (right, 2.9 m)
- a long blood smear on the floor, dragged toward the medbay (centre, 4.4 m)
- double swing doors with porthole windows, CAFETERIA above (centre, 5.3 m)
- an overturned hospital gurney against the east wall (centre, 6.9 m)
- the decontamination airlock door back to Lab Storage, steel with a round window (centre, 9.9 m)

## Camera c

From (-1.25, 2.75, 7.7) looking at (0.384, 0.7, 3.467), field of view 60 degrees vertical, 1920x1080.

The north end: the morgue's heavy steel door on the left, the medicine trolley, and the stairwell fire door ahead with the B4 sign over it.

In view, nearest first:
- an overturned hospital gurney against the east wall (centre, 4.3 m)
- double swing doors with porthole windows, CAFETERIA above (left, 5.4 m)
- pipes along the west wall near the ceiling (left, 6.5 m)
- a long blood smear on the floor, dragged toward the medbay (centre, 7.2 m)
- pipes along the east wall near the ceiling (centre, 7.5 m)
- a white door with a red cross and MEDBAY (centre, 9.0 m)
- a failed barricade of supply crates against the west wall (left, 10.1 m)
- a heavy steel door marked MORTUARY, NO ENTRY (left, 11.8 m)
- a medicine trolley on its side (centre, 13.7 m)
- a sign over the north door: B4 STAIRS / B3 RESEARCH (centre, 13.8 m)
- a fire door to the stairwell, B4 painted beside it (centre, 14.4 m)

## Paint notes

- Keep the greybox framing: the depth map (`cam_<id>_depth.png`) is made from these primitives, so walls, floor and large furniture must stay where they are. Detail, texture, dirt and light are free.
- Doors are painted closed; the door transition shows them opening.
- Glass props (see-through) need the glass layer in the PSD (D-042).
