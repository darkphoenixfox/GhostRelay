# The Choir (`mt_choir`)

Act III, The Mast. Draft room (D-290): primitives only, ready for its backdrops.

**In play:** The Patron's server hall: their core, which cracks under your blows. Their voice grows with every body you've lost.

## The room

The Choir, the Patron's server hall at the top of the Mast: a cathedral of Greywire. Server towers stand like organ pipes under cable so thick it has become walls and vaults; between them hang Tenant bodies in cable cocoons, rows and rows of them, all with your face. At the far end the Patron's core: a great sphere of black glass and cable on a plinth, lit from inside. Cyan light pulses along every cable toward it, like breathing.

Size: 14 m wide (x) by 16 m deep (z), walls 8.0 m high. North is the far wall (z = -8.0), south the near wall (z = +8.0).

Doors:
- to **Choir antechamber**: the tall doors to the antechamber
- to **The uplink**: a narrow door behind the core, grown shut with cable (starts locked)

Not part of the backdrop (3D models drawn live over it, listed in ToDo): enemies, pickups, and meshes (patron_core).

## Camera a

From (-6.7, 7.35, -7.7) looking at (-3.284, 0.6, -3.887), field of view 60 degrees vertical, 1920x1080.

From high in the north-west corner, looking south-east: the cable vault overhead, cyan veins along the floor, the Patron's core on its plinth ahead, the narrow cable-choked uplink door behind it, cocoons and cable-sheathed towers on the east side.

In view, nearest first:
- a server tower like an organ pipe, sheathed in cable to the vault (centre, 5.4 m)
- a narrow door behind the core, grown shut with cable (left, 7.6 m)
- a server tower like an organ pipe, sheathed in cable to the vault (right, 7.9 m)
- Tenant bodies hanging in cable cocoons, rows of them, every one with your face (centre, 8.2 m)
- the core's black plinth, cable pouring into it from every side (centre, 9.8 m)
- Tenant bodies hanging in cable cocoons, rows of them, every one with your face (right, 10.4 m)
- Tenant bodies hanging in cable cocoons, rows of them, every one with your face (centre, 10.6 m)
- cyan veins of light along the floor cables, pulsing toward the core (centre, 12.9 m)
- the tall doors to the antechamber (right, 14.3 m)

## Camera b

From (6.7, 7.35, -2.367) looking at (3.284, 0.6, 1.447), field of view 60 degrees vertical, 1920x1080.

From high over the middle of the east wall, looking south-west: cocoons with your face hanging close on the left, the towers, the cyan veins, the core on its plinth far right with the uplink door beyond, the tall doors to the antechamber on the left, more towers and cocoons on the west side.

In view, nearest first:
- a server tower like an organ pipe, sheathed in cable to the vault (centre, 5.5 m)
- Tenant bodies hanging in cable cocoons, rows of them, every one with your face (centre, 5.8 m)
- the core's black plinth, cable pouring into it from every side (right, 7.4 m)
- a server tower like an organ pipe, sheathed in cable to the vault (left, 7.5 m)
- Tenant bodies hanging in cable cocoons, rows of them, every one with your face (centre, 8.0 m)
- Tenant bodies hanging in cable cocoons, rows of them, every one with your face (right, 8.2 m)
- Tenant bodies hanging in cable cocoons, rows of them, every one with your face (centre, 10.4 m)
- cyan veins of light along the floor cables, pulsing toward the core (centre, 10.5 m)
- the tall doors to the antechamber (centre, 12.7 m)

## Camera c

From (-6.2, 7.35, 2.967) looking at (-2.784, 0.6, 6.78), field of view 60 degrees vertical, 1920x1080.

From high in the south-west corner, looking south-east: the nearest tower and cocoons on the left, the tall doors to the antechamber ahead, the veins on the floor, rows of cocoons and towers, the core glowing on its plinth far off (left) with the uplink door behind it.

In view, nearest first:
- a server tower like an organ pipe, sheathed in cable to the vault (centre, 4.9 m)
- Tenant bodies hanging in cable cocoons, rows of them, every one with your face (left, 5.4 m)
- Tenant bodies hanging in cable cocoons, rows of them, every one with your face (left, 7.8 m)
- cyan veins of light along the floor cables, pulsing toward the core (left, 7.9 m)
- the tall doors to the antechamber (centre, 9.3 m)

## Camera fight

From (0.0, 7.35, 7.8) looking at (0.0, 0.6, 1.466), field of view 72 degrees vertical, 1920x1080. A fight camera: used while fighting in its zone (the room's middle), so it shows the whole floor from high up.

A fight camera, wide. From high over the middle of the south wall, looking north: towers like organ pipes on both sides, the rows of cocoons, the cyan veins running up the middle to the core on its plinth, the narrow uplink door on the far north wall.

In view, nearest first:
- a server tower like an organ pipe, sheathed in cable to the vault (left, 4.0 m)
- a server tower like an organ pipe, sheathed in cable to the vault (right, 4.0 m)
- Tenant bodies hanging in cable cocoons, rows of them, every one with your face (left, 6.1 m)
- Tenant bodies hanging in cable cocoons, rows of them, every one with your face (right, 6.1 m)
- a server tower like an organ pipe, sheathed in cable to the vault (left, 7.1 m)
- a server tower like an organ pipe, sheathed in cable to the vault (right, 7.1 m)
- cyan veins of light along the floor cables, pulsing toward the core (centre, 9.3 m)
- Tenant bodies hanging in cable cocoons, rows of them, every one with your face (centre, 9.4 m)
- Tenant bodies hanging in cable cocoons, rows of them, every one with your face (centre, 9.4 m)
- a server tower like an organ pipe, sheathed in cable to the vault (left, 10.9 m)
- a server tower like an organ pipe, sheathed in cable to the vault (right, 10.9 m)
- the core's black plinth, cable pouring into it from every side (centre, 13.6 m)
- a narrow door behind the core, grown shut with cable (centre, 15.3 m)

## Paint notes

- Keep the greybox framing: the depth map (`cam_<id>_depth.png`) is made from these primitives, so walls, floor and large furniture must stay where they are. Detail, texture, dirt and light are free.
- Doors are painted closed; the door transition shows them opening.
- Glass props (see-through) need the glass layer in the PSD (D-042).
