# Rooftops (`lt_rooftops`)

Act II, Lowtide. Draft room (D-290): primitives only, ready for its backdrops.

**In play:** The billboard breakers: three levers, set as the market's broken sign shows (A up, B down, C up), send the power back to the depot shutter.

## The room

Late 22nd century Lowtide, a drowned cyberpunk city in endless rain: towers choked in black cable, neon signs in a dozen scripts bleeding into puddles, rust, wet concrete and plastic sheeting. Outdoors: a flat tower roof in the rain, high above Lowtide. Three huge billboard frames along the north edge, dark (variant 'lit': blazing with adverts), a weatherproof breaker housing, water tanks, air-conditioning units, an antenna mast strangled in black cable. Parapets for walls; beyond them more towers, cable bridges, and far off the Mast's light. Cold blue rain-light.

Size: 14 m wide (x) by 10 m deep (z), walls 5.0 m high. North is the far wall (z = -5.0), south the near wall (z = +5.0).

Doors:
- to **Neon alley**: the top of the fire escape, down to the alley

Not part of the backdrop (3D models drawn live over it, listed in ToDo): enemies, pickups, and meshes (bucket, crate, gas_canister, lever).

## Camera a

From (-6.7, 4.75, -4.2) looking at (-4.054, 0.6, -1.554), field of view 60 degrees vertical, 1920x1080.

From high in the north-west corner, looking south-east: the cable-strangled antenna mast near, the water tank, the air-conditioning unit on the right, the dark billboards along the north edge receding right, the breaker housing at their far end. Variant 'lit': the billboards blaze with adverts, coloured light over the wet roof, the middle one spitting sparks.

In view, nearest first:
- a huge billboard frame on struts along the north edge, dark (variant 'lit': a blazing advert) (left, 2.1 m)
- a huge billboard frame on struts along the north edge, dark (variant 'lit': a blazing advert) (left, 3.7 m)
- an antenna mast strangled in black cable (right, 5.6 m)
- a rusty rooftop water tank on legs (centre, 7.6 m)
- the top of the fire escape, down to the alley (centre, 10.2 m)
- an air-conditioning unit with a clipboard cable-tied to it (centre, 10.6 m)
- the south parapet, and beyond it the tower tops of Lowtide in the rain (centre, 10.7 m)

## Camera b

From (2.033, 4.75, -4.2) looking at (2.033, 0.6, -0.458), field of view 60 degrees vertical, 1920x1080.

From high over the middle of the north wall, looking south: the water tank on the left, the billboards along the north edge, the breaker housing on the right. Variant 'lit' as camera a.

In view, nearest first:
- a rusty rooftop water tank on legs (right, 6.5 m)
- an air-conditioning unit with a clipboard cable-tied to it (centre, 7.2 m)
- the top of the fire escape, down to the alley (centre, 8.8 m)
- the south parapet, and beyond it the tower tops of Lowtide in the rain (centre, 9.3 m)

## Camera c

From (6.7, 4.75, -4.7) looking at (4.054, 0.6, -2.054), field of view 60 degrees vertical, 1920x1080.

From high in the north-east corner, looking south-west: the air-conditioning unit near on the left, the breaker housing ahead under the third billboard, the billboards and the water tank receding left. Variant 'lit' as camera a.

In view, nearest first:
- a weatherproof breaker housing with three lever slots marked A, B and C (right, 3.4 m)
- a huge billboard frame on struts along the north edge, dark (variant 'lit': a blazing advert) (right, 3.7 m)
- a huge billboard frame on struts along the north edge, dark (variant 'lit': a blazing advert) (right, 5.4 m)
- an air-conditioning unit with a clipboard cable-tied to it (centre, 8.0 m)
- a rusty rooftop water tank on legs (centre, 9.7 m)
- the top of the fire escape, down to the alley (centre, 10.5 m)
- the south parapet, and beyond it the tower tops of Lowtide in the rain (centre, 10.9 m)

## Camera fight

From (0.0, 4.85, 4.8) looking at (0.0, 0.6, 0.123), field of view 72 degrees vertical, 1920x1080. A fight camera: used while fighting in its zone (the room's middle), so it shows the whole floor from high up.

A fight camera, wide. From high over the middle of the south wall, looking north: the tank and the air-conditioning unit, the three billboards and the breaker housing along the north edge. Variant 'lit' as camera a.

In view, nearest first:
- a rusty rooftop water tank on legs (left, 4.9 m)
- an air-conditioning unit with a clipboard cable-tied to it (right, 4.9 m)
- a huge billboard frame on struts along the north edge, dark (variant 'lit': a blazing advert) (centre, 8.5 m)
- a huge billboard frame on struts along the north edge, dark (variant 'lit': a blazing advert) (centre, 8.5 m)
- a huge billboard frame on struts along the north edge, dark (variant 'lit': a blazing advert) (left, 8.5 m)
- a weatherproof breaker housing with three lever slots marked A, B and C (right, 9.6 m)

## Paint notes

- Keep the greybox framing: the depth map (`cam_<id>_depth.png`) is made from these primitives, so walls, floor and large furniture must stay where they are. Detail, texture, dirt and light are free.
- Doors are painted closed; the door transition shows them opening.
- Glass props (see-through) need the glass layer in the PSD (D-042).
