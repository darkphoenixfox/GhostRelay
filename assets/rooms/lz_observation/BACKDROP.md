# Observation room (`lz_observation`)

Act I, The Lazaret. Draft room (D-290): primitives only, ready for its backdrops.

**In play:** The lever settings, and the first look at the tank hall below through the glass.

## The room

A narrow observation room: a long sloped window filling the north wall, looking down into the tank hall (rows of tall glass vats lit sickly green); a control desk under the window with a coolant diagram pinned up, two office chairs. Dark room, lit by the green glow through the glass.

Size: 6 m wide (x) by 4 m deep (z), walls 3.0 m high. North is the far wall (z = -2.0), south the near wall (z = +2.0).

Doors:
- to **B3 research lab**: the door to the lab

Not part of the backdrop (3D models drawn live over it, listed in ToDo): enemies, pickups, and meshes (none).

## Camera a

From (2.7, 2.75, -1.65) looking at (-2.1, 0.7, 0.48), field of view 60 degrees vertical, 1920x1080.

From the door looking north: the long sloped window filling the wall with the tank hall's green-lit vats far below, the control desk with the diagram and a glowing pad, two office chairs.

In view, nearest first:
- the long sloped observation window; beyond it, far below, the tank hall's green-lit vats (right, 2.6 m)
- a control desk under the window (centre, 3.2 m)
- a coolant diagram on the desk (right, 4.2 m)
- the door to the lab (left, 4.3 m)

## Paint notes

- Keep the greybox framing: the depth map (`cam_<id>_depth.png`) is made from these primitives, so walls, floor and large furniture must stay where they are. Detail, texture, dirt and light are free.
- Doors are painted closed; the door transition shows them opening.
- Glass props (see-through) need the glass layer in the PSD (D-042).
