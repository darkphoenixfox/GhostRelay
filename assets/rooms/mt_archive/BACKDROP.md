# Records archive (`mt_archive`)

Act III, The Mast. Draft room (D-290): primitives only, ready for its backdrops.

**In play:** The story beat: Noor's file. The door log gives the floor manager's staff number for the desk keypad.

## The room

A records archive: rows of tall rolling steel shelves of grey file boxes, a reading desk with a green-shaded lamp, an access terminal by the door. Dust, toppled boxes, papers across the floor. One working lamp and the terminal's glow; the shelves fall into darkness.

Size: 6 m wide (x) by 8 m deep (z), walls 3.0 m high. North is the far wall (z = -4.0), south the near wall (z = +4.0).

Doors:
- to **Elevator hall**: the door to the elevator hall

Not part of the backdrop (3D models drawn live over it, listed in ToDo): enemies, pickups, and meshes (cardboard_box, stool).

## Camera a

From (-2.7, 2.75, 0.0) looking at (-0.501, 0.6, -2.072), field of view 60 degrees vertical, 1920x1080.

From high on the west wall, halfway along, looking north-east: the three tall rolling shelves of file boxes close in front, fading into darkness toward the north wall.

In view, nearest first:
- a tall rolling steel shelf of grey file boxes (centre, 2.4 m)
- a tall rolling steel shelf of grey file boxes (centre, 3.4 m)
- a tall rolling steel shelf of grey file boxes (right, 4.4 m)

## Camera b

From (2.7, 2.75, 3.7) looking at (0.408, 0.6, 1.731), field of view 60 degrees vertical, 1920x1080.

From high in the south-east corner over the door, looking north-west: the door just below on the left, the reading desk with the open file under its green lamp, the three tall shelves receding into darkness on the right.

In view, nearest first:
- the archive's access terminal beside the door, its screen showing the door log (left, 1.5 m)
- the door to the elevator hall (left, 2.5 m)
- toppled file boxes, papers across the floor (centre, 3.0 m)
- a tall rolling steel shelf of grey file boxes (right, 4.3 m)
- an open personnel file on the desk, half its lines blacked out (left, 4.5 m)
- a reading desk with a green-shaded lamp and an open file (left, 4.7 m)
- a tall rolling steel shelf of grey file boxes (right, 5.4 m)
- a tall rolling steel shelf of grey file boxes (centre, 6.4 m)

## Paint notes

- Keep the greybox framing: the depth map (`cam_<id>_depth.png`) is made from these primitives, so walls, floor and large furniture must stay where they are. Detail, texture, dirt and light are free.
- Doors are painted closed; the door transition shows them opening.
- Glass props (see-through) need the glass layer in the PSD (D-042).
