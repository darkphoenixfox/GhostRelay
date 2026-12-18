# Observation room (`lz_observation`)

Act I, The Lazaret. Draft room (D-290): primitives only, ready for its backdrops.

**In play:** The lever settings, and the first look at the tank hall below through the glass.

## The room

A narrow observation room: a long sloped window filling the north wall, looking down into the tank hall (rows of tall glass vats lit sickly green); a control desk under the window with a coolant diagram pinned up, two office chairs. Dark room, lit by the green glow through the glass.

Size: 5.07 m wide (x) by 5.29 m deep (z), walls 3.0 m high. North is the far wall (z = -2.645), south the near wall (z = +2.645).

Doors:
- to **B3 north corridor**: a door

Not part of the backdrop (3D models drawn live over it, listed in ToDo): enemies, pickups, and meshes (office_chair).

## Camera a

From (-2.235, 2.75, -2.345) looking at (-0.116, 0.6, -0.19), field of view 60 degrees vertical, 1920x1080.

From high in the north-west corner, looking south-east: the long sloped window and the green-lit vats far below, the desk with the coolant diagram.

In view, nearest first:
- a coolant diagram on the desk (left, 1.7 m)
- the long sloped observation window; beyond it, far below, the tank hall's green-lit vats (left, 1.7 m)
- a control desk under the window (left, 2.7 m)
- a data pad glowing on the desk (left, 3.3 m)
- a door (centre, 5.6 m)

## Camera b

From (2.235, 2.75, 0.3) looking at (0.116, 0.6, 2.455), field of view 60 degrees vertical, 1920x1080.

From high over the middle of the east wall, looking south-west: the window, the desk with the glowing data pad, the two office chairs.

## Paint notes

- Keep the greybox framing: the depth map (`cam_<id>_depth.png`) is made from these primitives, so walls, floor and large furniture must stay where they are. Detail, texture, dirt and light are free.
- Doors are painted closed; the door transition shows them opening.
- Glass props (see-through) need the glass layer in the PSD (D-042).
