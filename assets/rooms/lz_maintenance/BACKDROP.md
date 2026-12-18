# Maintenance passage (`lz_maintenance`)

Act I, The Lazaret. Draft room (D-290): primitives only, ready for its backdrops.

**In play:** A relay node before the checkpoint, and a hatch down to the stairwell (a shortcut).

## The room

A narrow maintenance passage: pipes and ducts along both walls, steam from a cracked joint, grated floor over a sump, tool lockers, a floor hatch with a ladder down at the south end. A relay node in an alcove glowing cyan. Amber work lights.

Size: 7.23 m wide (x) by 5.8 m deep (z), walls 3.0 m high. North is the far wall (z = -2.9), south the near wall (z = +2.9).

Doors:
- to **B3 north corridor**: a door
- to **B3 east corridor**: a door
- to **Pharmacy store**: a floor hatch with a ladder down to B4

Not part of the backdrop (3D models drawn live over it, listed in ToDo): enemies, pickups, and meshes (bucket, gas_canister, relay_node).

## Camera a

From (-1.808, 2.75, -2.6) looking at (-1.808, 0.6, 0.422), field of view 60 degrees vertical, 1920x1080.

From high in the north-west corner, looking south: the relay node glowing in its alcove beside the camera, the orange tool lockers, the service door to security at the north end.

In view, nearest first:
- an alcove of cables where the relay node stands, glowing cyan (right, 1.7 m)
- thick pipes along the west wall (right, 2.6 m)
- a floor grate over a dark sump (left, 4.0 m)

## Camera b

From (1.808, 2.75, -2.6) looking at (1.808, 0.6, 0.422), field of view 60 degrees vertical, 1920x1080.

From high in the north-east corner, looking south: pipes and ducts on both walls, the floor grate over the sump, steam from a cracked joint.

In view, nearest first:
- ducts along the east wall (left, 2.3 m)
- orange tool lockers (left, 2.5 m)
- a door (left, 3.1 m)
- a floor grate over a dark sump (right, 4.0 m)

## Paint notes

- Keep the greybox framing: the depth map (`cam_<id>_depth.png`) is made from these primitives, so walls, floor and large furniture must stay where they are. Detail, texture, dirt and light are free.
- Doors are painted closed; the door transition shows them opening.
- Glass props (see-through) need the glass layer in the PSD (D-042).
