# Medbay (`lz_medbay`)

Act I, The Lazaret. Draft room (D-290): primitives only, ready for its backdrops.

**In play:** Healing and the first code puzzle: the drug cabinet (0417) holds a fuse.

## The room

The Lazaret's medical bay: three hospital beds with torn privacy curtains on ceiling rails, a nurse's station, a glass-fronted drug cabinet with a keypad on the far wall, IV stands, scattered dressings and dark stains. Cold white light from one working ceiling panel, the rest flickers.

Size: 7.0 m wide (x) by 7.0 m deep (z), walls 3.0 m high. North is the far wall (z = -3.5), south the near wall (z = +3.5).

Doors:
- to **B4 east corridor**: a door

Not part of the backdrop (3D models drawn live over it, listed in ToDo): enemies, pickups, and meshes (iv_stand, med_cart, stool).

## Camera a

From (-3.2, 2.75, 0.0) looking at (-1.147, 0.6, -2.217), field of view 60 degrees vertical, 1920x1080.

From high over the middle of the west wall, looking north-east: the west bed and its torn curtain, the middle bed, the cork board on the west wall, the door to the corridor on the left.

In view, nearest first:
- a torn privacy curtain on a ceiling rail (left, 2.3 m)
- a hospital bed with stained sheets (centre, 3.1 m)
- a torn privacy curtain on a ceiling rail (centre, 3.5 m)
- a hospital bed with stained sheets (centre, 4.4 m)
- a torn privacy curtain on a ceiling rail (right, 4.7 m)
- a glass-fronted drug cabinet with a keypad lock, shelves of vials inside (right, 4.7 m)
- a hospital bed with stained sheets (right, 5.6 m)

## Camera b

From (3.2, 2.75, 3.2) looking at (1.135, 0.6, 0.994), field of view 60 degrees vertical, 1920x1080.

From high in the south-east corner, looking north-west: the nurse's station in the foreground, the east bed, the glass drug cabinet on the east wall glowing faintly.

In view, nearest first:
- the nurse's station counter with a dead monitor (centre, 2.7 m)
- a glass-fronted drug cabinet with a keypad lock, shelves of vials inside (right, 3.1 m)
- a torn privacy curtain on a ceiling rail (right, 4.8 m)
- a hospital bed with stained sheets (right, 5.0 m)
- a cork board with rota sheets and a handwritten note (left, 5.4 m)
- a torn privacy curtain on a ceiling rail (centre, 6.1 m)
- a hospital bed with stained sheets (centre, 6.3 m)
- a door (left, 6.6 m)
- a torn privacy curtain on a ceiling rail (centre, 7.3 m)
- a hospital bed with stained sheets (centre, 7.5 m)

## Paint notes

- Keep the greybox framing: the depth map (`cam_<id>_depth.png`) is made from these primitives, so walls, floor and large furniture must stay where they are. Detail, texture, dirt and light are free.
- Doors are painted closed; the door transition shows them opening.
- Glass props (see-through) need the glass layer in the PSD (D-042).
