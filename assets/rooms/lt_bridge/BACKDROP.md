# The bridge (`lt_bridge`)

Act II, Lowtide. Draft room (D-290): primitives only, ready for its backdrops.

**In play:** The end of the act: the bridge to the Mast (Act III).

## The room

Late 22nd century Lowtide, a drowned cyberpunk city in endless rain: towers choked in black cable, neon signs in a dozen scripts bleeding into puddles, rust, wet concrete and plastic sheeting. Outdoors: a long road bridge over the river in the rain: guard rails, abandoned cars, cable stays slanting up into the dark, every one choked with black cable, the river far below. At the north end, the Mast: a corporate spire of light rising out of the city.

Size: 6 m wide (x) by 16 m deep (z), walls 6.0 m high. North is the far wall (z = -8.0), south the near wall (z = +8.0).

Doors:
- to **Bridge gate**: the barrier gate back to the checkpoint

Not part of the backdrop (3D models drawn live over it, listed in ToDo): enemies, pickups, and meshes (barrel, traffic_cone).

## Camera a

From (-2.7, 5.75, -2.667) looking at (0.306, 0.6, -5.677), field of view 60 degrees vertical, 1920x1080.

The north stretch from high on the west side, looking north-east: the car on its rims on the right, and at the end of the bridge the Mast rising out of the city.

In view, nearest first:
- the bridge running on north into the rain, and at its end the Mast: a spire of light over the city (centre, 5.7 m)
- an abandoned car on its rims (right, 6.0 m)

## Camera b

From (2.7, 5.75, 2.667) looking at (-0.306, 0.6, -0.344), field of view 60 degrees vertical, 1920x1080.

The middle from high on the east side, looking north-west: the open-doored car on the left, the car on its rims on the right, the west rail, the Mast far off.

In view, nearest first:
- the east guard rail (right, 5.1 m)
- an abandoned car, doors open, rain pooling on its seats (left, 6.1 m)
- an abandoned car on its rims (right, 7.0 m)
- the west guard rail, the river far below (centre, 7.8 m)

## Camera c

From (-2.7, 5.75, 7.7) looking at (0.403, 0.6, 4.79), field of view 60 degrees vertical, 1920x1080.

From the south end high on the west side, looking north-east: the barrier gate behind on the right, the open-doored car close on the left, the rails, the other car, the Mast far off.

In view, nearest first:
- the barrier gate back to the checkpoint (right, 4.7 m)
- an abandoned car, doors open, rain pooling on its seats (left, 7.0 m)
- the west guard rail, the river far below (left, 7.2 m)
- the east guard rail (centre, 10.0 m)
- an abandoned car on its rims (left, 10.5 m)

## Camera fight

From (0.0, 5.85, 7.8) looking at (0.0, 0.6, 2.482), field of view 72 degrees vertical, 1920x1080. A fight camera: used while fighting in its zone (the room's middle), so it shows the whole floor from high up.

High over the middle of the south wall, wide (fov 72), looking down across the whole room for fights: the bridge running north between its rails, both cars, the cable stays converging toward the Mast.

In view, nearest first:
- an abandoned car, doors open, rain pooling on its seats (centre, 7.8 m)
- the east guard rail (centre, 9.3 m)
- the west guard rail, the river far below (centre, 9.3 m)
- an abandoned car on its rims (centre, 11.3 m)
- the bridge running on north into the rain, and at its end the Mast: a spire of light over the city (centre, 13.2 m)

## Paint notes

- Keep the greybox framing: the depth map (`cam_<id>_depth.png`) is made from these primitives, so walls, floor and large furniture must stay where they are. Detail, texture, dirt and light are free.
- Doors are painted closed; the door transition shows them opening.
- Glass props (see-through) need the glass layer in the PSD (D-042).
