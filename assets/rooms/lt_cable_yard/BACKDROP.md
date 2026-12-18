# Cable yard (`lt_cable_yard`)

Act II, Lowtide. Draft room (D-290): primitives only, ready for its backdrops.

**In play:** The tram's far end (the shortcut) and the way to the bridge gate. Pickers camp here; sweepers once you carry the bridge pass.

## The room

Late 22nd century Lowtide, a drowned cyberpunk city in endless rain: towers choked in black cable, neon signs in a dozen scripts bleeding into puddles, rust, wet concrete and plastic sheeting. Outdoors: a utility yard by the river: cable drums taller than a person wound with black cable, pylons strangled in it, a tram terminus with a tram car standing at it, a Picker camp of tarps around a burning barrel. Towers all round, the bridge's lights to the north. Rain, firelight, neon.

Size: 14 m wide (x) by 12 m deep (z), walls 7.0 m high. North is the far wall (z = -6.0), south the near wall (z = +6.0).

Doors:
- to **Server cafe**: the server cafe's glass door, screens glowing behind it
- to **Bridge gate**: a gap in the yard fence toward the bridge lights

Not part of the backdrop (3D models drawn live over it, listed in ToDo): enemies, pickups, and meshes (barrel, crate, gas_canister, traffic_cone).

## Camera a

From (-6.7, 6.75, -5.7) looking at (-3.312, 0.6, -2.312), field of view 60 degrees vertical, 1920x1080.

From high in the north-west corner, looking south-east: the burning barrel and the terminus platform, the server cafe's door on the west wall, the Picker camp on the right, the cable drums, the strangled pylon and the fence gap toward the bridge far right.

In view, nearest first:
- the fence and towers to the north, the bridge's lights beyond (left, 5.4 m)
- a gap in the yard fence toward the bridge lights (left, 7.3 m)
- a cable drum taller than a person, wound with black cable (centre, 7.5 m)
- a burning barrel (right, 8.6 m)
- the tram's cab, its key switch (right, 9.8 m)
- a second cable drum (centre, 10.8 m)
- the tram standing at the terminus along the south side (centre, 11.8 m)
- the terminus platform edge (centre, 12.3 m)
- a Picker camp: tarps over a scrap shelter, stripped cable in coils (centre, 12.8 m)

## Camera b

From (2.033, 6.75, -5.7) looking at (2.033, 0.6, -0.909), field of view 60 degrees vertical, 1920x1080.

From high over the middle of the north wall, looking south: the smaller drum, the barrel on the left, the pylon on the right, the big drum, the cafe door far left, the fence gap to the bridge on the right.

In view, nearest first:
- a pylon strangled in black cable (left, 3.8 m)
- a cable drum taller than a person, wound with black cable (right, 6.7 m)
- a second cable drum (centre, 8.0 m)
- a Picker camp: tarps over a scrap shelter, stripped cable in coils (centre, 9.0 m)
- a burning barrel (right, 9.4 m)
- the tram standing at the terminus along the south side (centre, 10.6 m)
- the tram's cab, its key switch (right, 10.6 m)
- the terminus platform edge (centre, 10.8 m)
- the server cafe's glass door, screens glowing behind it (centre, 11.6 m)

## Camera c

From (2.633, 6.75, -5.7) looking at (2.633, 0.6, -0.909), field of view 60 degrees vertical, 1920x1080.

From high in the north-east corner, looking south: the Picker camp ahead, the platform on the left, the drums, the barrel, the pylon, the cafe door far left and the fence gap ahead.

In view, nearest first:
- a pylon strangled in black cable (left, 3.8 m)
- a cable drum taller than a person, wound with black cable (right, 6.7 m)
- a second cable drum (centre, 8.0 m)
- a Picker camp: tarps over a scrap shelter, stripped cable in coils (centre, 9.0 m)
- a burning barrel (right, 9.4 m)
- the tram standing at the terminus along the south side (centre, 10.6 m)
- the tram's cab, its key switch (right, 10.6 m)
- the terminus platform edge (centre, 10.8 m)
- the server cafe's glass door, screens glowing behind it (centre, 11.6 m)

## Paint notes

- Keep the greybox framing: the depth map (`cam_<id>_depth.png`) is made from these primitives, so walls, floor and large furniture must stay where they are. Detail, texture, dirt and light are free.
- Doors are painted closed; the door transition shows them opening.
- Glass props (see-through) need the glass layer in the PSD (D-042).
