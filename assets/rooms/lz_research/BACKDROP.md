# B3 research lab (`lz_research`)

Act I, The Lazaret. Draft room (D-290): primitives only, ready for its backdrops.

**In play:** The B3 hub. The coolant levers open the tank hall; the terminal log gives the date the lab was sealed (12 June).

## The room

Project Tenant's research floor: rows of lab benches with fume hoods, centrifuges and smashed monitors, specimen fridges with cracked doors, a wall of three heavy coolant levers by the north door, a terminal still lit. Clean white light from long ceiling panels, a few flickering; papers everywhere.

Size: 15.07 m wide (x) by 11.8 m deep (z), walls 3.2 m high. North is the far wall (z = -5.9), south the near wall (z = +5.9).

Doors:
- to **B3 west corridor**: a door
- to **Tank hall**: a door (starts locked)

Not part of the backdrop (3D models drawn live over it, listed in ToDo): enemies, pickups, and meshes (cardboard_box, lever, med_cart, office_chair).

## Camera a

From (-7.235, 2.95, 5.6) looking at (-5.085, 0.6, 3.45), field of view 60 degrees vertical, 1920x1080.

From high in the south-west corner, looking north-east: the western benches, the fume hoods along the west wall, the terminal glowing, the observation door in the north wall.

In view, nearest first:
- the terminal's screen (left, 2.0 m)
- a terminal on a stand, its screen still lit with a log (left, 2.4 m)
- a lab bench with centrifuges, racks of sample tubes and a smashed monitor (centre, 4.1 m)
- a lab bench with centrifuges, racks of sample tubes and a smashed monitor (centre, 6.0 m)
- fume hoods along the west wall (left, 6.1 m)
- a lab bench with centrifuges, racks of sample tubes and a smashed monitor (right, 7.7 m)
- a lab bench with centrifuges, racks of sample tubes and a smashed monitor (right, 9.6 m)
- a door (left, 10.2 m)
- specimen fridges with cracked glass doors (right, 11.7 m)
- a door (right, 12.5 m)

## Camera b

From (0.0, 2.95, 5.6) looking at (0.0, 0.6, 2.559), field of view 60 degrees vertical, 1920x1080.

From high over the middle of the south wall, looking north: the eastern benches with the sparking monitor, the specimen fridges on the east wall, the lever plate and the pressure door to the vats in the north wall.

In view, nearest first:
- a lab bench with centrifuges, racks of sample tubes and a smashed monitor (right, 2.7 m)
- a lab bench with centrifuges, racks of sample tubes and a smashed monitor (left, 5.3 m)
- a lab bench with centrifuges, racks of sample tubes and a smashed monitor (right, 5.3 m)
- fume hoods along the west wall (left, 8.1 m)
- a steel plate on the north wall with three lever slots labelled A, B and C and a coolant gauge (centre, 10.0 m)
- a door (centre, 10.2 m)

## Camera c

From (7.235, 2.95, 5.6) looking at (5.085, 0.6, 3.45), field of view 60 degrees vertical, 1920x1080.

In view, nearest first:
- specimen fridges with cracked glass doors (right, 3.7 m)
- a door (right, 4.1 m)
- a lab bench with centrifuges, racks of sample tubes and a smashed monitor (left, 5.0 m)
- a lab bench with centrifuges, racks of sample tubes and a smashed monitor (centre, 6.9 m)
- a lab bench with centrifuges, racks of sample tubes and a smashed monitor (left, 8.6 m)
- the terminal's screen (left, 10.0 m)
- a lab bench with centrifuges, racks of sample tubes and a smashed monitor (left, 10.5 m)
- a terminal on a stand, its screen still lit with a log (left, 10.6 m)
- a steel plate on the north wall with three lever slots labelled A, B and C and a coolant gauge (centre, 11.0 m)
- a door (centre, 13.0 m)

## Camera fight

From (3.768, 3.05, 5.7) looking at (2.588, 0.6, 2.068), field of view 72 degrees vertical, 1920x1080. A fight camera: used while fighting in its zone (the room's middle), so it shows the whole floor from high up.

A fight camera, wide. From high in the south-east corner, looking north: the whole floor at once, for fights. All four benches, the lever plate, every door.

In view, nearest first:
- a lab bench with centrifuges, racks of sample tubes and a smashed monitor (centre, 3.0 m)
- specimen fridges with cracked glass doors (right, 3.8 m)
- a door (right, 4.6 m)
- a lab bench with centrifuges, racks of sample tubes and a smashed monitor (centre, 5.7 m)
- a lab bench with centrifuges, racks of sample tubes and a smashed monitor (left, 7.3 m)
- a steel plate on the north wall with three lever slots labelled A, B and C and a coolant gauge (centre, 10.9 m)
- fume hoods along the west wall (left, 11.0 m)
- a door (centre, 11.9 m)

## Paint notes

- Keep the greybox framing: the depth map (`cam_<id>_depth.png`) is made from these primitives, so walls, floor and large furniture must stay where they are. Detail, texture, dirt and light are free.
- Doors are painted closed; the door transition shows them opening.
- Glass props (see-through) need the glass layer in the PSD (D-042).
