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

From (-6.7, 6.75, 5.7) looking at (-3.312, 0.6, 2.312), field of view 60 degrees vertical, 1920x1080.

From the south-west corner high up, looking north-east: the burning barrel and the terminus platform, the server cafe's door on the west wall, the Picker camp on the right, the cable drums, the strangled pylon and the fence gap toward the bridge far right.

In view, nearest first:
- the tram's cab, its key switch (centre, 5.6 m)
- a burning barrel (centre, 7.3 m)
- the tram standing at the terminus along the south side (right, 7.7 m)
- the server cafe's glass door, screens glowing behind it (left, 7.7 m)
- the terminus platform edge (right, 9.4 m)
- a cable drum taller than a person, wound with black cable (left, 9.6 m)
- a second cable drum (centre, 11.2 m)
- a Picker camp: tarps over a scrap shelter, stripped cable in coils (right, 11.5 m)

## Camera b

From (2.033, 6.75, 5.7) looking at (2.033, 0.6, 0.909), field of view 60 degrees vertical, 1920x1080.

From the middle of the south side high over the tram, looking north-west: the smaller drum, the barrel on the left, the pylon on the right, the big drum, the cafe door far left, the fence gap to the bridge on the right.

In view, nearest first:
- the tram standing at the terminus along the south side (centre, 4.7 m)
- the terminus platform edge (centre, 6.7 m)
- a Picker camp: tarps over a scrap shelter, stripped cable in coils (right, 7.2 m)
- a burning barrel (left, 7.5 m)
- a second cable drum (centre, 8.6 m)
- the server cafe's glass door, screens glowing behind it (left, 9.2 m)
- a cable drum taller than a person, wound with black cable (left, 9.7 m)
- a gap in the yard fence toward the bridge lights (centre, 11.6 m)

## Camera c

From (6.7, 6.75, 5.7) looking at (3.312, 0.6, 2.312), field of view 60 degrees vertical, 1920x1080.

From the south-east corner, looking north-west: the Picker camp ahead, the platform on the left, the drums, the barrel, the pylon, the cafe door far left and the fence gap ahead.

In view, nearest first:
- a Picker camp: tarps over a scrap shelter, stripped cable in coils (centre, 7.2 m)
- the tram standing at the terminus along the south side (left, 7.2 m)
- a pylon strangled in black cable (right, 7.5 m)
- the terminus platform edge (centre, 8.9 m)
- the tram's cab, its key switch (left, 9.3 m)
- a second cable drum (centre, 9.5 m)
- a gap in the yard fence toward the bridge lights (right, 11.1 m)
- a burning barrel (left, 12.1 m)
- a cable drum taller than a person, wound with black cable (centre, 12.7 m)

## Camera fight

From (0.0, 6.85, 5.8) looking at (0.0, 0.6, -0.191), field of view 72 degrees vertical, 1920x1080. A fight camera: used while fighting in its zone (the room's middle), so it shows the whole floor from high up.

High over the middle of the south wall, wide (fov 72), looking down across the whole room for fights: the tram and its cab below, the platform, the barrel and camp either side, the drums, the pylon and the fence gap ahead.

In view, nearest first:
- the tram standing at the terminus along the south side (centre, 4.6 m)
- the tram's cab, its key switch (left, 4.6 m)
- the terminus platform edge (centre, 6.5 m)
- a Picker camp: tarps over a scrap shelter, stripped cable in coils (right, 7.3 m)
- a burning barrel (left, 7.6 m)
- a second cable drum (centre, 8.8 m)
- a pylon strangled in black cable (right, 9.4 m)
- the server cafe's glass door, screens glowing behind it (left, 9.5 m)
- a cable drum taller than a person, wound with black cable (left, 10.1 m)
- the fence and towers to the north, the bridge's lights beyond (centre, 10.6 m)
- a gap in the yard fence toward the bridge lights (centre, 12.3 m)

## Paint notes

- Keep the greybox framing: the depth map (`cam_<id>_depth.png`) is made from these primitives, so walls, floor and large furniture must stay where they are. Detail, texture, dirt and light are free.
- Doors are painted closed; the door transition shows them opening.
- Glass props (see-through) need the glass layer in the PSD (D-042).
