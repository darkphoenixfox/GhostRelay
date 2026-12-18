# Tram depot (`lt_tram_depot`)

Act II, Lowtide. Draft room (D-290): primitives only, ready for its backdrops.

**In play:** Behind the market's shutter. The workshop holds the valve handle (a Hollow stalker guards it); the tram runs to the cable yard with the tram key.

## The room

Late 22nd century Lowtide, a drowned cyberpunk city in endless rain: towers choked in black cable, neon signs in a dozen scripts bleeding into puddles, rust, wet concrete and plastic sheeting. A tram depot shed: iron roof trusses dripping, rails sunk in the concrete, an old Lowtide tram car on the south road with its pantograph up to the wires, staff lockers, a workshop at the east end (bench, vice, thread-cutting lathe, hoist chain). Amber work lamps, neon leaking in through broken skylights.

Size: 14 m wide (x) by 10 m deep (z), walls 6.0 m high. North is the far wall (z = -5.0), south the near wall (z = +5.0).

Doors:
- to **Night market**: the shutter to the market
- to **Depot office**: a door with frosted glass: DISPATCH

Not part of the backdrop (3D models drawn live over it, listed in ToDo): enemies, pickups, and meshes (barrel, cardboard_box, crate, gas_canister).

## Camera a

From (-6.7, 5.75, 4.7) looking at (-3.692, 0.6, 1.692), field of view 60 degrees vertical, 1920x1080.

From the south-west corner high over the tram, looking north-east: broken skylights, the staff lockers and the faded depot sign on the north wall, the workshop far right (bench, hoist chain, lathe), the DISPATCH door far along the north wall.

In view, nearest first:
- the tram's cab at its west end, a key switch beside the controls (centre, 4.7 m)
- the shutter to the market (left, 4.7 m)
- an old Lowtide tram car on its rails along the south road, pantograph up to the black wires (right, 6.8 m)
- staff lockers, doors hanging open (centre, 10.0 m)
- the workshop bench with a vice (right, 11.2 m)
- a thread-cutting lathe (right, 12.6 m)

## Camera b

From (2.033, 5.75, 4.7) looking at (2.033, 0.6, 0.446), field of view 60 degrees vertical, 1920x1080.

From the middle of the south side high up, looking north-west: the tram wires overhead, the hoist and lathe on the right, the market shutter on the far west wall (left), the DISPATCH door, the depot sign and the lockers.

In view, nearest first:
- an old Lowtide tram car on its rails along the south road, pantograph up to the black wires (left, 4.0 m)
- the workshop bench with a vice (right, 6.4 m)
- a thread-cutting lathe (right, 7.9 m)
- staff lockers, doors hanging open (left, 9.6 m)
- a door with frosted glass: DISPATCH (centre, 9.7 m)

## Camera c

From (6.7, 5.75, 4.7) looking at (3.692, 0.6, 1.692), field of view 60 degrees vertical, 1920x1080.

From the south-east corner over the workshop, looking north-west: the workbench near, the hoist chain and the lathe, the DISPATCH door, the depot sign, the lockers far left.

In view, nearest first:
- the workshop bench with a vice (centre, 6.3 m)
- an old Lowtide tram car on its rails along the south road, pantograph up to the black wires (left, 6.8 m)
- a thread-cutting lathe (right, 6.9 m)
- the tram's cab at its west end, a key switch beside the controls (left, 8.9 m)
- a door with frosted glass: DISPATCH (right, 9.2 m)
- the shutter to the market (left, 11.0 m)
- staff lockers, doors hanging open (centre, 11.8 m)

## Camera fight

From (0.0, 5.85, 4.8) looking at (0.0, 0.6, -0.518), field of view 72 degrees vertical, 1920x1080. A fight camera: used while fighting in its zone (the room's middle), so it shows the whole floor from high up.

High over the middle of the south wall, wide (fov 72), looking down across the whole room for fights: the tram and its cab just below, the market shutter on the left, the workshop on the right, the lockers, sign and DISPATCH door ahead.

In view, nearest first:
- overhead tram wires, sagging and wrapped in black cable (centre, 1.4 m)
- an old Lowtide tram car on its rails along the south road, pantograph up to the black wires (centre, 3.9 m)
- the tram's cab at its west end, a key switch beside the controls (left, 3.9 m)
- the shutter to the market (left, 5.3 m)
- a hoist chain hanging from the roof truss (right, 6.3 m)
- the workshop bench with a vice (right, 6.5 m)
- a thread-cutting lathe (right, 8.1 m)
- LOWTIDE TRAMWAYS DEPOT in faded paint on the north wall (centre, 8.4 m)
- staff lockers, doors hanging open (centre, 10.1 m)
- a door with frosted glass: DISPATCH (right, 10.3 m)

## Paint notes

- Keep the greybox framing: the depth map (`cam_<id>_depth.png`) is made from these primitives, so walls, floor and large furniture must stay where they are. Detail, texture, dirt and light are free.
- Doors are painted closed; the door transition shows them opening.
- Glass props (see-through) need the glass layer in the PSD (D-042).
