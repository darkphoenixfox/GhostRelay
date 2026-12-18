# B3 research lab (`lz_research`)

Act I, The Lazaret. Draft room (D-290): primitives only, ready for its backdrops.

**In play:** The B3 hub. The coolant levers open the tank hall; the terminal log gives the date the lab was sealed (12 June).

## The room

Project Tenant's research floor: rows of lab benches with fume hoods, centrifuges and smashed monitors, specimen fridges with cracked doors, a wall of three heavy coolant levers by the north door, a terminal still lit. Clean white light from long ceiling panels, a few flickering; papers everywhere.

Size: 10 m wide (x) by 8 m deep (z), walls 3.2 m high. North is the far wall (z = -4.0), south the near wall (z = +4.0).

Doors:
- to **B4 stairwell**: the stairwell door, B3
- to **Observation room**: a narrow door marked OBSERVATION
- to **Tank hall**: a pressure door marked TENANT: VATS, with coolant warning lights (starts locked)
- to **Server room**: a server room door with a card reader (dead)
- to **Staff dorms**: a plain door marked STAFF QUARTERS
- to **Security wing**: a reinforced door with an Orison card reader: SECURITY (starts locked)

Not part of the backdrop (3D models drawn live over it, listed in ToDo): enemies, pickups, and meshes (cardboard_box, lever, med_cart, office_chair).

## Camera a

From (-4.7, 2.95, 3.7) looking at (-2.55, 0.6, 1.55), field of view 60 degrees vertical, 1920x1080.

From the south-west corner looking north-east: the western benches, the fume hoods along the west wall, the terminal glowing, the observation door in the north wall.

In view, nearest first:
- the terminal's screen (left, 1.8 m)
- a plain door marked STAFF QUARTERS (left, 3.1 m)
- the stairwell door, B3 (right, 3.3 m)
- a lab bench with centrifuges, racks of sample tubes and a smashed monitor (centre, 3.4 m)
- fume hoods along the west wall (left, 4.4 m)
- a lab bench with centrifuges, racks of sample tubes and a smashed monitor (centre, 4.5 m)
- a lab bench with centrifuges, racks of sample tubes and a smashed monitor (right, 5.6 m)
- a narrow door marked OBSERVATION (left, 6.4 m)
- a lab bench with centrifuges, racks of sample tubes and a smashed monitor (centre, 6.8 m)
- a reinforced door with an Orison card reader: SECURITY (right, 7.5 m)
- a steel plate on the north wall with three lever slots labelled A, B and C and a coolant gauge (centre, 8.1 m)
- specimen fridges with cracked glass doors (right, 8.3 m)
- a pressure door marked TENANT: VATS, with coolant warning lights (centre, 9.4 m)
- a server room door with a card reader (dead) (centre, 9.7 m)

## Camera b

From (4.7, 2.95, 3.7) looking at (2.55, 0.6, 1.55), field of view 60 degrees vertical, 1920x1080.

From the south-east corner looking north-west: the eastern benches with the sparking monitor, the specimen fridges on the east wall, the lever plate and the pressure door to the vats in the north wall.

In view, nearest first:
- a reinforced door with an Orison card reader: SECURITY (right, 1.9 m)
- specimen fridges with cracked glass doors (right, 3.2 m)
- the stairwell door, B3 (left, 3.9 m)
- a lab bench with centrifuges, racks of sample tubes and a smashed monitor (left, 3.9 m)
- a server room door with a card reader (dead) (right, 4.2 m)
- a lab bench with centrifuges, racks of sample tubes and a smashed monitor (centre, 5.1 m)
- a lab bench with centrifuges, racks of sample tubes and a smashed monitor (left, 6.2 m)
- a pressure door marked TENANT: VATS, with coolant warning lights (right, 6.6 m)
- the terminal's screen (left, 6.9 m)
- a lab bench with centrifuges, racks of sample tubes and a smashed monitor (left, 7.3 m)
- a terminal on a stand, its screen still lit with a log (left, 7.5 m)
- a steel plate on the north wall with three lever slots labelled A, B and C and a coolant gauge (centre, 7.6 m)
- a plain door marked STAFF QUARTERS (left, 8.6 m)
- fume hoods along the west wall (centre, 9.5 m)
- a narrow door marked OBSERVATION (centre, 9.7 m)

## Camera fight

From (0.0, 3.05, 3.8) looking at (0.0, 0.6, -0.019), field of view 72 degrees vertical, 1920x1080. A fight camera: used while fighting in its zone (the room's middle), so it shows the whole floor from high up.

High over the middle of the south wall, wide: the whole floor at once, for fights. All four benches, the lever plate, every door.

In view, nearest first:
- a lab bench with centrifuges, racks of sample tubes and a smashed monitor (left, 2.4 m)
- a lab bench with centrifuges, racks of sample tubes and a smashed monitor (right, 2.4 m)
- specimen fridges with cracked glass doors (right, 4.1 m)
- a lab bench with centrifuges, racks of sample tubes and a smashed monitor (left, 4.2 m)
- a lab bench with centrifuges, racks of sample tubes and a smashed monitor (right, 4.2 m)
- a plain door marked STAFF QUARTERS (left, 4.3 m)
- fume hoods along the west wall (left, 5.9 m)
- a server room door with a card reader (dead) (right, 5.9 m)
- a steel plate on the north wall with three lever slots labelled A, B and C and a coolant gauge (centre, 7.4 m)
- a narrow door marked OBSERVATION (left, 7.6 m)
- a pressure door marked TENANT: VATS, with coolant warning lights (centre, 7.6 m)

## Paint notes

- Keep the greybox framing: the depth map (`cam_<id>_depth.png`) is made from these primitives, so walls, floor and large furniture must stay where they are. Detail, texture, dirt and light are free.
- Doors are painted closed; the door transition shows them opening.
- Glass props (see-through) need the glass layer in the PSD (D-042).
