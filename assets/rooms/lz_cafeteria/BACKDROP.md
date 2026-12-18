# Cafeteria (`lz_cafeteria`)

Act I, The Lazaret. Draft room (D-290): primitives only, ready for its backdrops.

**In play:** A combat room with the first half of the cabinet clue (Ines's birthday card, 17 April).

## The room

The staff cafeteria: long tables with bolted stools, trays and food left to rot, a serving counter with sneeze glass along the north wall, a dead vending machine, a noticeboard with pinned cards and flyers. Warm yellow light, half the tubes out; chairs knocked over, a barricade of tables that failed.

Size: 9 m wide (x) by 8 m deep (z), walls 3.0 m high. North is the far wall (z = -4.0), south the near wall (z = +4.0).

Doors:
- to **B4 east corridor**: double swing doors to the corridor
- to **Kitchen**: a swing door to the kitchen behind the counter

Not part of the backdrop (3D models drawn live over it, listed in ToDo): enemies, pickups, and meshes (plastic_chair, trash_can).

## Camera a

From (-4.2, 2.75, 3.7) looking at (-2.063, 0.6, 1.563), field of view 60 degrees vertical, 1920x1080.

From the south-west corner looking north-east: the western tables with their trays, the noticeboard on the west wall, the serving counter along the north wall.

In view, nearest first:
- a noticeboard: flyers, a rota and a birthday card (left, 2.4 m)
- a long cafeteria table with trays of rotten food (centre, 3.2 m)
- a long cafeteria table with trays of rotten food (left, 4.8 m)
- a long cafeteria table with trays of rotten food (right, 4.9 m)
- tables stacked as a failed barricade (right, 6.0 m)
- a long cafeteria table with trays of rotten food (centre, 6.5 m)
- the serving counter with sneeze glass, empty food wells (left, 7.2 m)
- double swing doors to the corridor (right, 8.1 m)
- a dead vending machine, its glass cracked (centre, 8.7 m)
- a swing door to the kitchen behind the counter (centre, 9.5 m)

## Camera b

From (4.2, 2.75, 3.7) looking at (2.063, 0.6, 1.563), field of view 60 degrees vertical, 1920x1080.

From the south-east corner looking north-west: the stacked-table barricade in the foreground, the dead vending machine on the east wall, the double doors to the corridor, the kitchen's swing door behind the counter.

In view, nearest first:
- tables stacked as a failed barricade (centre, 2.8 m)
- double swing doors to the corridor (right, 2.9 m)
- a dead vending machine, its glass cracked (right, 4.2 m)
- a long cafeteria table with trays of rotten food (left, 4.4 m)
- a long cafeteria table with trays of rotten food (centre, 5.9 m)
- a swing door to the kitchen behind the counter (right, 6.1 m)
- a long cafeteria table with trays of rotten food (left, 6.1 m)
- a noticeboard: flyers, a rota and a birthday card (left, 7.5 m)
- a long cafeteria table with trays of rotten food (centre, 7.7 m)
- the serving counter with sneeze glass, empty food wells (centre, 8.4 m)

## Camera fight

From (0.0, 2.85, 3.8) looking at (0.0, 0.6, -0.002), field of view 72 degrees vertical, 1920x1080. A fight camera: used while fighting in its zone (the room's middle), so it shows the whole floor from high up.

High over the middle of the south wall, wide: the whole floor at once, for fights. All four tables, the counter, the barricade and both doors.

In view, nearest first:
- tables stacked as a failed barricade (right, 2.3 m)
- a long cafeteria table with trays of rotten food (centre, 2.6 m)
- a long cafeteria table with trays of rotten food (left, 2.6 m)
- a noticeboard: flyers, a rota and a birthday card (left, 3.5 m)
- double swing doors to the corridor (right, 4.2 m)
- a long cafeteria table with trays of rotten food (centre, 5.0 m)
- a long cafeteria table with trays of rotten food (left, 5.0 m)
- a dead vending machine, its glass cracked (right, 5.5 m)
- the serving counter with sneeze glass, empty food wells (centre, 7.4 m)
- a swing door to the kitchen behind the counter (right, 7.6 m)

## Paint notes

- Keep the greybox framing: the depth map (`cam_<id>_depth.png`) is made from these primitives, so walls, floor and large furniture must stay where they are. Detail, texture, dirt and light are free.
- Doors are painted closed; the door transition shows them opening.
- Glass props (see-through) need the glass layer in the PSD (D-042).
