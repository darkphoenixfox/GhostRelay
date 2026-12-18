# Cooling plant (`mt_cooling`)

Act III, The Mast. Draft room (D-290): primitives only, ready for its backdrops.

**In play:** Three valves, opened in the order on the restart chart, cool the servers and release the heat lock.

## The room

The Mast's cooling plant: two tall chiller towers, a tangle of insulated pipes painted blue and red, three big valve wheels on the north wall stencilled PRIMARY, BYPASS and RETURN, a restart chart on the west wall, steel grating over a coolant sump. Steam from a split pipe. Amber work lights and red warning lamps.

Size: 9 m wide (x) by 9 m deep (z), walls 5.0 m high. North is the far wall (z = -4.5), south the near wall (z = +4.5).

Doors:
- to **Server floor**: the door to the server floor

Not part of the backdrop (3D models drawn live over it, listed in ToDo): enemies, pickups, and meshes (barrel, bucket, gas_canister, valve_wheel).

## Camera a

From (4.2, 4.75, 0.0) looking at (1.691, 0.6, -2.777), field of view 60 degrees vertical, 1920x1080.

From high over the middle of the east wall, looking north-west: the blue and red pipes and the three valve wheels under their stencilled labels on the north wall (left), the sump grating, the split pipe steaming on the east wall, the second chiller tower on the right.

In view, nearest first:
- a split pipe on the east wall, hissing steam (centre, 2.9 m)
- insulated pipes along the north wall, painted blue and red (centre, 5.3 m)
- steel grating over a coolant sump (centre, 5.7 m)
- stencilled labels over the three valve wheels: PRIMARY, BYPASS, RETURN (centre, 6.0 m)
- a laminated restart chart on the west wall (left, 6.7 m)

## Camera b

From (-4.2, 4.75, 4.2) looking at (-1.683, 0.6, 1.431), field of view 60 degrees vertical, 1920x1080.

From high in the south-west corner, looking north-east: the second chiller tower just below, the sump grating and the three valve wheels under the pipes on the right, the first chiller, the door to the server floor and the restart chart on the far west wall.

In view, nearest first:
- a tall chiller tower, frost-streaked steel (centre, 4.6 m)
- a laminated restart chart on the west wall (left, 4.8 m)
- a second chiller tower (right, 5.8 m)
- a split pipe on the east wall, hissing steam (centre, 8.4 m)
- steel grating over a coolant sump (centre, 8.7 m)
- the door to the server floor (right, 8.7 m)

## Paint notes

- Keep the greybox framing: the depth map (`cam_<id>_depth.png`) is made from these primitives, so walls, floor and large furniture must stay where they are. Detail, texture, dirt and light are free.
- Doors are painted closed; the door transition shows them opening.
- Glass props (see-through) need the glass layer in the PSD (D-042).
