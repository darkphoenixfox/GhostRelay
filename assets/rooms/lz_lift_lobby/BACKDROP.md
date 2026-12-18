# Lift lobby (`lz_lift_lobby`)

Act I, The Lazaret. Draft room (D-290): primitives only, ready for its backdrops.

**In play:** The lift needs its key, and she won't leave without the data core.

## The room

The service lift lobby: a pair of heavy lift doors on the north wall with a key switch, Orison's sealing order stencilled across them, benches, a dead plant, an evacuation map. Cold light.

Size: 8 m wide (x) by 6 m deep (z), walls 3.0 m high. North is the far wall (z = -3.0), south the near wall (z = +3.0).

Doors:
- to **Orison checkpoint**: the gate to the checkpoint
- to **Lift shaft**: the heavy service lift doors (starts locked)

Not part of the backdrop (3D models drawn live over it, listed in ToDo): enemies, pickups, and meshes (none).

## Camera a

From (-3.7, 2.75, -2.65) looking at (-0.6, 0.7, 0.72), field of view 60 degrees vertical, 1920x1080.

From the south-west corner: the heavy lift doors on the north wall with Orison's stencilled order and the key switch, the bench, the dead plant, the evacuation map on the left wall.

In view, nearest first:
- an evacuation map on the west wall (right, 1.8 m)
- the heavy service lift doors (left, 2.8 m)
- a bench (right, 4.6 m)
- the gate to the checkpoint (centre, 6.7 m)
- a dead potted plant (centre, 8.6 m)

## Camera b

From (3.7, 2.75, 2.65) looking at (0.6, 0.7, -0.72), field of view 60 degrees vertical, 1920x1080.

In view, nearest first:
- the gate to the checkpoint (left, 2.8 m)
- a bench (left, 5.6 m)
- a key switch panel beside the lift (right, 5.7 m)
- heavy service lift doors with 'SEALED BY ORDER OF ORISON' stencilled across (centre, 6.6 m)
- the heavy service lift doors (centre, 6.7 m)
- an evacuation map on the west wall (left, 7.3 m)

## Paint notes

- Keep the greybox framing: the depth map (`cam_<id>_depth.png`) is made from these primitives, so walls, floor and large furniture must stay where they are. Detail, texture, dirt and light are free.
- Doors are painted closed; the door transition shows them opening.
- Glass props (see-through) need the glass layer in the PSD (D-042).
