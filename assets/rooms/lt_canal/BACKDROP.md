# Canal (`lt_canal`)

Act II, Lowtide. Draft room (D-290): primitives only, ready for its backdrops.

**In play:** The low route: a towpath beside the flooded canal. The culvert to the old town is under water until the sluice is opened (backdrop 'drained'). Sweepers come down into the mud once it drains.

## The room

Late 22nd century Lowtide, a drowned cyberpunk city in endless rain: towers choked in black cable, neon signs in a dozen scripts bleeding into puddles, rust, wet concrete and plastic sheeting. Outdoors: a canal between towers, its stone walls slick and green. A towpath with a railing along the north side, the canal brimming with black water, moored sampans with cracked neon signs, a cart half under water, a culvert arch in the west wall. Neon from the towers smears across the water in the rain. Variant 'drained': the water gone, mud, wrecks and the culvert mouth exposed.

Size: 14 m wide (x) by 8 m deep (z), walls 6.0 m high. North is the far wall (z = -4.0), south the near wall (z = +4.0).

Doors:
- to **Night market**: the iron gate to the market
- to **Sluice house**: the sluice house's iron door
- to **St Ysolde's**: the culvert arch under the old town, flooded to its keystone (open and dripping when drained) (starts locked)

Not part of the backdrop (3D models drawn live over it, listed in ToDo): enemies, pickups, and meshes (barrel, bucket, crate).

## Camera a

From (-6.7, 5.75, 3.7) looking at (-3.692, 0.6, 0.692), field of view 60 degrees vertical, 1920x1080.

From high in the south-west corner, looking north-east: the half-sunk cart near on the right, the stone steps down from the towpath, the black canal with the moored sampan, the bollard and the railing along the towpath, the sluice house door and the market gate far right. Variant 'drained': mud instead of water, the cart and sampan stranded.

In view, nearest first:
- the far canal wall, green and slick, with towers choked in black cable rising above it, neon bleeding into the rain (right, 5.0 m)
- the culvert arch under the old town, flooded to its keystone (open and dripping when drained) (left, 5.1 m)
- a market cart on its side, half under the water (variant 'drained': high and dry) (right, 6.5 m)
- stone steps down from the towpath into the canal, under the water until it drains (left, 6.9 m)
- the sluice house's iron door (left, 8.5 m)
- the canal: black water to the brim, neon smeared across it by the rain (variant 'drained': mud, rubbish and wrecks) (right, 8.5 m)
- a moored sampan with a cracked neon sign (variant 'drained': lying in the mud) (right, 8.8 m)
- an iron mooring bollard on the towpath (centre, 9.8 m)
- the towpath railing along the canal's edge (centre, 10.0 m)
- the iron gate to the market (right, 11.4 m)

## Camera b

From (2.033, 5.75, 3.7) looking at (2.033, 0.6, -0.554), field of view 60 degrees vertical, 1920x1080.

From high over the middle of the south wall, looking north: the cart on the left, the canal, the towpath railing, the drowned culvert arch far left in the west wall, the sluice house door on the right, the steps. Variant 'drained': the culvert exposed and dripping, the canal bed walkable.

In view, nearest first:
- a market cart on its side, half under the water (variant 'drained': high and dry) (left, 4.7 m)
- a moored sampan with a cracked neon sign (variant 'drained': lying in the mud) (centre, 5.2 m)
- the iron gate to the market (right, 5.9 m)
- the canal: black water to the brim, neon smeared across it by the rain (variant 'drained': mud, rubbish and wrecks) (left, 6.0 m)
- the towpath railing along the canal's edge (centre, 7.4 m)
- stone steps down from the towpath into the canal, under the water until it drains (left, 7.4 m)
- an iron mooring bollard on the towpath (centre, 7.8 m)
- the sluice house's iron door (left, 8.5 m)

## Camera c

From (6.7, 5.75, 3.7) looking at (3.692, 0.6, 0.692), field of view 60 degrees vertical, 1920x1080.

From high in the south-east corner, looking north-west: the sampan near on the left, the market gate on the right (east wall), the cart, the railing, the sluice house door ahead, the steps far left. Variant 'drained' as camera a.

In view, nearest first:
- the far canal wall, green and slick, with towers choked in black cable rising above it, neon bleeding into the rain (left, 5.0 m)
- the iron gate to the market (right, 5.1 m)
- a moored sampan with a cracked neon sign (variant 'drained': lying in the mud) (centre, 7.0 m)
- the canal: black water to the brim, neon smeared across it by the rain (variant 'drained': mud, rubbish and wrecks) (left, 8.5 m)
- a market cart on its side, half under the water (variant 'drained': high and dry) (left, 8.7 m)
- the towpath railing along the canal's edge (centre, 8.8 m)
- an iron mooring bollard on the towpath (centre, 9.8 m)
- the culvert arch under the old town, flooded to its keystone (open and dripping when drained) (left, 11.4 m)
- the sluice house's iron door (centre, 11.6 m)
- stone steps down from the towpath into the canal, under the water until it drains (left, 12.1 m)

## Paint notes

- Keep the greybox framing: the depth map (`cam_<id>_depth.png`) is made from these primitives, so walls, floor and large furniture must stay where they are. Detail, texture, dirt and light are free.
- Doors are painted closed; the door transition shows them opening.
- Glass props (see-through) need the glass layer in the PSD (D-042).
