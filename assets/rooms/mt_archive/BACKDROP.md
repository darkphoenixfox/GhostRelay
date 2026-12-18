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

From (-2.3, 2.75, 3.7) looking at (-2.3, 0.6, 0.678), field of view 60 degrees vertical, 1920x1080.

From high in the south-west corner, looking north: the reading desk with the open file under its green lamp just below on the right, then the aisle between the west wall and the first tall rolling shelf of grey file boxes, narrowing into darkness at the north wall.

In view, nearest first:
- an open personnel file on the desk, half its lines blacked out (centre, 2.2 m)
- a reading desk with a green-shaded lamp and an open file (centre, 2.6 m)
- a tall rolling steel shelf of grey file boxes (centre, 5.2 m)
- a tall rolling steel shelf of grey file boxes (right, 5.2 m)

## Camera b

From (0.0, 2.75, 3.7) looking at (0.0, 0.6, 0.678), field of view 60 degrees vertical, 1920x1080.

From high over the middle of the south wall, looking north: the toppled file boxes and spilled papers below, then the aisle between the two tall shelves of file boxes, a long dark slot to the north wall.

In view, nearest first:
- an open personnel file on the desk, half its lines blacked out (left, 2.2 m)
- a reading desk with a green-shaded lamp and an open file (left, 2.6 m)
- toppled file boxes, papers across the floor (right, 2.8 m)
- a tall rolling steel shelf of grey file boxes (centre, 5.2 m)
- a tall rolling steel shelf of grey file boxes (centre, 5.2 m)

## Camera c

From (2.3, 2.75, 3.7) looking at (2.3, 0.6, 0.678), field of view 60 degrees vertical, 1920x1080.

From high in the south-east corner, looking north: the access terminal beside the door just below on the left, the toppled boxes, then the aisle between the second shelf and the east wall, fading into darkness.

In view, nearest first:
- toppled file boxes, papers across the floor (centre, 2.8 m)
- a tall rolling steel shelf of grey file boxes (centre, 5.2 m)
- a tall rolling steel shelf of grey file boxes (left, 5.2 m)

## Paint notes

- Keep the greybox framing: the depth map (`cam_<id>_depth.png`) is made from these primitives, so walls, floor and large furniture must stay where they are. Detail, texture, dirt and light are free.
- Doors are painted closed; the door transition shows them opening.
- Glass props (see-through) need the glass layer in the PSD (D-042).
