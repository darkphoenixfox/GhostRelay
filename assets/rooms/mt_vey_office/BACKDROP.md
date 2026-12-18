# Vey's office (`mt_vey_office`)

Act III, The Mast. Draft room (D-290): primitives only, ready for its backdrops.

**In play:** The safe (6271) holds Vey's badge. Vey's journal says the code is the years their daughter had.

## The room

Halden Vey's office: a wide desk of pale wood and steel, a window wall on the north side with glass doors out to the roof garden and the storm beyond, shelves of real paper books, a painting of a child on the west wall that hides a wall safe. Clean and kept, as if Greywire was told not to come in: only a few strands at the door. Warm lamp light, lightning through the glass.

Size: 9 m wide (x) by 7 m deep (z), walls 4.0 m high. North is the far wall (z = -3.5), south the near wall (z = +3.5).

Doors:
- to **Choir antechamber**: the door to the antechamber
- to **Roof garden**: glass doors out to the roof garden, rain streaming down them

Not part of the backdrop (3D models drawn live over it, listed in ToDo): enemies, pickups, and meshes (trash_can).

## Camera a

From (-4.2, 3.75, 3.2) looking at (-1.876, 0.6, 0.876), field of view 60 degrees vertical, 1920x1080.

From high in the south-west corner, looking north-east: the painting over the safe on the west wall just below (left), the wide desk with the journal and photo and its chair, the window wall with the glass doors to the roof garden and the storm, the door to the antechamber on the east wall (right).

In view, nearest first:
- a painting of a child among lavender, the wall safe behind it (left, 2.7 m)
- shelves of real paper books (right, 4.6 m)
- Vey's leather journal (centre, 6.2 m)
- a wide desk of pale wood and steel, a journal and a framed photo on it (centre, 6.8 m)
- the window wall, the roof garden and the storm beyond (centre, 6.8 m)
- a framed photo of a girl in a garden (centre, 6.9 m)
- a high-backed chair (centre, 7.1 m)
- glass doors out to the roof garden, rain streaming down them (centre, 7.4 m)
- a few strands of cable creeping in at the door (right, 7.5 m)
- the door to the antechamber (right, 7.9 m)

## Camera b

From (4.2, 3.75, 3.2) looking at (1.876, 0.6, 0.876), field of view 60 degrees vertical, 1920x1080.

From high in the south-east corner, looking north-west: the door to the antechamber just below on the right, the desk with the photo and journal and its chair, the window wall and the glass doors to the roof garden ahead, the painting on the west wall (left).

In view, nearest first:
- shelves of real paper books (left, 3.1 m)
- a few strands of cable creeping in at the door (right, 3.1 m)
- the door to the antechamber (right, 3.3 m)
- a framed photo of a girl in a garden (centre, 5.6 m)
- Vey's leather journal (centre, 6.2 m)
- a wide desk of pale wood and steel, a journal and a framed photo on it (centre, 6.3 m)
- a high-backed chair (centre, 6.6 m)
- the window wall, the roof garden and the storm beyond (centre, 6.8 m)
- a painting of a child among lavender, the wall safe behind it (left, 7.3 m)
- glass doors out to the roof garden, rain streaming down them (centre, 7.4 m)

## Paint notes

- Keep the greybox framing: the depth map (`cam_<id>_depth.png`) is made from these primitives, so walls, floor and large furniture must stay where they are. Detail, texture, dirt and light are free.
- Doors are painted closed; the door transition shows them opening.
- Glass props (see-through) need the glass layer in the PSD (D-042).
