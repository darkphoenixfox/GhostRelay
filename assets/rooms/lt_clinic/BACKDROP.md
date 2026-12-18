# Back-street clinic (`lt_clinic`)

Act II, Lowtide. Draft room (D-290): primitives only, ready for its backdrops.

**In play:** Healing, and the first look at what the Pickers want: you, whole. A Picker doctor and an assistant.

## The room

Late 22nd century Lowtide, a drowned cyberpunk city in endless rain: towers choked in black cable, neon signs in a dozen scripts bleeding into puddles, rust, wet concrete and plastic sheeting. A Picker chop clinic behind a market stall: a dentist's chair turned surgical table under a harsh lamp, a tray of saws, organ coolers with handwritten tags, a price board for body parts, a plastic curtain on a rail, shelves of stolen medicine. Sterile white light in a filthy room.

Size: 6 m wide (x) by 7 m deep (z), walls 3.0 m high. North is the far wall (z = -3.5), south the near wall (z = +3.5).

Doors:
- to **Night market**: the flap back to the market

Not part of the backdrop (3D models drawn live over it, listed in ToDo): enemies, pickups, and meshes (bucket, iv_stand, med_cart).

## Camera a

From (-2.7, 2.75, 0.0) looking at (-0.647, 0.6, -2.217), field of view 60 degrees vertical, 1920x1080.

From high over the middle of the west wall, looking north-east: the surgical lamp and chair close on the right, the medicine shelves, the organ coolers in the far corner, the flap to the market on the north wall (left).

In view, nearest first:
- a price board for body parts: eyes, kidneys, clean skin by the square inch, a work order pinned to it (left, 1.1 m)
- a dentist's chair turned surgical table, with straps and a tray of saws (right, 2.8 m)
- the flap back to the market (centre, 5.1 m)
- organ coolers with handwritten Picker tags (centre, 5.7 m)

## Camera b

From (2.2, 2.75, 3.2) looking at (0.135, 0.6, 0.994), field of view 60 degrees vertical, 1920x1080.

From high in the south-east corner, looking north-west: the lamp and the surgical chair, the plastic curtain, the price board with the work order on the far west wall, the flap to the market far right.

In view, nearest first:
- steel shelves of stolen medicine (right, 1.8 m)
- a harsh surgical lamp over the chair (centre, 2.7 m)
- a plastic curtain on a rail, smeared (left, 3.6 m)
- a dentist's chair turned surgical table, with straps and a tray of saws (centre, 3.9 m)
- organ coolers with handwritten Picker tags (right, 4.8 m)
- the flap back to the market (right, 5.6 m)
- a price board for body parts: eyes, kidneys, clean skin by the square inch, a work order pinned to it (centre, 6.0 m)

## Camera fight

From (1.5, 2.85, 3.3) looking at (0.681, 0.6, -0.413), field of view 72 degrees vertical, 1920x1080. A fight camera: used while fighting in its zone (the room's middle), so it shows the whole floor from high up.

A fight camera, wide. From high in the south-east corner, looking north: the curtain on the left, the chair under its lamp, the shelves on the right, the price board and the coolers beyond, the flap to the market ahead.

In view, nearest first:
- steel shelves of stolen medicine (right, 2.3 m)
- a plastic curtain on a rail, smeared (left, 2.6 m)
- a harsh surgical lamp over the chair (centre, 2.7 m)
- a dentist's chair turned surgical table, with straps and a tray of saws (centre, 3.7 m)
- a price board for body parts: eyes, kidneys, clean skin by the square inch, a work order pinned to it (left, 5.0 m)
- organ coolers with handwritten Picker tags (centre, 6.1 m)
- the flap back to the market (centre, 6.7 m)

## Paint notes

- Keep the greybox framing: the depth map (`cam_<id>_depth.png`) is made from these primitives, so walls, floor and large furniture must stay where they are. Detail, texture, dirt and light are free.
- Doors are painted closed; the door transition shows them opening.
- Glass props (see-through) need the glass layer in the PSD (D-042).
