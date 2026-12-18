# Maintenance passage (`lz_maintenance`)

Act I, The Lazaret. Draft room (D-290): primitives only, ready for its backdrops.

**In play:** A relay node before the checkpoint, and a hatch down to the stairwell (a shortcut).

## The room

A narrow maintenance passage: pipes and ducts along both walls, steam from a cracked joint, grated floor over a sump, tool lockers, a floor hatch with a ladder down at the south end. A relay node in an alcove glowing cyan. Amber work lights.

Size: 4 m wide (x) by 12 m deep (z), walls 3.0 m high. North is the far wall (z = -6.0), south the near wall (z = +6.0).

Doors:
- to **Security wing**: the service door to security
- to **B4 stairwell**: a floor hatch with a ladder down (drawn as a hatch in the south wall) (starts locked)

Not part of the backdrop (3D models drawn live over it, listed in ToDo): enemies, pickups, and meshes (bucket, gas_canister, relay_node).

## Camera a

From (-1.7, 2.75, -2.0) looking at (0.261, 0.6, -4.299), field of view 60 degrees vertical, 1920x1080.

On the west wall, north third, looking north-east: the relay node glowing in its alcove beside the camera, the orange tool lockers, the service door to security at the north end.

In view, nearest first:
- an alcove of cables where the relay node stands, glowing cyan (left, 2.1 m)
- orange tool lockers (right, 2.8 m)
- the service door to security (centre, 4.3 m)

## Camera b

From (1.7, 2.75, 2.0) looking at (-0.261, 0.6, -0.299), field of view 60 degrees vertical, 1920x1080.

On the east wall at the middle, looking north: pipes and ducts on both walls, the floor grate over the sump, steam from a cracked joint.

In view, nearest first:
- ducts along the east wall (right, 1.4 m)
- a floor grate over a dark sump (centre, 3.1 m)
- thick pipes along the west wall (left, 3.5 m)
- orange tool lockers (right, 3.5 m)
- an alcove of cables where the relay node stands, glowing cyan (centre, 6.4 m)
- the service door to security (right, 6.8 m)

## Camera c

From (-1.7, 2.75, 5.7) looking at (0.364, 0.6, 3.493), field of view 60 degrees vertical, 1920x1080.

From the south-west corner looking north-east: the hatch end, the bucket and gas canister, the grate and the steam beyond.

In view, nearest first:
- a floor hatch with a ladder down (drawn as a hatch in the south wall) (right, 1.7 m)
- thick pipes along the west wall (left, 3.8 m)
- a floor grate over a dark sump (left, 5.3 m)
- an alcove of cables where the relay node stands, glowing cyan (left, 6.6 m)
- orange tool lockers (left, 7.5 m)
- the service door to security (left, 8.8 m)

## Paint notes

- Keep the greybox framing: the depth map (`cam_<id>_depth.png`) is made from these primitives, so walls, floor and large furniture must stay where they are. Detail, texture, dirt and light are free.
- Doors are painted closed; the door transition shows them opening.
- Glass props (see-through) need the glass layer in the PSD (D-042).
