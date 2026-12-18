# Medbay (`lz_medbay`)

Act I, The Lazaret. Draft room (D-290): primitives only, ready for its backdrops.

**In play:** Healing and the first code puzzle: the drug cabinet (0417) holds a fuse.

## The room

The Lazaret's medical bay: three hospital beds with torn privacy curtains on ceiling rails, a nurse's station, a glass-fronted drug cabinet with a keypad on the far wall, IV stands, scattered dressings and dark stains. Cold white light from one working ceiling panel, the rest flickers.

Size: 7 m wide (x) by 6 m deep (z), walls 3.0 m high. North is the far wall (z = -3.0), south the near wall (z = +3.0).

Doors:
- to **B4 east corridor**: the door to the corridor

Not part of the backdrop (3D models drawn live over it, listed in ToDo): enemies, pickups, and meshes (none).

## Camera a

From (3.2, 2.75, -2.65) looking at (-2.45, 0.7, 0.72), field of view 60 degrees vertical, 1920x1080.

The whole medbay from the door's corner: three beds with torn curtains, the nurse's station on the right, the glass drug cabinet glowing faintly on the far right wall, the cork board on the left wall.

In view, nearest first:
- a torn privacy curtain on a ceiling rail (centre, 2.3 m)
- a hospital bed with stained sheets (centre, 3.9 m)
- the nurse's station counter with a dead monitor (left, 4.0 m)
- a torn privacy curtain on a ceiling rail (centre, 4.1 m)
- a hospital bed with stained sheets (centre, 5.7 m)
- a torn privacy curtain on a ceiling rail (right, 5.9 m)
- the door to the corridor (centre, 7.2 m)
- a cork board with rota sheets and a handwritten note (centre, 7.7 m)

## Paint notes

- Keep the greybox framing: the depth map (`cam_<id>_depth.png`) is made from these primitives, so walls, floor and large furniture must stay where they are. Detail, texture, dirt and light are free.
- Doors are painted closed; the door transition shows them opening.
- Glass props (see-through) need the glass layer in the PSD (D-042).
