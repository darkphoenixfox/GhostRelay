# Cafeteria (`lz_cafeteria`)

Act I, The Lazaret. Draft room (D-290): primitives only, ready for its backdrops.

**In play:** A combat room with the first half of the cabinet clue (Ines's birthday card, 17 April).

## The room

The staff cafeteria: long tables with bolted stools, trays and food left to rot, a serving counter with sneeze glass along the north wall, a dead vending machine, a noticeboard with pinned cards and flyers. Warm yellow light, half the tubes out; chairs knocked over, a barricade of tables that failed.

Size: 9 m wide (x) by 8 m deep (z), walls 3.0 m high. North is the far wall (z = -4.0), south the near wall (z = +4.0).

Doors:
- to **B4 east corridor**: double swing doors to the corridor
- to **Kitchen**: a swing door to the kitchen behind the counter

Not part of the backdrop (3D models drawn live over it, listed in ToDo): enemies, pickups, and meshes (none).

## Camera a

From (-4.2, 2.75, -3.65) looking at (-0.675, 0.7, 0.96), field of view 60 degrees vertical, 1920x1080.

From the corner by the corridor doors (east), looking across the tables to the serving counter and the kitchen door behind it on the north wall; the noticeboard far left.

In view, nearest first:
- the serving counter with sneeze glass, empty food wells (left, 2.8 m)
- a noticeboard: flyers, a rota and a birthday card (right, 3.4 m)
- a long cafeteria table with trays of rotten food (centre, 4.1 m)
- a long cafeteria table with trays of rotten food (centre, 5.8 m)
- a long cafeteria table with trays of rotten food (right, 6.1 m)
- a dead vending machine, its glass cracked (left, 6.8 m)
- a long cafeteria table with trays of rotten food (centre, 7.9 m)
- double swing doors to the corridor (left, 8.2 m)
- tables stacked as a failed barricade (centre, 9.5 m)

## Camera b

From (4.2, 2.75, 3.65) looking at (0.675, 0.7, -0.96), field of view 60 degrees vertical, 1920x1080.

From the north-west by the counter, looking back over the tables to the corridor double doors, the stacked-table barricade and the dead vending machine.

In view, nearest first:
- double swing doors to the corridor (right, 3.1 m)
- a long cafeteria table with trays of rotten food (left, 4.0 m)
- a dead vending machine, its glass cracked (right, 4.6 m)
- a long cafeteria table with trays of rotten food (left, 5.7 m)
- a long cafeteria table with trays of rotten food (centre, 6.0 m)
- a swing door to the kitchen behind the counter (right, 6.9 m)
- a noticeboard: flyers, a rota and a birthday card (left, 7.7 m)
- a long cafeteria table with trays of rotten food (left, 7.7 m)
- the serving counter with sneeze glass, empty food wells (centre, 9.0 m)

## Paint notes

- Keep the greybox framing: the depth map (`cam_<id>_depth.png`) is made from these primitives, so walls, floor and large furniture must stay where they are. Detail, texture, dirt and light are free.
- Doors are painted closed; the door transition shows them opening.
- Glass props (see-through) need the glass layer in the PSD (D-042).
