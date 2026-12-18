# B4 stairwell (`lz_stairwell`)

Act I, The Lazaret. Draft room (D-290): primitives only, ready for its backdrops.

**In play:** The B4 hub: the way up is behind a security shutter until the power is on. Unbolts the hall's east door.

## The room

A tall concrete stairwell two storeys high: flights of steel stairs with yellow-striped nosings zigzag up the north and west walls to a landing; a red security shutter blocks the top flight. Exposed conduit, level markers painted on the concrete (B4, B3), a fire hose cabinet. Red emergency light from below; when the power returns, white light from the landing.

Size: 8 m wide (x) by 8 m deep (z), walls 6.0 m high. North is the far wall (z = -4.0), south the near wall (z = +4.0).

Doors:
- to **Hall**: a fire door to the hall, with a heavy bolt on this side (starts locked)
- to **B4 east corridor**: the fire door to the corridor
- to **Generator room**: a yellow-striped plant room door, DANGER HIGH VOLTAGE
- to **B3 research lab**: the top of the stairs behind the red security shutter (starts locked)
- to **Maintenance passage**: a maintenance hatch high on the wall, a ladder up to it (starts locked)

Not part of the backdrop (3D models drawn live over it, listed in ToDo): enemies, pickups, and meshes (bucket, cardboard_box).

## Camera a

From (-3.7, 5.75, 0.0) looking at (-0.604, 0.6, -2.918), field of view 60 degrees vertical, 1920x1080.

Very high on the west wall at the middle, looking north-east: the landing below, the second flight climbing along the north wall to the red shutter and its sparking motor; the plant room door on the east wall. Variant 'powered': white light from the landing, the shutter raised, no sparks.

In view, nearest first:
- the mid landing high on the north-west corner (centre, 4.3 m)
- the concrete under the landing (centre, 5.5 m)
- a fire hose cabinet (right, 6.2 m)
- a yellow-striped plant room door, DANGER HIGH VOLTAGE (right, 7.6 m)
- the top of the stairs behind the red security shutter (centre, 8.0 m)

## Camera b

From (3.7, 5.75, 3.7) looking at (0.473, 0.6, 0.927), field of view 60 degrees vertical, 1920x1080.

High in the south-east corner looking north-west: the corridor and hall fire doors in the south wall below, the first flight climbing the west wall to the landing, B4 painted on the concrete. Variant 'powered' as for a.

In view, nearest first:
- a fire hose cabinet (right, 4.2 m)
- a fire door to the hall, with a heavy bolt on this side (centre, 4.2 m)
- a yellow-striped plant room door, DANGER HIGH VOLTAGE (right, 5.4 m)
- the fire door to the corridor (left, 6.0 m)
- B4 painted large on the concrete (left, 7.2 m)
- the top of the stairs behind the red security shutter (right, 7.6 m)
- the first flight of steel stairs up the west wall (centre, 7.8 m)
- the concrete under the landing (centre, 8.9 m)

## Paint notes

- Keep the greybox framing: the depth map (`cam_<id>_depth.png`) is made from these primitives, so walls, floor and large furniture must stay where they are. Detail, texture, dirt and light are free.
- Doors are painted closed; the door transition shows them opening.
- Glass props (see-through) need the glass layer in the PSD (D-042).
