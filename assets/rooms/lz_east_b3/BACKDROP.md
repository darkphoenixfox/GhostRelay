# B3 east corridor (`lz_east_b3`)

Act I, The Lazaret. Draft room (D-290): primitives only, ready for its backdrops.

**In play:** The long security corridor: maintenance, the security wing (Orison card) and the checkpoint.

## The room

A long security corridor: grey panels, card-reader doors, a scorched barricade of desks halfway down.

Size: 3.2 m wide (x) by 34.21 m deep (z), walls 3.0 m high. North is the far wall (z = -17.105), south the near wall (z = +17.105).

Doors:
- to **Security wing**: a door (starts locked)
- to **Orison checkpoint**: a door
- to **Maintenance passage**: a door

Not part of the backdrop (3D models drawn live over it, listed in ToDo): enemies, pickups, and meshes (none).

## Camera a

From (-1.3, 2.75, -12.218) looking at (0.029, 0.6, -14.932), field of view 60 degrees vertical, 1920x1080.

In view, nearest first:
- a door (left, 2.3 m)
- a door (centre, 5.0 m)

## Camera b

From (1.3, 2.75, -7.331) looking at (-0.029, 0.6, -10.045), field of view 60 degrees vertical, 1920x1080.

In view, nearest first:
- a door (centre, 7.0 m)
- a door (right, 8.5 m)

## Camera c

From (-1.3, 2.75, -2.444) looking at (0.029, 0.6, -5.158), field of view 60 degrees vertical, 1920x1080.

In view, nearest first:
- a door (left, 3.3 m)
- a door (left, 9.5 m)
- a door (left, 12.1 m)

## Camera d

From (1.3, 2.75, 2.444) looking at (-0.029, 0.6, -0.27), field of view 60 degrees vertical, 1920x1080.

In view, nearest first:
- a scorched barricade of office desks (left, 2.3 m)
- a shut door to the admin offices: rubble spilling through its frame (right, 2.7 m)
- a door (centre, 8.0 m)
- a door (centre, 14.2 m)
- a door (right, 15.7 m)

## Camera e

From (-1.3, 2.75, 7.331) looking at (0.029, 0.6, 4.617), field of view 60 degrees vertical, 1920x1080.

In view, nearest first:
- a scorched barricade of office desks (centre, 5.5 m)
- a shut door to the admin offices: rubble spilling through its frame (centre, 7.3 m)
- a door (left, 10.5 m)
- a door (left, 16.6 m)

## Camera f

From (1.3, 2.75, 12.218) looking at (-0.029, 0.6, 9.504), field of view 60 degrees vertical, 1920x1080.

In view, nearest first:
- a scorched barricade of office desks (centre, 9.5 m)
- a shut door to the admin offices: rubble spilling through its frame (right, 9.8 m)
- a door (right, 15.2 m)

## Camera g

From (-1.3, 2.75, 16.805) looking at (0.108, 0.6, 14.131), field of view 60 degrees vertical, 1920x1080.

In view, nearest first:
- a scorched barricade of office desks (left, 12.2 m)
- a shut door to the admin offices: rubble spilling through its frame (left, 14.2 m)
- a door (left, 17.2 m)

## Camera fight

From (0.0, 2.85, 16.905) looking at (0.0, 0.6, 13.103), field of view 72 degrees vertical, 1920x1080. A fight camera: used while fighting in its zone (the room's middle), so it shows the whole floor from high up.

In view, nearest first:
- a scorched barricade of office desks (centre, 14.0 m)
- a shut door to the admin offices: rubble spilling through its frame (centre, 15.4 m)
- a door (centre, 20.4 m)
- a door (centre, 27.7 m)
- a door (centre, 30.1 m)

## Paint notes

- Keep the greybox framing: the depth map (`cam_<id>_depth.png`) is made from these primitives, so walls, floor and large furniture must stay where they are. Detail, texture, dirt and light are free.
- Doors are painted closed; the door transition shows them opening.
- Glass props (see-through) need the glass layer in the PSD (D-042).
