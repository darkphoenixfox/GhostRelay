# Tank hall (`lz_tank_hall`)

Act I, The Lazaret. Draft room (D-290): primitives only, ready for its backdrops.

**In play:** Story beat: the earlier Tenant bodies. The first Relapse; the Orison security card.

## The room

A tall hall of Tenant vats: two rows of floor-to-ceiling glass cylinders on steel plinths, cables and feed pipes running up into the dark; most vats are drained, some shattered with glass across the floor; green fluid pooled under them. Sickly green light from inside the vats, nothing else. The observation window high on the south wall.

Size: 10 m wide (x) by 12 m deep (z), walls 5.0 m high. North is the far wall (z = -6.0), south the near wall (z = +6.0).

Doors:
- to **B3 research lab**: the pressure door to the lab

Not part of the backdrop (3D models drawn live over it, listed in ToDo): enemies, pickups, and meshes (none).

## Camera a

From (-4.65, 4.75, -5.7) looking at (1.2, 0.7, -0.9), field of view 60 degrees vertical, 1920x1080.

From the south door, high: the two rows of vats receding into green darkness, the broken glass and fluid on the floor, the feed pipes above.

In view, nearest first:
- a shattered vat, glass teeth around its rim (centre, 3.6 m)
- a tall glass vat with green fluid and a shape floating in it (right, 5.2 m)
- feed pipes and cables running up into the dark (centre, 5.8 m)
- a vat's steel plinth (right, 6.0 m)
- a shattered vat, glass teeth around its rim (right, 6.9 m)
- a tall glass vat with green fluid and a shape floating in it (left, 7.4 m)
- a vat's steel plinth (right, 7.7 m)
- broken glass and green fluid across the floor (centre, 8.0 m)
- a dead Orison guard slumped against the north wall (left, 8.1 m)
- a vat's steel plinth (left, 8.2 m)
- a shattered vat, glass teeth around its rim (centre, 9.1 m)
- a vat's steel plinth (centre, 9.9 m)
- the observation window high on the south wall (right, 10.2 m)
- a tall glass vat with green fluid and a shape floating in it (centre, 10.7 m)
- the pressure door to the lab (right, 11.4 m)
- a vat's steel plinth (centre, 11.5 m)

## Camera b

From (4.65, 4.75, 5.7) looking at (-1.2, 0.7, 0.9), field of view 60 degrees vertical, 1920x1080.

From the north end looking back south: the dead guard against the north wall in the foreground, the vats, the pressure door, and the observation window high on the south wall.

In view, nearest first:
- the observation window high on the south wall (left, 3.5 m)
- a tall glass vat with green fluid and a shape floating in it (right, 4.7 m)
- the pressure door to the lab (left, 4.7 m)
- a vat's steel plinth (centre, 5.5 m)
- a shattered vat, glass teeth around its rim (right, 6.4 m)
- feed pipes and cables running up into the dark (centre, 7.0 m)
- a vat's steel plinth (right, 7.2 m)
- a tall glass vat with green fluid and a shape floating in it (right, 8.0 m)
- a shattered vat, glass teeth around its rim (centre, 8.5 m)
- a vat's steel plinth (right, 8.8 m)
- a dead Orison guard slumped against the north wall (right, 9.0 m)
- broken glass and green fluid across the floor (centre, 9.2 m)
- a vat's steel plinth (centre, 9.3 m)
- a tall glass vat with green fluid and a shape floating in it (centre, 10.2 m)
- a vat's steel plinth (centre, 11.0 m)
- a shattered vat, glass teeth around its rim (centre, 11.8 m)
- a vat's steel plinth (centre, 12.6 m)

## Paint notes

- Keep the greybox framing: the depth map (`cam_<id>_depth.png`) is made from these primitives, so walls, floor and large furniture must stay where they are. Detail, texture, dirt and light are free.
- Doors are painted closed; the door transition shows them opening.
- Glass props (see-through) need the glass layer in the PSD (D-042).
