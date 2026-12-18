# Pharmacy store (`lz_pharmacy`)

Act I, The Lazaret. Draft room (D-290): primitives only, ready for its backdrops.

**In play:** Locked from the corridor, bolted on this side; reached first by the hatch down from maintenance on B3 (a shortcut).

## The room

A pharmacy store room: floor-to-ceiling steel shelving of boxed medicine, a dispensing hatch, a ladder up to a ceiling hatch.

Size: 7.23 m wide (x) by 7.8 m deep (z), walls 3.0 m high. North is the far wall (z = -3.9), south the near wall (z = +3.9).

Doors:
- to **B4 north corridor**: a door (starts locked)
- to **Maintenance passage**: a ceiling hatch at the top of a ladder, up to B3

Not part of the backdrop (3D models drawn live over it, listed in ToDo): enemies, pickups, and meshes (none).

## Camera a

From (-3.315, 2.75, 0.0) looking at (-1.275, 0.6, -2.229), field of view 60 degrees vertical, 1920x1080.

In view, nearest first:
- a steel ladder up to the ceiling hatch (left, 3.2 m)
- steel shelving of boxed medicine, half of it ransacked (right, 3.5 m)
- a ceiling hatch at the top of a ladder, up to B3 (left, 3.7 m)
- a door (centre, 5.1 m)

## Camera b

From (-3.315, 2.75, 0.3) looking at (-1.266, 0.6, 2.52), field of view 60 degrees vertical, 1920x1080.

In view, nearest first:
- steel shelving of boxed medicine, half of it ransacked (left, 4.3 m)

## Paint notes

- Keep the greybox framing: the depth map (`cam_<id>_depth.png`) is made from these primitives, so walls, floor and large furniture must stay where they are. Detail, texture, dirt and light are free.
- Doors are painted closed; the door transition shows them opening.
- Glass props (see-through) need the glass layer in the PSD (D-042).
