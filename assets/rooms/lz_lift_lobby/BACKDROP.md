# Lift lobby (`lz_lift_lobby`)

Act I, The Lazaret. Draft room (D-290): primitives only, ready for its backdrops.

**In play:** The lift needs its key, and she won't leave without the data core.

## The room

The service lift lobby: a pair of heavy lift doors on the north wall with a key switch, Orison's sealing order stencilled across them, benches, a dead plant, an evacuation map. Cold light.

Size: 8 m wide (x) by 6 m deep (z), walls 3.0 m high. North is the far wall (z = -3.0), south the near wall (z = +3.0).

Doors:
- to **Orison checkpoint**: the gate to the checkpoint
- to **Lift shaft**: the heavy service lift doors (starts locked)

Not part of the backdrop (3D models drawn live over it, listed in ToDo): enemies, pickups, and meshes (cardboard_box, trash_can).

## Camera a

From (-3.7, 2.75, 2.7) looking at (-1.563, 0.6, 0.563), field of view 60 degrees vertical, 1920x1080.

From the south-west corner looking north-east: the bench, the evacuation map on the west wall, the lift doors with Orison's stencilled order.

In view, nearest first:
- an evacuation map on the west wall (left, 2.4 m)
- a bench (centre, 2.8 m)
- the gate to the checkpoint (right, 2.9 m)
- a dead potted plant (right, 5.6 m)
- heavy service lift doors with 'SEALED BY ORDER OF ORISON' stencilled across (centre, 6.2 m)
- the heavy service lift doors (centre, 6.3 m)
- a key switch panel beside the lift (centre, 6.9 m)

## Camera b

From (3.7, 2.75, 2.7) looking at (1.563, 0.6, 0.563), field of view 60 degrees vertical, 1920x1080.

From the south-east corner looking north-west: the dead plant in the foreground, the lift doors and their key switch, the trash can.

In view, nearest first:
- the gate to the checkpoint (left, 2.9 m)
- a key switch panel beside the lift (right, 5.3 m)
- a bench (left, 5.7 m)
- heavy service lift doors with 'SEALED BY ORDER OF ORISON' stencilled across (centre, 6.2 m)
- the heavy service lift doors (centre, 6.3 m)
- an evacuation map on the west wall (left, 6.9 m)

## Camera fight

From (0.0, 2.85, 2.8) looking at (0.0, 0.6, -1.002), field of view 72 degrees vertical, 1920x1080. A fight camera: used while fighting in its zone (the room's middle), so it shows the whole floor from high up.

High over the middle of the south wall, wide: the whole floor at once, for fights. The lobby from wall to wall and the lift doors.

In view, nearest first:
- a bench (left, 2.5 m)
- an evacuation map on the west wall (left, 3.5 m)
- a key switch panel beside the lift (centre, 5.6 m)
- heavy service lift doors with 'SEALED BY ORDER OF ORISON' stencilled across (centre, 5.7 m)
- the heavy service lift doors (centre, 5.8 m)

## Paint notes

- Keep the greybox framing: the depth map (`cam_<id>_depth.png`) is made from these primitives, so walls, floor and large furniture must stay where they are. Detail, texture, dirt and light are free.
- Doors are painted closed; the door transition shows them opening.
- Glass props (see-through) need the glass layer in the PSD (D-042).
