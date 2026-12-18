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

Not part of the backdrop (3D models drawn live over it, listed in ToDo): enemies, pickups, and meshes (none).

## Camera a

From (-3.65, 5.75, -3.7) looking at (0.96, 0.7, -0.6), field of view 60 degrees vertical, 1920x1080.

The whole stairwell from the south-east, high up: the stairs climbing the west wall to the landing, the second flight along the north wall to the red shutter, the fire doors to the corridor (south) and the hall (west), the plant room door (east). Two painted variants: no power (red emergency light only) and powered (backdrop set 'powered', white light from the landing, the shutter raised).

In view, nearest first:
- the mid landing high on the north-west corner (centre, 3.2 m)
- the concrete under the landing (centre, 4.2 m)
- a red security shutter rolled down over the top of the stairs (left, 4.3 m)
- the second flight up along the north wall to B3 (left, 4.5 m)
- a fire door to the hall, with a heavy bolt on this side (right, 4.5 m)
- B4 painted large on the concrete (right, 5.0 m)
- the first flight of steel stairs up the west wall (right, 5.3 m)
- the top of the stairs behind the red security shutter (left, 6.5 m)
- the fire door to the corridor (right, 7.6 m)
- a yellow-striped plant room door, DANGER HIGH VOLTAGE (centre, 8.9 m)
- a fire hose cabinet (centre, 9.7 m)
- a maintenance hatch high on the wall, a ladder up to it (centre, 10.4 m)

## Camera b

From (3.65, 5.75, 3.7) looking at (-0.96, 0.7, 0.6), field of view 60 degrees vertical, 1920x1080.

In view, nearest first:
- a yellow-striped plant room door, DANGER HIGH VOLTAGE (right, 4.9 m)
- a red security shutter rolled down over the top of the stairs (right, 5.1 m)
- the second flight up along the north wall to B3 (right, 5.2 m)
- the fire door to the corridor (left, 6.2 m)
- the top of the stairs behind the red security shutter (right, 7.3 m)
- B4 painted large on the concrete (left, 7.8 m)
- the first flight of steel stairs up the west wall (centre, 8.2 m)
- the mid landing high on the north-west corner (centre, 8.2 m)
- the concrete under the landing (centre, 9.2 m)
- a fire door to the hall, with a heavy bolt on this side (centre, 9.3 m)

## Paint notes

- Keep the greybox framing: the depth map (`cam_<id>_depth.png`) is made from these primitives, so walls, floor and large furniture must stay where they are. Detail, texture, dirt and light are free.
- Doors are painted closed; the door transition shows them opening.
- Glass props (see-through) need the glass layer in the PSD (D-042).
