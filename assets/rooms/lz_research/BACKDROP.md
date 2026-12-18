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

Not part of the backdrop (3D models drawn live over it, listed in ToDo): enemies, pickups, and meshes (lever).

## Camera a

From (4.6, 2.95, 3.6) looking at (-1.5, 0.7, -1.5), field of view 60 degrees vertical, 1920x1080.

From the south-east corner looking north-west: the lab benches, the fume hoods on the north wall, the lever plate by the pressure door (north wall, right of centre), the observation door (north wall, left), the terminal on the west wall.

In view, nearest first:
- specimen fridges with cracked glass doors (right, 2.6 m)
- a lab bench with centrifuges, racks of sample tubes and a smashed monitor (left, 3.6 m)
- a lab bench with centrifuges, racks of sample tubes and a smashed monitor (centre, 4.9 m)
- the stairwell door, B3 (left, 5.9 m)
- a lab bench with centrifuges, racks of sample tubes and a smashed monitor (left, 6.5 m)
- a pressure door marked TENANT: VATS, with coolant warning lights (right, 6.7 m)
- a lab bench with centrifuges, racks of sample tubes and a smashed monitor (centre, 7.8 m)
- the terminal's screen (left, 8.0 m)
- a steel plate on the north wall with three lever slots labelled A, B and C and a coolant gauge (right, 8.1 m)
- a terminal on a stand, its screen still lit with a log (left, 8.3 m)
- a plain door marked STAFF QUARTERS (left, 9.8 m)
- a narrow door marked OBSERVATION (centre, 10.8 m)
- fume hoods along the north wall (centre, 10.9 m)

## Camera b

From (-4.6, 2.95, -3.6) looking at (1.5, 0.7, 1.5), field of view 60 degrees vertical, 1920x1080.

From the north-west corner looking south-east: the benches, the specimen fridges on the east wall, the server door and the security door (east wall), the stairwell door (south wall, left).

In view, nearest first:
- a steel plate on the north wall with three lever slots labelled A, B and C and a coolant gauge (left, 4.0 m)
- a lab bench with centrifuges, racks of sample tubes and a smashed monitor (right, 4.8 m)
- a pressure door marked TENANT: VATS, with coolant warning lights (left, 5.5 m)
- a lab bench with centrifuges, racks of sample tubes and a smashed monitor (right, 6.1 m)
- the stairwell door, B3 (right, 6.4 m)
- a lab bench with centrifuges, racks of sample tubes and a smashed monitor (centre, 7.7 m)
- a server room door with a card reader (dead) (left, 8.5 m)
- a lab bench with centrifuges, racks of sample tubes and a smashed monitor (centre, 9.0 m)
- specimen fridges with cracked glass doors (centre, 9.7 m)
- a reinforced door with an Orison card reader: SECURITY (centre, 11.0 m)

## Paint notes

- Keep the greybox framing: the depth map (`cam_<id>_depth.png`) is made from these primitives, so walls, floor and large furniture must stay where they are. Detail, texture, dirt and light are free.
- Doors are painted closed; the door transition shows them opening.
- Glass props (see-through) need the glass layer in the PSD (D-042).
