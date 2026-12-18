# Orison checkpoint (`lz_checkpoint`)

Act I, The Lazaret. Draft room (D-290): primitives only, ready for its backdrops.

**In play:** The act's boss fight: the first Hollow, with two Grey guards.

## The room

Orison's checkpoint between the lab and the lift: a sandbagged barricade with a steel gate across the north side, a guard booth with bulletproof glass, burned bodies, scorch marks, spent casings, an Orison banner. Floodlights on stands throw harsh white light and long shadows.

Size: 8.93 m wide (x) by 11.29 m deep (z), walls 3.5 m high. North is the far wall (z = -5.645), south the near wall (z = +5.645).

Doors:
- to **B3 north corridor**: a door
- to **B3 east corridor**: a door
- to **Lift lobby**: a door (starts locked)

Not part of the backdrop (3D models drawn live over it, listed in ToDo): enemies, pickups, and meshes (barrel, crate, traffic_cone).

## Camera a

From (4.165, 3.25, -5.345) looking at (2.05, 0.6, -3.064), field of view 60 degrees vertical, 1920x1080.

From high in the north-east corner, looking south-west: the sandbag walls flanking the steel gate under the Orison banner, the gate control post, the floodlight on the west side.

In view, nearest first:
- a sandbag wall (centre, 3.3 m)
- the gate's control post with a big green button (right, 3.4 m)
- a floodlight on a stand (left, 5.5 m)
- a sandbag wall (right, 5.8 m)
- a door (right, 6.8 m)
- burned bodies under a scorch mark (centre, 7.7 m)
- a floodlight on a stand, blazing (right, 7.8 m)
- a shut door to the security lock: hazard tape, a quarantine notice (centre, 9.1 m)
- a guard booth with bulletproof glass (centre, 9.6 m)
- a door (centre, 10.4 m)
- a door (centre, 11.1 m)

## Camera b

From (4.165, 3.25, -1.582) looking at (2.05, 0.6, 0.699), field of view 60 degrees vertical, 1920x1080.

From high over the middle of the east wall, looking south-west: the traffic cones, the burning bodies under their scorch mark, the guard booth, the door to security in the south wall.

In view, nearest first:
- a floodlight on a stand (left, 3.4 m)
- burned bodies under a scorch mark (centre, 5.6 m)
- a floodlight on a stand, blazing (right, 5.7 m)
- a shut door to the security lock: hazard tape, a quarantine notice (right, 7.0 m)
- a guard booth with bulletproof glass (centre, 7.5 m)
- a door (centre, 8.3 m)
- a door (centre, 9.0 m)

## Camera c

From (4.165, 3.25, 2.182) looking at (2.05, 0.6, 4.463), field of view 60 degrees vertical, 1920x1080.

In view, nearest first:
- burned bodies under a scorch mark (right, 3.5 m)
- a guard booth with bulletproof glass (right, 5.4 m)
- a door (centre, 6.2 m)
- a door (right, 6.9 m)

## Camera fight

From (0.0, 3.35, 5.445) looking at (0.0, 0.6, 1.547), field of view 72 degrees vertical, 1920x1080. A fight camera: used while fighting in its zone (the room's middle), so it shows the whole floor from high up.

A fight camera, wide. From high over the middle of the south wall, looking north: the whole floor at once, for fights. The whole floodlit checkpoint: barricade, gate, booth, bodies.

In view, nearest first:
- a guard booth with bulletproof glass (left, 3.4 m)
- a floodlight on a stand (right, 4.3 m)
- burned bodies under a scorch mark (centre, 4.9 m)
- a shut door to the security lock: hazard tape, a quarantine notice (left, 5.4 m)
- a floodlight on a stand, blazing (left, 6.6 m)
- a door (left, 8.7 m)
- a sandbag wall (centre, 9.3 m)
- an Orison banner over the gate (centre, 9.6 m)
- a sandbag wall (centre, 9.7 m)
- the gate's control post with a big green button (centre, 10.3 m)

## Paint notes

- Keep the greybox framing: the depth map (`cam_<id>_depth.png`) is made from these primitives, so walls, floor and large furniture must stay where they are. Detail, texture, dirt and light are free.
- Doors are painted closed; the door transition shows them opening.
- Glass props (see-through) need the glass layer in the PSD (D-042).
