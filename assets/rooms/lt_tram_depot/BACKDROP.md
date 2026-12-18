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

From (-6.7, 5.75, -4.7) looking at (-3.692, 0.6, -1.692), field of view 60 degrees vertical, 1920x1080.

From high in the north-west corner, looking south-east: broken skylights, the staff lockers and the faded depot sign on the north wall, the workshop far right (bench, hoist chain, lathe), the DISPATCH door far along the north wall.

In view, nearest first:
- LOWTIDE TRAMWAYS DEPOT in faded paint on the north wall (left, 3.9 m)
- staff lockers, doors hanging open (left, 5.8 m)
- the shutter to the market (right, 6.5 m)
- the tram's cab at its west end, a key switch beside the controls (right, 7.9 m)
- a door with frosted glass: DISPATCH (left, 8.3 m)
- an old Lowtide tram car on its rails along the south road, pantograph up to the black wires (centre, 10.0 m)
- a thread-cutting lathe (left, 11.2 m)
- the workshop bench with a vice (left, 12.1 m)

## Camera b

From (2.033, 5.75, -4.7) looking at (2.033, 0.6, -0.446), field of view 60 degrees vertical, 1920x1080.

From high over the middle of the north wall, looking south: the tram wires overhead, the hoist and lathe on the right, the market shutter on the far west wall (left), the DISPATCH door, the depot sign and the lockers.

In view, nearest first:
- a hoist chain hanging from the roof truss (left, 2.6 m)
- a thread-cutting lathe (left, 6.0 m)
- the workshop bench with a vice (left, 7.7 m)
- an old Lowtide tram car on its rails along the south road, pantograph up to the black wires (centre, 8.6 m)
- the tram's cab at its west end, a key switch beside the controls (right, 8.6 m)

## Camera c

From (6.7, 5.75, -4.7) looking at (3.692, 0.6, -1.692), field of view 60 degrees vertical, 1920x1080.

From high in the north-east corner, looking south-west: the workbench near, the hoist chain and the lathe, the DISPATCH door, the depot sign, the lockers far left.

In view, nearest first:
- a hoist chain hanging from the roof truss (centre, 3.1 m)
- a door with frosted glass: DISPATCH (right, 4.7 m)
- a thread-cutting lathe (left, 5.6 m)
- the workshop bench with a vice (left, 7.2 m)
- staff lockers, doors hanging open (right, 7.6 m)
- an old Lowtide tram car on its rails along the south road, pantograph up to the black wires (centre, 10.0 m)

## Paint notes

- Keep the greybox framing: the depth map (`cam_<id>_depth.png`) is made from these primitives, so walls, floor and large furniture must stay where they are. Detail, texture, dirt and light are free.
- Doors are painted closed; the door transition shows them opening.
- Glass props (see-through) need the glass layer in the PSD (D-042).
