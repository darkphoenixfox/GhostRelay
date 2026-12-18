# Tank hall (`lz_tank_hall`)

Act I, The Lazaret. Draft room (D-290): primitives only, ready for its backdrops.

**In play:** Story beat: the earlier Tenant bodies. The first Relapse; the Orison security card.

## The room

A tall hall of Tenant vats: two rows of floor-to-ceiling glass cylinders on steel plinths, cables and feed pipes running up into the dark; most vats are drained, some shattered with glass across the floor; green fluid pooled under them. Sickly green light from inside the vats, nothing else. The observation window high on the south wall.

Size: 10 m wide (x) by 12 m deep (z), walls 5.0 m high. North is the far wall (z = -6.0), south the near wall (z = +6.0).

Doors:
- to **B3 research lab**: the pressure door to the lab

Not part of the backdrop (3D models drawn live over it, listed in ToDo): enemies, pickups, and meshes (gas_canister, iv_stand, med_cart).

## Camera a

From (-4.7, 4.75, -2.0) looking at (-1.976, 0.6, -4.567), field of view 60 degrees vertical, 1920x1080.

High on the west wall, north third, looking north-east: the north vats, the dead guard slumped against the north wall, the green gas leaking from a broken vat.

In view, nearest first:
- a tall glass vat with green fluid and a shape floating in it (right, 2.6 m)
- a shattered vat, glass teeth around its rim (centre, 4.0 m)
- a vat's steel plinth (centre, 5.2 m)
- broken glass and green fluid across the floor (right, 5.4 m)
- a vat's steel plinth (right, 6.6 m)
- a tall glass vat with green fluid and a shape floating in it (right, 6.7 m)
- a vat's steel plinth (right, 8.0 m)
- a dead Orison guard slumped against the north wall (right, 8.9 m)

## Camera b

From (4.7, 4.75, 2.0) looking at (1.976, 0.6, -0.567), field of view 60 degrees vertical, 1920x1080.

High on the east wall at the middle, looking north-west: the middle vats of both rows, the glass and fluid across the floor, the feed pipes above.

In view, nearest first:
- a tall glass vat with green fluid and a shape floating in it (left, 3.0 m)
- a vat's steel plinth (centre, 4.3 m)
- a shattered vat, glass teeth around its rim (centre, 4.4 m)
- a vat's steel plinth (centre, 5.7 m)
- a shattered vat, glass teeth around its rim (left, 5.8 m)
- a tall glass vat with green fluid and a shape floating in it (right, 5.8 m)
- a vat's steel plinth (left, 7.0 m)
- a vat's steel plinth (right, 7.1 m)
- a tall glass vat with green fluid and a shape floating in it (left, 7.2 m)
- broken glass and green fluid across the floor (centre, 7.2 m)
- a dead Orison guard slumped against the north wall (right, 7.3 m)
- a vat's steel plinth (left, 8.4 m)
- a vat's steel plinth (centre, 9.8 m)

## Camera c

From (-4.7, 4.75, 5.7) looking at (-1.862, 0.6, 3.261), field of view 60 degrees vertical, 1920x1080.

High in the south-west corner looking north-east: the pressure door from the lab in the south wall, the nearest vats, the IV stand and cart, the observation window high on the south wall behind.

In view, nearest first:
- a shattered vat, glass teeth around its rim (centre, 4.7 m)
- the pressure door to the lab (right, 5.0 m)
- a vat's steel plinth (centre, 6.0 m)
- a tall glass vat with green fluid and a shape floating in it (left, 6.0 m)
- a vat's steel plinth (left, 7.3 m)
- a shattered vat, glass teeth around its rim (left, 7.3 m)
- a tall glass vat with green fluid and a shape floating in it (centre, 7.5 m)
- a vat's steel plinth (left, 8.6 m)
- a vat's steel plinth (centre, 8.8 m)
- broken glass and green fluid across the floor (centre, 8.8 m)
- a vat's steel plinth (centre, 10.1 m)
- a vat's steel plinth (centre, 11.4 m)
- a dead Orison guard slumped against the north wall (centre, 12.4 m)

## Paint notes

- Keep the greybox framing: the depth map (`cam_<id>_depth.png`) is made from these primitives, so walls, floor and large furniture must stay where they are. Detail, texture, dirt and light are free.
- Doors are painted closed; the door transition shows them opening.
- Glass props (see-through) need the glass layer in the PSD (D-042).
