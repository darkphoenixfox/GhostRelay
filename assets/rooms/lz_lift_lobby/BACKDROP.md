# Lift lobby (`lz_lift_lobby`)

Act I, The Lazaret. Draft room (D-290): primitives only, ready for its backdrops.

**In play:** The lift needs its key, and she won't leave without the data core.

## The room

The service lift lobby: a pair of heavy lift doors on the north wall with a key switch, Orison's sealing order stencilled across them, benches, a dead plant, an evacuation map. Cold light.

Size: 8.0 m wide (x) by 4.09 m deep (z), walls 3.0 m high. North is the far wall (z = -2.045), south the near wall (z = +2.045).

Doors:
- to **Orison checkpoint**: a door
- to **Lift shaft**: a door (starts locked)

Not part of the backdrop (3D models drawn live over it, listed in ToDo): enemies, pickups, and meshes (cardboard_box, trash_can).

## Camera a

From (-3.7, 2.75, 1.745) looking at (-1.563, 0.6, -0.392), field of view 60 degrees vertical, 1920x1080.

From high in the south-west corner, looking north-east: the bench, the evacuation map on the west wall, the lift doors with Orison's stencilled order.

In view, nearest first:
- an evacuation map on the west wall (left, 1.7 m)
- a door (right, 1.8 m)
- a bench (centre, 2.4 m)
- heavy service lift doors with 'SEALED BY ORDER OF ORISON' stencilled across (centre, 5.1 m)
- a dead potted plant (right, 5.6 m)
- a key switch panel beside the lift (centre, 5.8 m)
- a door (right, 6.4 m)

## Camera b

From (2.0, 2.75, 1.745) looking at (2.0, 0.6, -1.277), field of view 60 degrees vertical, 1920x1080.

From high in the south-east corner, looking north: the dead plant in the foreground, the lift doors and their key switch, the trash can.

In view, nearest first:
- a door (right, 2.4 m)
- a key switch panel beside the lift (centre, 3.8 m)
- heavy service lift doors with 'SEALED BY ORDER OF ORISON' stencilled across (left, 3.9 m)

## Paint notes

- Keep the greybox framing: the depth map (`cam_<id>_depth.png`) is made from these primitives, so walls, floor and large furniture must stay where they are. Detail, texture, dirt and light are free.
- Doors are painted closed; the door transition shows them opening.
- Glass props (see-through) need the glass layer in the PSD (D-042).
