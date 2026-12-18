# Orison checkpoint (`lz_checkpoint`)

Act I, The Lazaret. Draft room (D-290): primitives only, ready for its backdrops.

**In play:** The act's boss fight: the first Hollow, with two Grey guards.

## The room

Orison's checkpoint between the lab and the lift: a sandbagged barricade with a steel gate across the north side, a guard booth with bulletproof glass, burned bodies, scorch marks, spent casings, an Orison banner. Floodlights on stands throw harsh white light and long shadows.

Size: 10 m wide (x) by 10 m deep (z), walls 3.5 m high. North is the far wall (z = -5.0), south the near wall (z = +5.0).

Doors:
- to **Security wing**: the door to security
- to **Lift lobby**: the barricade's steel gate (starts locked)

Not part of the backdrop (3D models drawn live over it, listed in ToDo): enemies, pickups, and meshes (barrel, crate, traffic_cone).

## Camera a

From (-4.7, 3.25, 0.0) looking at (-2.489, 0.6, -2.188), field of view 60 degrees vertical, 1920x1080.

On the west wall at the middle, looking north-east: the sandbag walls flanking the steel gate under the Orison banner, the gate control post, the floodlight on the west side.

In view, nearest first:
- a floodlight on a stand, blazing (centre, 2.1 m)
- a sandbag wall (centre, 4.5 m)
- the barricade's steel gate (centre, 6.6 m)
- the gate's control post with a big green button (centre, 7.4 m)
- a sandbag wall (right, 7.7 m)

## Camera b

From (4.7, 3.25, 4.7) looking at (2.413, 0.6, 2.591), field of view 60 degrees vertical, 1920x1080.

From the south-east corner looking north-west: the traffic cones, the burning bodies under their scorch mark, the guard booth, the door to security in the south wall.

In view, nearest first:
- a floodlight on a stand (right, 3.2 m)
- the door to security (left, 3.9 m)
- burned bodies under a scorch mark (centre, 5.7 m)
- a sandbag wall (right, 6.9 m)
- a guard booth with bulletproof glass (left, 7.0 m)
- the gate's control post with a big green button (right, 8.5 m)
- the barricade's steel gate (right, 9.0 m)
- a floodlight on a stand, blazing (centre, 9.3 m)
- a sandbag wall (centre, 10.2 m)

## Camera fight

From (0.0, 3.35, 4.8) looking at (0.0, 0.6, 0.902), field of view 72 degrees vertical, 1920x1080. A fight camera: used while fighting in its zone (the room's middle), so it shows the whole floor from high up.

High over the middle of the south wall, wide: the whole floor at once, for fights. The whole floodlit checkpoint: barricade, gate, booth, bodies.

In view, nearest first:
- a guard booth with bulletproof glass (left, 2.8 m)
- a floodlight on a stand (right, 3.9 m)
- burned bodies under a scorch mark (centre, 4.6 m)
- a floodlight on a stand, blazing (left, 6.0 m)
- a sandbag wall (left, 8.3 m)
- a sandbag wall (right, 8.3 m)
- an Orison banner over the gate (centre, 8.5 m)
- the gate's control post with a big green button (centre, 9.3 m)
- the barricade's steel gate (centre, 9.3 m)

## Paint notes

- Keep the greybox framing: the depth map (`cam_<id>_depth.png`) is made from these primitives, so walls, floor and large furniture must stay where they are. Detail, texture, dirt and light are free.
- Doors are painted closed; the door transition shows them opening.
- Glass props (see-through) need the glass layer in the PSD (D-042).
