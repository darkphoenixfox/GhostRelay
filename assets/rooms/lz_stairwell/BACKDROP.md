# B4 stairwell (`lz_stairwell`)

Act I, The Lazaret. Draft room (D-290): primitives only, ready for its backdrops.

**In play:** The B4 hub: the way up is behind a security shutter until the power is on. Unbolts the hall's east door.

## The room

A tall concrete stairwell two storeys high: flights of steel stairs with yellow-striped nosings zigzag up the north and west walls to a landing; a red security shutter blocks the top flight. Exposed conduit, level markers painted on the concrete (B4, B3), a fire hose cabinet. Red emergency light from below; when the power returns, white light from the landing.

Size: 8.0 m wide (x) by 8.09 m deep (z), walls 6.0 m high. North is the far wall (z = -4.045), south the near wall (z = +4.045).

Doors:
- to **B4 north corridor**: a door
- to **B3 north corridor**: a door (starts locked)

Not part of the backdrop (3D models drawn live over it, listed in ToDo): enemies, pickups, and meshes (bucket, cardboard_box).

## Camera a

From (3.7, 5.75, 0.0) looking at (0.833, 0.6, -3.143), field of view 60 degrees vertical, 1920x1080.

From high over the middle of the east wall, looking north-west: the landing below, the second flight climbing along the north wall to the red shutter and its sparking motor; the plant room door on the east wall. Variant 'powered': white light from the landing, the shutter raised, no sparks.

In view, nearest first:
- the second flight up along the north wall to B3 (centre, 3.6 m)
- the first flight of steel stairs up the west wall (left, 5.8 m)
- the mid landing high on the north-west corner (left, 6.1 m)
- the concrete under the landing (centre, 7.3 m)

## Camera b

From (3.7, 5.75, 3.745) looking at (0.821, 0.6, 0.613), field of view 60 degrees vertical, 1920x1080.

From high in the south-east corner, looking north-west: the corridor and hall fire doors in the south wall below, the first flight climbing the west wall to the landing, B4 painted on the concrete. Variant 'powered' as for a.

In view, nearest first:
- a fire hose cabinet (right, 4.3 m)
- a door (left, 4.4 m)
- a door (left, 5.1 m)
- B4 painted large on the concrete (left, 6.9 m)
- the first flight of steel stairs up the west wall (left, 7.6 m)
- the concrete under the landing (centre, 9.0 m)

## Paint notes

- Keep the greybox framing: the depth map (`cam_<id>_depth.png`) is made from these primitives, so walls, floor and large furniture must stay where they are. Detail, texture, dirt and light are free.
- Doors are painted closed; the door transition shows them opening.
- Glass props (see-through) need the glass layer in the PSD (D-042).
