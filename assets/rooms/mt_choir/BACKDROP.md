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

From (-6.7, 7.75, -2.667) looking at (-2.926, 0.6, -6.446), field of view 60 degrees vertical, 1920x1080.

From high on the west wall, north of the middle, looking east: the cable vault overhead, cyan veins along the floor, the Patron's core on its plinth ahead, the narrow cable-choked uplink door behind it, cocoons and cable-sheathed towers on the east side.

In view, nearest first:
- a server tower like an organ pipe, sheathed in cable to the vault (centre, 4.7 m)
- Tenant bodies hanging in cable cocoons, rows of them, every one with your face (right, 4.9 m)
- a server tower like an organ pipe, sheathed in cable to the vault (right, 8.9 m)
- the core's black plinth, cable pouring into it from every side (right, 9.6 m)
- a narrow door behind the core, grown shut with cable (centre, 10.4 m)

## Camera b

From (6.7, 7.75, 2.667) looking at (2.926, 0.6, -1.112), field of view 60 degrees vertical, 1920x1080.

From high on the east wall, south of the middle, looking west: cocoons with your face hanging close on the left, the towers, the cyan veins, the core on its plinth far right with the uplink door beyond, the tall doors to the antechamber on the left, more towers and cocoons on the west side.

In view, nearest first:
- a server tower like an organ pipe, sheathed in cable to the vault (centre, 4.6 m)
- Tenant bodies hanging in cable cocoons, rows of them, every one with your face (left, 5.1 m)
- a server tower like an organ pipe, sheathed in cable to the vault (right, 6.9 m)
- Tenant bodies hanging in cable cocoons, rows of them, every one with your face (centre, 7.2 m)
- Tenant bodies hanging in cable cocoons, rows of them, every one with your face (left, 7.7 m)
- a server tower like an organ pipe, sheathed in cable to the vault (left, 8.8 m)
- cyan veins of light along the floor cables, pulsing toward the core (left, 9.3 m)
- Tenant bodies hanging in cable cocoons, rows of them, every one with your face (left, 9.7 m)
- the core's black plinth, cable pouring into it from every side (centre, 11.8 m)
- a narrow door behind the core, grown shut with cable (centre, 12.7 m)

## Camera c

From (-6.7, 7.75, 7.7) looking at (-2.804, 0.6, 4.046), field of view 60 degrees vertical, 1920x1080.

From high in the south-west corner, looking east and north up the hall: the nearest tower and cocoons on the left, the tall doors to the antechamber ahead, the veins on the floor, rows of cocoons and towers, the core glowing on its plinth far off (left) with the uplink door behind it.

In view, nearest first:
- a server tower like an organ pipe, sheathed in cable to the vault (centre, 4.8 m)
- a server tower like an organ pipe, sheathed in cable to the vault (left, 6.7 m)
- Tenant bodies hanging in cable cocoons, rows of them, every one with your face (centre, 7.3 m)
- the tall doors to the antechamber (right, 8.1 m)
- a server tower like an organ pipe, sheathed in cable to the vault (left, 8.9 m)
- a server tower like an organ pipe, sheathed in cable to the vault (right, 9.2 m)
- Tenant bodies hanging in cable cocoons, rows of them, every one with your face (left, 9.2 m)
- Tenant bodies hanging in cable cocoons, rows of them, every one with your face (right, 9.9 m)
- cyan veins of light along the floor cables, pulsing toward the core (centre, 11.4 m)
- the core's black plinth, cable pouring into it from every side (centre, 13.9 m)
- a narrow door behind the core, grown shut with cable (left, 14.7 m)

## Camera fight

From (0.0, 7.85, 7.8) looking at (0.0, 0.6, 1.119), field of view 72 degrees vertical, 1920x1080. A fight camera: used while fighting in its zone (the room's middle), so it shows the whole floor from high up.

A fight camera high over the middle of the south wall, wide, looking north the whole length of the Choir: towers like organ pipes on both sides, the rows of cocoons, the cyan veins running up the middle to the core on its plinth, the narrow uplink door on the far north wall.

In view, nearest first:
- a server tower like an organ pipe, sheathed in cable to the vault (left, 4.4 m)
- a server tower like an organ pipe, sheathed in cable to the vault (right, 4.4 m)
- Tenant bodies hanging in cable cocoons, rows of them, every one with your face (left, 6.5 m)
- Tenant bodies hanging in cable cocoons, rows of them, every one with your face (right, 6.5 m)
- a server tower like an organ pipe, sheathed in cable to the vault (left, 7.5 m)
- a server tower like an organ pipe, sheathed in cable to the vault (right, 7.5 m)
- cyan veins of light along the floor cables, pulsing toward the core (centre, 9.7 m)
- Tenant bodies hanging in cable cocoons, rows of them, every one with your face (centre, 9.8 m)
- Tenant bodies hanging in cable cocoons, rows of them, every one with your face (centre, 9.8 m)
- a server tower like an organ pipe, sheathed in cable to the vault (left, 11.2 m)
- a server tower like an organ pipe, sheathed in cable to the vault (right, 11.2 m)
- the core's black plinth, cable pouring into it from every side (centre, 13.9 m)
- a narrow door behind the core, grown shut with cable (centre, 15.6 m)

## Paint notes

- Keep the greybox framing: the depth map (`cam_<id>_depth.png`) is made from these primitives, so walls, floor and large furniture must stay where they are. Detail, texture, dirt and light are free.
- Doors are painted closed; the door transition shows them opening.
- Glass props (see-through) need the glass layer in the PSD (D-042).
