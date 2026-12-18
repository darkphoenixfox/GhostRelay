# Tank hall (`lz_tank_hall`)

Act I, The Lazaret. Draft room (D-290): primitives only, ready for its backdrops.

**In play:** Story beat: the earlier Tenant bodies. The first Relapse; the Orison security card.

## The room

A tall hall of Tenant vats: two rows of floor-to-ceiling glass cylinders on steel plinths, cables and feed pipes running up into the dark; most vats are drained, some shattered with glass across the floor; green fluid pooled under them. Sickly green light from inside the vats, nothing else. The observation window high on the south wall.

Size: 10 m wide (x) by 11.29 m deep (z), walls 5.0 m high. North is the far wall (z = -5.645), south the near wall (z = +5.645).

Doors:
- to **B3 research lab**: a door

Not part of the backdrop (3D models drawn live over it, listed in ToDo): enemies, pickups, and meshes (gas_canister, iv_stand, med_cart).

## Camera a

From (4.7, 4.75, -1.882) looking at (2.168, 0.6, -4.638), field of view 60 degrees vertical, 1920x1080.

From high in the north-east corner, looking north-west: the north vats, the dead guard slumped against the north wall, the green gas leaking from a broken vat.

In view, nearest first:
- a shattered vat, glass teeth around its rim (left, 2.5 m)
- a tall glass vat with green fluid and a shape floating in it (centre, 3.9 m)
- a vat's steel plinth (centre, 5.1 m)
- broken glass and green fluid across the floor (left, 5.2 m)
- a dead Orison guard slumped against the north wall (centre, 5.4 m)
- a vat's steel plinth (left, 6.3 m)
- a shattered vat, glass teeth around its rim (left, 6.4 m)
- a vat's steel plinth (left, 7.7 m)

## Camera b

From (4.7, 4.75, 1.882) looking at (2.168, 0.6, -0.874), field of view 60 degrees vertical, 1920x1080.

From high in the south-east corner, looking north-west: the middle vats of both rows, the glass and fluid across the floor, the feed pipes above.

In view, nearest first:
- a tall glass vat with green fluid and a shape floating in it (left, 3.0 m)
- a vat's steel plinth (centre, 4.2 m)
- a shattered vat, glass teeth around its rim (centre, 4.4 m)
- a shattered vat, glass teeth around its rim (left, 5.5 m)
- a vat's steel plinth (centre, 5.6 m)
- a tall glass vat with green fluid and a shape floating in it (right, 5.7 m)
- a vat's steel plinth (left, 6.8 m)
- a tall glass vat with green fluid and a shape floating in it (left, 6.9 m)
- a vat's steel plinth (right, 7.0 m)
- broken glass and green fluid across the floor (centre, 7.0 m)
- a dead Orison guard slumped against the north wall (right, 7.2 m)
- a vat's steel plinth (left, 8.2 m)
- a shattered vat, glass teeth around its rim (centre, 8.3 m)
- a vat's steel plinth (centre, 9.5 m)

## Camera c

From (-4.7, 4.75, 5.345) looking at (-2.156, 0.6, 2.601), field of view 60 degrees vertical, 1920x1080.

From high in the south-west corner, looking north-east: the pressure door from the lab in the south wall, the nearest vats, the IV stand and cart, the observation window high on the south wall behind.

In view, nearest first:
- a shattered vat, glass teeth around its rim (centre, 4.7 m)
- a door (right, 4.7 m)
- a vat's steel plinth (centre, 6.0 m)
- a tall glass vat with green fluid and a shape floating in it (left, 6.1 m)
- a tall glass vat with green fluid and a shape floating in it (right, 7.2 m)
- a vat's steel plinth (left, 7.3 m)
- a shattered vat, glass teeth around its rim (left, 7.4 m)
- a vat's steel plinth (right, 8.5 m)
- a vat's steel plinth (left, 8.7 m)
- broken glass and green fluid across the floor (centre, 8.7 m)
- a vat's steel plinth (centre, 9.9 m)
- a vat's steel plinth (centre, 11.2 m)
- a dead Orison guard slumped against the north wall (centre, 12.2 m)

## Paint notes

- Keep the greybox framing: the depth map (`cam_<id>_depth.png`) is made from these primitives, so walls, floor and large furniture must stay where they are. Detail, texture, dirt and light are free.
- Doors are painted closed; the door transition shows them opening.
- Glass props (see-through) need the glass layer in the PSD (D-042).
