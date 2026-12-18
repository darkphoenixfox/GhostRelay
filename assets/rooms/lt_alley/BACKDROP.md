# Neon alley (`lt_alley`)

Act II, Lowtide. Draft room (D-290): primitives only, ready for its backdrops.

**In play:** The way up from the market to the rooftops. Once the billboards are on, a Hollow comes looking.

## The room

Late 22nd century Lowtide, a drowned cyberpunk city in endless rain: towers choked in black cable, neon signs in a dozen scripts bleeding into puddles, rust, wet concrete and plastic sheeting. Outdoors: a narrow alley between two towers, open to the rain above. Fire escapes zigzag up the east wall, vertical neon signs hang off both walls, black cable droops overhead in loops, a laundry vent breathes steam, a dumpster overflows. Wet asphalt mirrors the pink and cyan signs.

Size: 4 m wide (x) by 14 m deep (z), walls 6.0 m high. North is the far wall (z = -7.0), south the near wall (z = +7.0).

Doors:
- to **Night market**: the alley's mouth to the market
- to **Rooftops**: the fire escape's ladder up to the rooftops

Not part of the backdrop (3D models drawn live over it, listed in ToDo): enemies, pickups, and meshes (cardboard_box, traffic_cone, trash_can).

## Camera a

From (-1.7, 5.75, -2.333) looking at (0.77, 0.6, -5.797), field of view 60 degrees vertical, 1920x1080.

The north stretch from high on the west side, looking north-east: the fire escape on the east wall (right), the crates, the ladder up to the rooftops at the end of the alley.

In view, nearest first:
- the fire escape zigzagging up the east wall toward the rooftops (right, 3.9 m)
- crates under a tarp (centre, 5.3 m)
- the fire escape's ladder up to the rooftops (centre, 6.6 m)

## Camera b

From (1.7, 5.75, 2.333) looking at (-0.77, 0.6, -1.131), field of view 60 degrees vertical, 1920x1080.

The middle from high on the east side, looking north-west: the pink signs on the west wall (left), the dumpster, the fire escape on the right, the steaming laundry vent, the crates and the ladder far off.

In view, nearest first:
- vertical neon signs down the west wall (left, 3.4 m)
- a dumpster overflowing with sodden bags (left, 4.7 m)
- the fire escape zigzagging up the east wall toward the rooftops (right, 5.0 m)
- a laundry vent breathing steam into the alley (centre, 7.1 m)
- crates under a tarp (centre, 8.8 m)
- the fire escape's ladder up to the rooftops (right, 9.0 m)

## Camera c

From (-1.7, 5.75, 6.7) looking at (0.895, 0.6, 3.329), field of view 60 degrees vertical, 1920x1080.

From the south end high on the west side, looking north-east: the cyan sign on the right, the pink signs on the left, the dumpster, the vent's steam, the fire escape climbing the east wall.

In view, nearest first:
- a vertical cyan sign on the east wall (right, 4.1 m)
- the alley's mouth to the market (right, 4.1 m)
- vertical neon signs down the west wall (left, 4.1 m)
- a dumpster overflowing with sodden bags (left, 5.9 m)
- a laundry vent breathing steam into the alley (left, 7.8 m)
- crates under a tarp (left, 9.8 m)
- the fire escape's ladder up to the rooftops (left, 11.1 m)

## Camera fight

From (0.0, 5.85, 6.8) looking at (0.0, 0.6, 1.482), field of view 72 degrees vertical, 1920x1080. A fight camera: used while fighting in its zone (the room's middle), so it shows the whole floor from high up.

High over the middle of the south wall, wide (fov 72), looking down across the whole room for fights: the whole alley ahead: signs, dumpster, steam, the fire escape and the ladder at the far end.

In view, nearest first:
- a vertical cyan sign on the east wall (right, 3.1 m)
- vertical neon signs down the west wall (left, 5.4 m)
- a dumpster overflowing with sodden bags (centre, 6.4 m)
- the fire escape zigzagging up the east wall toward the rooftops (centre, 9.1 m)
- a laundry vent breathing steam into the alley (centre, 9.3 m)
- crates under a tarp (centre, 11.8 m)
- the fire escape's ladder up to the rooftops (centre, 13.1 m)

## Paint notes

- Keep the greybox framing: the depth map (`cam_<id>_depth.png`) is made from these primitives, so walls, floor and large furniture must stay where they are. Detail, texture, dirt and light are free.
- Doors are painted closed; the door transition shows them opening.
- Glass props (see-through) need the glass layer in the PSD (D-042).
