# Orison checkpoint (`lz_checkpoint`)

Act I, The Lazaret. Draft room (D-290): primitives only, ready for its backdrops.

**In play:** The act's boss fight: the first Hollow, with two Grey guards.

## The room

Orison's checkpoint between the lab and the lift: a sandbagged barricade with a steel gate across the north side, a guard booth with bulletproof glass, burned bodies, scorch marks, spent casings, an Orison banner. Floodlights on stands throw harsh white light and long shadows.

Size: 10 m wide (x) by 10 m deep (z), walls 3.5 m high. North is the far wall (z = -5.0), south the near wall (z = +5.0).

Doors:
- to **Security wing**: the door to security
- to **Lift lobby**: the barricade's steel gate (starts locked)

Not part of the backdrop (3D models drawn live over it, listed in ToDo): enemies, pickups, and meshes (none).

## Camera a

From (-4.65, 3.25, -4.7) looking at (1.2, 0.7, -0.75), field of view 60 degrees vertical, 1920x1080.

From the south-east corner: the floodlit checkpoint, sandbag walls flanking the steel gate on the north side under an Orison banner, the burned bodies, the gate control post.

In view, nearest first:
- a floodlight on a stand, blazing (right, 2.9 m)
- an Orison banner over the gate (left, 3.8 m)
- the barricade's steel gate (left, 4.2 m)
- the gate's control post with a big green button (left, 5.5 m)
- a sandbag wall (left, 7.6 m)
- burned bodies under a scorch mark (centre, 8.7 m)
- the door to security (right, 9.4 m)
- a floodlight on a stand (centre, 10.9 m)

## Camera b

From (4.65, 3.25, 4.7) looking at (-1.2, 0.7, 0.75), field of view 60 degrees vertical, 1920x1080.

From the north-west corner looking back: the guard booth, the floodlight stands, the scorch marks, the door to security in the south wall.

In view, nearest first:
- a floodlight on a stand (right, 2.7 m)
- the door to security (left, 4.2 m)
- burned bodies under a scorch mark (centre, 5.6 m)
- a sandbag wall (right, 6.5 m)
- a guard booth with bulletproof glass (left, 8.2 m)
- the gate's control post with a big green button (right, 8.5 m)
- an Orison banner over the gate (right, 9.0 m)
- the barricade's steel gate (right, 9.4 m)
- a floodlight on a stand, blazing (centre, 10.7 m)
- a sandbag wall (centre, 11.1 m)

## Paint notes

- Keep the greybox framing: the depth map (`cam_<id>_depth.png`) is made from these primitives, so walls, floor and large furniture must stay where they are. Detail, texture, dirt and light are free.
- Doors are painted closed; the door transition shows them opening.
- Glass props (see-through) need the glass layer in the PSD (D-042).
