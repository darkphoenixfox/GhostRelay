# Defector's flat (`lt_apartments`)

Act II, Lowtide. Draft room (D-290): primitives only, ready for its backdrops.

**In play:** Story beat: the defector's log says what the training terminal really did.

## The room

Late 22nd century Lowtide, a drowned cyberpunk city in endless rain: towers choked in black cable, neon signs in a dozen scripts bleeding into puddles, rust, wet concrete and plastic sheeting. A small flat in a tower over the post: a bed, a kitchenette, a desk with a terminal still on, a wall of printouts and photos about the Lazaret and the Mast, furniture dragged to barricade the door, a rain-streaked window with the Mast's light far off. The defector is dead in the desk chair. A desk lamp and the window's neon.

Size: 8 m wide (x) by 10 m deep (z), walls 3.0 m high. North is the far wall (z = -5.0), south the near wall (z = +5.0).

Doors:
- to **Orison post**: the flat's door, its barricade dragged aside

Not part of the backdrop (3D models drawn live over it, listed in ToDo): enemies, pickups, and meshes (cardboard_box, plastic_chair, trash_can).

## Camera a

From (-3.7, 2.75, 0.0) looking at (-1.683, 0.6, -2.25), field of view 60 degrees vertical, 1920x1080.

From high over the middle of the west wall, looking north-east: the unmade bed close on the left, the rain-streaked window with the Mast's light, the kitchenette ahead on the east wall.

In view, nearest first:
- an unmade bed (left, 4.0 m)
- a rain-streaked window over Lowtide, the Mast's light far off (centre, 5.6 m)
- a kitchenette: a hotplate, ration tins, a water filter (right, 6.5 m)

## Camera b

From (3.7, 2.75, 4.7) looking at (1.678, 0.6, 2.455), field of view 60 degrees vertical, 1920x1080.

From high in the south-east corner, looking north-west: the door and the dragged-aside wardrobe close on the left, the desk with its glowing terminal and the dead defector, the window on the right, the bed far off.

In view, nearest first:
- a wall of printouts and photos: the Lazaret, the Mast, Halden Vey's face circled in red (right, 1.9 m)
- the flat's door, its barricade dragged aside (right, 3.7 m)
- a wardrobe dragged aside from the door (left, 4.4 m)
- a kitchenette: a hotplate, ration tins, a water filter (right, 5.4 m)
- the defector, dead in the desk chair, an Orison uniform jacket over its back (centre, 7.0 m)
- the terminal's screen, glowing (left, 7.1 m)
- a desk with a terminal still logged in (left, 7.5 m)
- a rain-streaked window over Lowtide, the Mast's light far off (right, 8.5 m)
- an unmade bed (centre, 9.9 m)

## Camera fight

From (0.0, 2.85, 4.8) looking at (0.0, 0.6, 0.998), field of view 72 degrees vertical, 1920x1080. A fight camera: used while fighting in its zone (the room's middle), so it shows the whole floor from high up.

A fight camera, wide. From high over the middle of the south wall, looking north: the desk, the terminal and the defector on the left, the kitchenette on the right, the bed and the window ahead.

In view, nearest first:
- the terminal's screen, glowing (left, 4.1 m)
- the defector, dead in the desk chair, an Orison uniform jacket over its back (left, 4.5 m)
- a desk with a terminal still logged in (left, 4.5 m)
- the flat's door, its barricade dragged aside (right, 5.0 m)
- a kitchenette: a hotplate, ration tins, a water filter (right, 7.1 m)
- an unmade bed (centre, 8.4 m)
- a rain-streaked window over Lowtide, the Mast's light far off (centre, 9.0 m)

## Paint notes

- Keep the greybox framing: the depth map (`cam_<id>_depth.png`) is made from these primitives, so walls, floor and large furniture must stay where they are. Detail, texture, dirt and light are free.
- Doors are painted closed; the door transition shows them opening.
- Glass props (see-through) need the glass layer in the PSD (D-042).
