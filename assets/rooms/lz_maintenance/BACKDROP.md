# Maintenance passage (`lz_maintenance`)

Act I, The Lazaret. Draft room (D-290): primitives only, ready for its backdrops.

**In play:** A relay node before the checkpoint, and a hatch down to the stairwell (a shortcut).

## The room

A narrow maintenance passage: pipes and ducts along both walls, steam from a cracked joint, grated floor over a sump, tool lockers, a floor hatch with a ladder down at the south end. A relay node in an alcove glowing cyan. Amber work lights.

Size: 4 m wide (x) by 12 m deep (z), walls 3.0 m high. North is the far wall (z = -6.0), south the near wall (z = +6.0).

Doors:
- to **Security wing**: the service door to security
- to **B4 stairwell**: a floor hatch with a ladder down (drawn as a hatch in the south wall) (starts locked)

Not part of the backdrop (3D models drawn live over it, listed in ToDo): enemies, pickups, and meshes (relay_node).

## Camera a

From (-1.65, 2.75, -5.7) looking at (0.48, 0.7, -0.9), field of view 60 degrees vertical, 1920x1080.

The south half from the hatch end: pipes and ducts on both walls, the floor grate over the sump, steam from a cracked joint.

In view, nearest first:
- an alcove of cables where the relay node stands, glowing cyan (right, 2.0 m)
- orange tool lockers (centre, 5.1 m)
- thick pipes along the west wall (right, 5.1 m)
- ducts along the east wall (centre, 6.2 m)
- a floor grate over a dark sump (centre, 7.3 m)
- a floor hatch with a ladder down (drawn as a hatch in the south wall) (centre, 11.2 m)

## Camera b

From (1.65, 2.75, 5.7) looking at (-0.48, 0.7, 0.9), field of view 60 degrees vertical, 1920x1080.

The north half: the relay node glowing cyan in its alcove of cables on the west wall, orange tool lockers on the east wall, the service door to security ahead.

In view, nearest first:
- ducts along the east wall (right, 4.9 m)
- a floor grate over a dark sump (centre, 5.6 m)
- thick pipes along the west wall (centre, 6.4 m)
- orange tool lockers (right, 7.2 m)
- an alcove of cables where the relay node stands, glowing cyan (centre, 10.1 m)
- the service door to security (centre, 11.2 m)

## Paint notes

- Keep the greybox framing: the depth map (`cam_<id>_depth.png`) is made from these primitives, so walls, floor and large furniture must stay where they are. Detail, texture, dirt and light are free.
- Doors are painted closed; the door transition shows them opening.
- Glass props (see-through) need the glass layer in the PSD (D-042).
