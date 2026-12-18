# Medbay (`lz_medbay`)

Act I, The Lazaret. Draft room (D-290): primitives only, ready for its backdrops.

**In play:** Healing and the first code puzzle: the drug cabinet (0417) holds a fuse.

## The room

The Lazaret's medical bay: three hospital beds with torn privacy curtains on ceiling rails, a nurse's station, a glass-fronted drug cabinet with a keypad on the far wall, IV stands, scattered dressings and dark stains. Cold white light from one working ceiling panel, the rest flickers.

Size: 7 m wide (x) by 6 m deep (z), walls 3.0 m high. North is the far wall (z = -3.0), south the near wall (z = +3.0).

Doors:
- to **B4 east corridor**: the door to the corridor

Not part of the backdrop (3D models drawn live over it, listed in ToDo): enemies, pickups, and meshes (iv_stand, med_cart, stool).

## Camera a

From (-3.2, 2.75, 2.7) looking at (-1.063, 0.6, 0.563), field of view 60 degrees vertical, 1920x1080.

From the south-west corner looking north-east: the west bed and its torn curtain, the middle bed, the cork board on the west wall, the door to the corridor on the left.

In view, nearest first:
- a cork board with rota sheets and a handwritten note (left, 1.4 m)
- the door to the corridor (left, 2.4 m)
- a torn privacy curtain on a ceiling rail (left, 3.6 m)
- a hospital bed with stained sheets (left, 4.5 m)
- the nurse's station counter with a dead monitor (right, 4.7 m)
- a torn privacy curtain on a ceiling rail (centre, 4.8 m)
- a hospital bed with stained sheets (centre, 5.7 m)
- a torn privacy curtain on a ceiling rail (centre, 6.1 m)
- a glass-fronted drug cabinet with a keypad lock, shelves of vials inside (right, 6.4 m)
- a hospital bed with stained sheets (centre, 7.0 m)

## Camera b

From (3.2, 2.75, 2.7) looking at (1.063, 0.6, 0.563), field of view 60 degrees vertical, 1920x1080.

From the south-east corner looking north-west: the nurse's station in the foreground, the east bed, the glass drug cabinet on the east wall glowing faintly.

In view, nearest first:
- the nurse's station counter with a dead monitor (centre, 2.6 m)
- a glass-fronted drug cabinet with a keypad lock, shelves of vials inside (right, 2.7 m)
- a torn privacy curtain on a ceiling rail (right, 4.3 m)
- a hospital bed with stained sheets (right, 4.5 m)
- a cork board with rota sheets and a handwritten note (left, 5.4 m)
- a torn privacy curtain on a ceiling rail (centre, 5.5 m)
- a hospital bed with stained sheets (centre, 5.7 m)
- the door to the corridor (left, 6.3 m)
- a torn privacy curtain on a ceiling rail (centre, 6.8 m)
- a hospital bed with stained sheets (centre, 7.0 m)

## Paint notes

- Keep the greybox framing: the depth map (`cam_<id>_depth.png`) is made from these primitives, so walls, floor and large furniture must stay where they are. Detail, texture, dirt and light are free.
- Doors are painted closed; the door transition shows them opening.
- Glass props (see-through) need the glass layer in the PSD (D-042).
