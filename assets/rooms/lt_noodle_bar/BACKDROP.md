# Noodle bar (`lt_noodle_bar`)

Act II, Lowtide. Draft room (D-290): primitives only, ready for its backdrops.

**In play:** A relay node (save) off the market. Its Grey cook is still at the stove.

## The room

Late 22nd century Lowtide, a drowned cyberpunk city in endless rain: towers choked in black cable, neon signs in a dozen scripts bleeding into puddles, rust, wet concrete and plastic sheeting. A tiny noodle bar: a wooden counter with stools, steaming stock pots on a burner behind it, red vinyl booths, paper lanterns, menus in neon on the walls, rain on the window. The relay node stands in a shrine of cables, offerings and paper charms on the west wall, glowing cyan. Warm, close, the safest room in Lowtide.

Size: 7 m wide (x) by 6 m deep (z), walls 3.0 m high. North is the far wall (z = -3.0), south the near wall (z = +3.0).

Doors:
- to **Night market**: the sliding door to the market

Not part of the backdrop (3D models drawn live over it, listed in ToDo): enemies, pickups, and meshes (plastic_chair, relay_node, stool).

## Camera a

From (-3.2, 2.75, 2.7) looking at (-1.063, 0.6, 0.563), field of view 60 degrees vertical, 1920x1080.

From high in the south-west corner, looking north-east: the relay node glowing in its cable shrine near on the left (west wall), paper lanterns, the counter with its steaming pots and neon menus ahead, the Orison flyer on the east wall (right).

In view, nearest first:
- a shrine of cables, paper charms and offerings on the west wall around the relay node, glowing cyan (left, 2.3 m)
- the sliding door to the market (right, 2.7 m)
- big stock pots on a burner behind the counter, one still steaming (left, 5.0 m)
- the noodle counter with chopsticks, bowls and a rain of condensation (centre, 5.5 m)
- neon menu boards over the stove (centre, 5.8 m)
- an Orison flyer pasted to the east wall (right, 5.8 m)

## Camera b

From (3.2, 2.75, 2.7) looking at (1.063, 0.6, 0.563), field of view 60 degrees vertical, 1920x1080.

From high in the south-east corner, looking north-west: the Orison flyer near on the right, the counter, the steaming pots and neon menus, the relay node's cyan shrine far left on the west wall.

In view, nearest first:
- an Orison flyer pasted to the east wall (right, 1.8 m)
- the sliding door to the market (left, 2.7 m)
- a red vinyl booth, its table sticky with old broth (left, 4.7 m)
- neon menu boards over the stove (right, 5.2 m)
- the noodle counter with chopsticks, bowls and a rain of condensation (centre, 6.1 m)
- a shrine of cables, paper charms and offerings on the west wall around the relay node, glowing cyan (left, 6.1 m)
- big stock pots on a burner behind the counter, one still steaming (centre, 6.7 m)

## Paint notes

- Keep the greybox framing: the depth map (`cam_<id>_depth.png`) is made from these primitives, so walls, floor and large furniture must stay where they are. Detail, texture, dirt and light are free.
- Doors are painted closed; the door transition shows them opening.
- Glass props (see-through) need the glass layer in the PSD (D-042).
