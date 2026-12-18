# Sluice house (`lt_sluice`)

Act II, Lowtide. Draft room (D-290): primitives only, ready for its backdrops.

**In play:** The sluice valve: the handle from the depot drains the canal and opens the way to the church.

## The room

Late 22nd century Lowtide, a drowned cyberpunk city in endless rain: towers choked in black cable, neon signs in a dozen scripts bleeding into puddles, rust, wet concrete and plastic sheeting. A brick sluice house on the canal: the gate's huge winding gear, chains running down through the floor, a valve wheel spindle on the north wall with no handle, a water-level gauge board, a pump pit of black water, the keeper's desk and logbook. One amber caged lamp. Variant 'drained': the gauge near zero, the pit empty to its silt.

Size: 7 m wide (x) by 7 m deep (z), walls 4.0 m high. North is the far wall (z = -3.5), south the near wall (z = +3.5).

Doors:
- to **Canal**: the iron door to the canal

Not part of the backdrop (3D models drawn live over it, listed in ToDo): enemies, pickups, and meshes (bucket, gas_canister, valve_wheel).

## Camera a

From (-3.2, 3.75, 0.0) looking at (-0.768, 0.6, -2.212), field of view 60 degrees vertical, 1920x1080.

From high on the west wall, looking north-east: the winding gear close on the left, the valve spindle on the north wall (the valve wheel is a mesh), the pump pit and the keeper's desk on the right, the gauge board ahead on the east wall. Variant 'drained': the gauge near zero, the pit empty.

In view, nearest first:
- the sluice gate's winding gear: huge cogs, a chain running down through the floor (centre, 3.2 m)
- a pump pit full of black water (variant 'drained': empty to its silt, a ladder down) (right, 4.1 m)
- a water-level gauge board, its needle in the red (variant 'drained': near zero) (right, 5.5 m)

## Camera b

From (3.2, 3.75, 3.2) looking at (0.652, 0.6, 1.123), field of view 60 degrees vertical, 1920x1080.

From the south-east corner, looking north-west: the pump pit in the middle, the valve spindle on the north wall, the winding gear on the far side. Variant 'drained' as camera a.

In view, nearest first:
- the iron door to the canal (left, 2.7 m)
- the keeper's desk with a logbook (centre, 3.1 m)
- a water-level gauge board, its needle in the red (variant 'drained': near zero) (right, 3.2 m)
- a pump pit full of black water (variant 'drained': empty to its silt, a ladder down) (centre, 5.1 m)
- the sluice gate's winding gear: huge cogs, a chain running down through the floor (centre, 7.1 m)

## Camera fight

From (0.0, 3.85, 3.3) looking at (0.0, 0.6, -0.812), field of view 72 degrees vertical, 1920x1080. A fight camera: used while fighting in its zone (the room's middle), so it shows the whole floor from high up.

High over the middle of the south wall, wide (fov 72), looking down across the whole room for fights: the desk on the right, the pump pit, the gauge board, the winding gear on the left and the valve on the north wall. Variant 'drained' as camera a.

In view, nearest first:
- the keeper's desk with a logbook (right, 3.3 m)
- a pump pit full of black water (variant 'drained': empty to its silt, a ladder down) (centre, 4.3 m)
- a water-level gauge board, its needle in the red (variant 'drained': near zero) (right, 4.7 m)
- the sluice gate's winding gear: huge cogs, a chain running down through the floor (left, 5.9 m)

## Paint notes

- Keep the greybox framing: the depth map (`cam_<id>_depth.png`) is made from these primitives, so walls, floor and large furniture must stay where they are. Detail, texture, dirt and light are free.
- Doors are painted closed; the door transition shows them opening.
- Glass props (see-through) need the glass layer in the PSD (D-042).
