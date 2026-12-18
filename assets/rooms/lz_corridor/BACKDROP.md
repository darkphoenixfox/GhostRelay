# B4 east corridor (`lz_corridor`)

Act I, The Lazaret. Draft room (D-290): primitives only, ready for its backdrops.

**In play:** The spine of B4. Every B4 room opens off it; Greys come back here once the power is on.

## The room

A long clinical corridor of the Lazaret, Orison's underground quarantine lab: white composite wall panels streaked with grime and dried blood, a grey epoxy floor with yellow hazard lines along its edges, a suspended ceiling with half its panels missing and cable bundles hanging through. Strip lights are dead except the red emergency lamps every few metres. Late 22nd century, cyberpunk, abandoned for weeks.

Size: 3.2 m wide (x) by 16.8 m deep (z), walls 3.0 m high. North is the far wall (z = -8.4), south the near wall (z = +8.4).

Doors:
- to **Lab Storage**: a door
- to **Cafeteria**: a door
- to **Morgue**: a door
- to **Medbay**: a door
- to **B4 north corridor**: a door

Not part of the backdrop (3D models drawn live over it, listed in ToDo): enemies, pickups, and meshes (bucket, cardboard_box, gas_canister, iv_stand).

## Camera a

From (-1.3, 2.55, -4.2) looking at (0.23, 0.6, -6.824), field of view 60 degrees vertical, 1920x1080.

From high in the north-west corner, looking north-east: the north stretch, the morgue's steel door on the left, the crate barricade, the sparking ceiling panel, the stairwell fire door at the end under the B4 sign.

In view, nearest first:
- a sign over the north door: B4 STAIRS / B3 RESEARCH (centre, 3.6 m)
- a medicine trolley on its side (centre, 4.0 m)
- a door (centre, 4.4 m)

## Camera b

From (1.3, 2.45, 0.0) looking at (-0.244, 0.6, -2.648), field of view 60 degrees vertical, 1920x1080.

From high over the middle of the east wall, looking north-west: the medbay door on the right, the cafeteria's double doors behind on the left, the crate barricade ahead.

In view, nearest first:
- a shut door to the sterile lab 4b: hazard tape, a quarantine notice (right, 3.2 m)
- a failed barricade of supply crates against the west wall (centre, 4.2 m)
- a door (centre, 4.9 m)
- a medicine trolley on its side (right, 6.2 m)
- a sign over the north door: B4 STAIRS / B3 RESEARCH (right, 6.7 m)
- a door (right, 7.4 m)

## Camera c

From (-1.3, 2.55, 4.2) looking at (0.23, 0.6, 1.576), field of view 60 degrees vertical, 1920x1080.

From high in the south-west corner, looking north-east: the overturned gurney on the right, the long blood smear, the IV stand, the cafeteria doors on the left.

In view, nearest first:
- a long blood smear on the floor, dragged toward the medbay (centre, 4.2 m)
- a failed barricade of supply crates against the west wall (left, 6.4 m)
- a door (left, 6.6 m)
- a shut door to the sterile lab 4b: hazard tape, a quarantine notice (centre, 7.6 m)
- a medicine trolley on its side (left, 10.1 m)
- a door (left, 10.5 m)

## Camera d

From (1.3, 2.45, 8.1) looking at (-0.346, 0.6, 5.514), field of view 60 degrees vertical, 1920x1080.

In view, nearest first:
- a door (right, 2.9 m)
- an overturned hospital gurney against the east wall (centre, 3.5 m)
- a door (centre, 4.7 m)
- a long blood smear on the floor, dragged toward the medbay (right, 6.9 m)
- a shut door to the sterile lab 4b: hazard tape, a quarantine notice (right, 9.0 m)
- a failed barricade of supply crates against the west wall (right, 10.1 m)
- a door (right, 10.8 m)
- a medicine trolley on its side (right, 12.0 m)
- a sign over the north door: B4 STAIRS / B3 RESEARCH (right, 12.5 m)
- a door (right, 13.2 m)

## Paint notes

- Keep the greybox framing: the depth map (`cam_<id>_depth.png`) is made from these primitives, so walls, floor and large furniture must stay where they are. Detail, texture, dirt and light are free.
- Doors are painted closed; the door transition shows them opening.
- Glass props (see-through) need the glass layer in the PSD (D-042).
