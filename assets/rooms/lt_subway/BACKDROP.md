# Flooded subway (`lt_subway`)

Act II, Lowtide. Draft room (D-290): primitives only, ready for its backdrops.

**In play:** The act's start: the Lazaret's lift comes up here. Two Greys; the stairs lead up to the market.

## The room

Late 22nd century Lowtide, a drowned cyberpunk city in endless rain: towers choked in black cable, neon signs in a dozen scripts bleeding into puddles, rust, wet concrete and plastic sheeting. Underground: a drowned subway platform. Cracked white tiles furred with mould, the station name in chipped mosaic, the track bed flooded with black water to the platform edge and a dead train sunk to its windows in it. Rain pours through a crack in the roof in a silver rope. Light from a flickering pink vending machine and cyan strip lights, warm light spilling down the stairs from the market above.

Size: 12 m wide (x) by 6 m deep (z), walls 4.0 m high. North is the far wall (z = -3.0), south the near wall (z = +3.0).

Doors:
- to **Night market**: tiled stairs up to the market, rainwater running down them

Not part of the backdrop (3D models drawn live over it, listed in ToDo): enemies, pickups, and meshes (bucket, cardboard_box, traffic_cone, trash_can).

## Camera a

From (-5.7, 3.75, 2.7) looking at (-3.376, 0.6, 0.376), field of view 60 degrees vertical, 1920x1080.

From the south-west corner high over the flooded track, looking north-east: the wrenched-open lift doors near on the left (west wall), the rope of rain through the roof, the LOWTIDE CENTRAL mosaic and the bench on the north wall, the pink vending machine, the turnstiles and the stairs up to the market far right.

In view, nearest first:
- the Lazaret's service lift doors in the west wall, wrenched open, the lift car behind them (left, 2.9 m)
- rain pouring through a crack in the roof in a silver rope, a puddle spreading under it (centre, 4.2 m)
- the flooded track bed, black water up to the platform edge (right, 5.7 m)
- a dead subway train sunk to its windows in the flooded track bed (right, 6.2 m)
- a platform bench (centre, 7.2 m)
- a vending machine, its pink screen still flickering (centre, 8.3 m)
- tiled stairs up to the market, rainwater running down them (centre, 9.7 m)
- ticket turnstiles in front of the stairs (right, 10.0 m)

## Camera b

From (1.7, 3.75, 2.7) looking at (1.7, 0.6, -0.587), field of view 60 degrees vertical, 1920x1080.

From the middle of the south side over the black water, looking north-west: the rope of rain on the left, the bench and the station-name mosaic ahead, the vending machine near right, the lift doors on the far west wall.

In view, nearest first:
- ticket turnstiles in front of the stairs (right, 5.2 m)
- a vending machine, its pink screen still flickering (centre, 5.8 m)
- tiled stairs up to the market, rainwater running down them (right, 5.9 m)
- a platform bench (left, 6.2 m)

## Camera c

From (5.7, 3.75, 2.7) looking at (3.376, 0.6, 0.376), field of view 60 degrees vertical, 1920x1080.

From the south-east corner over the sunk train, looking north-west: the train's roof just below on the left, the turnstiles on the right, the tiled stairs up to the market ahead, the vending machine, the mosaic and the lift doors far off at the west end.

In view, nearest first:
- a dead subway train sunk to its windows in the flooded track bed (left, 3.7 m)
- ticket turnstiles in front of the stairs (right, 4.5 m)
- tiled stairs up to the market, rainwater running down them (right, 5.6 m)
- the flooded track bed, black water up to the platform edge (left, 5.7 m)
- rain pouring through a crack in the roof in a silver rope, a puddle spreading under it (left, 6.8 m)
- a vending machine, its pink screen still flickering (centre, 6.8 m)
- a platform bench (centre, 8.8 m)
- the Lazaret's service lift doors in the west wall, wrenched open, the lift car behind them (left, 9.0 m)

## Camera fight

From (0.0, 3.85, 2.8) looking at (0.0, 0.6, -1.312), field of view 72 degrees vertical, 1920x1080. A fight camera: used while fighting in its zone (the room's middle), so it shows the whole floor from high up.

High over the middle of the south wall, wide (fov 72), looking down across the whole room for fights: the sunk train and black water below, the platform with the bench, vending machine and mosaic, the turnstiles and stairs to the right.

In view, nearest first:
- black cable bundles sagging along the ceiling (centre, 3.1 m)
- rain pouring through a crack in the roof in a silver rope, a puddle spreading under it (left, 3.2 m)
- the station name in chipped mosaic: LOWTIDE CENTRAL (left, 5.3 m)
- ticket turnstiles in front of the stairs (right, 5.4 m)
- a vending machine, its pink screen still flickering (centre, 6.0 m)
- tiled stairs up to the market, rainwater running down them (right, 6.2 m)
- a platform bench (centre, 6.4 m)

## Paint notes

- Keep the greybox framing: the depth map (`cam_<id>_depth.png`) is made from these primitives, so walls, floor and large furniture must stay where they are. Detail, texture, dirt and light are free.
- Doors are painted closed; the door transition shows them opening.
- Glass props (see-through) need the glass layer in the PSD (D-042).
