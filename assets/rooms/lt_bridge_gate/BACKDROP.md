# Bridge gate (`lt_bridge_gate`)

Act II, Lowtide. Draft room (D-290): primitives only, ready for its backdrops.

**In play:** The act's boss fight: an Orison sweeper captain and a Hollow elite. The bridge pass opens the gate.

## The room

Late 22nd century Lowtide, a drowned cyberpunk city in endless rain: towers choked in black cable, neon signs in a dozen scripts bleeding into puddles, rust, wet concrete and plastic sheeting. Outdoors: Orison's checkpoint at the foot of the bridge: a barrier gate with a pass reader and a scanner arch (north), toll booths, concrete blocks, a burned-out car, a searchlight tower. Searchlight white and warning red against the rain and the neon.

Size: 12 m wide (x) by 10 m deep (z), walls 6.0 m high. North is the far wall (z = -5.0), south the near wall (z = +5.0).

Doors:
- to **Cable yard**: the gap in the fence back to the cable yard
- to **The bridge**: the barrier gate onto the bridge, a pass reader glowing red (starts locked)

Not part of the backdrop (3D models drawn live over it, listed in ToDo): enemies, pickups, and meshes (barrel, traffic_cone).

## Camera a

From (-5.7, 5.75, 4.7) looking at (-2.692, 0.6, 1.692), field of view 60 degrees vertical, 1920x1080.

From the south-west corner high up, looking north-east: the concrete blocks, the toll booths, the smoking burned-out car, the scanner arch and the red-lit barrier gate in the barrier wall ahead.

In view, nearest first:
- the gap in the fence back to the cable yard (right, 4.7 m)
- a concrete road block (centre, 6.3 m)
- a searchlight tower (right, 7.9 m)
- a toll booth with smashed glass (centre, 8.1 m)
- a burned-out car (left, 8.2 m)
- a concrete road block, sprayed with Picker tags (centre, 9.0 m)
- Orison's barrier wall across the bridge approach, the gate in it (centre, 10.0 m)
- a scanner arch in front of the barrier gate, its pass reader glowing red (centre, 10.5 m)
- a second toll booth with an Orison logo (centre, 10.8 m)
- the barrier gate onto the bridge, a pass reader glowing red (centre, 11.4 m)

## Camera b

From (1.7, 5.75, 4.7) looking at (1.7, 0.6, 0.446), field of view 60 degrees vertical, 1920x1080.

From the middle of the south side, looking north-west: the tagged block, the other block on the left, the toll booths, the scanner arch and the gate on the right, the burned-out car far off.

In view, nearest first:
- a concrete road block (left, 6.1 m)
- a concrete road block, sprayed with Picker tags (centre, 6.4 m)
- a second toll booth with an Orison logo (centre, 7.7 m)
- a toll booth with smashed glass (left, 7.7 m)
- a scanner arch in front of the barrier gate, its pass reader glowing red (centre, 8.6 m)
- a burned-out car (left, 9.2 m)
- Orison's barrier wall across the bridge approach, the gate in it (centre, 9.2 m)
- the barrier gate onto the bridge, a pass reader glowing red (centre, 9.7 m)

## Camera c

From (5.7, 5.75, 4.7) looking at (2.692, 0.6, 1.692), field of view 60 degrees vertical, 1920x1080.

From the south-east corner, looking north-west: the blocks on the left, the Orison toll booth, the scanner arch and the gate ahead, the burned-out car far left.

In view, nearest first:
- a searchlight tower (centre, 3.1 m)
- a second toll booth with an Orison logo (right, 7.2 m)
- the gap in the fence back to the cable yard (left, 7.4 m)
- a concrete road block, sprayed with Picker tags (centre, 7.6 m)
- a scanner arch in front of the barrier gate, its pass reader glowing red (right, 8.7 m)
- the barrier gate onto the bridge, a pass reader glowing red (right, 9.6 m)
- a concrete road block (left, 9.9 m)
- a toll booth with smashed glass (centre, 9.9 m)
- Orison's barrier wall across the bridge approach, the gate in it (centre, 10.0 m)
- a burned-out car (centre, 12.2 m)

## Camera fight

From (0.0, 5.85, 4.8) looking at (0.0, 0.6, -0.518), field of view 72 degrees vertical, 1920x1080. A fight camera: used while fighting in its zone (the room's middle), so it shows the whole floor from high up.

High over the middle of the south wall, wide (fov 72), looking down across the whole room for fights: the blocks, the booths either side, the scanner arch and the gate ahead, the smoking car on the left.

In view, nearest first:
- a concrete road block (left, 6.1 m)
- a concrete road block, sprayed with Picker tags (centre, 6.5 m)
- a second toll booth with an Orison logo (right, 8.0 m)
- a toll booth with smashed glass (centre, 8.0 m)
- a scanner arch in front of the barrier gate, its pass reader glowing red (centre, 9.0 m)
- a burned-out car (left, 9.6 m)
- Orison's barrier wall across the bridge approach, the gate in it (centre, 9.8 m)
- the barrier gate onto the bridge, a pass reader glowing red (centre, 10.3 m)

## Paint notes

- Keep the greybox framing: the depth map (`cam_<id>_depth.png`) is made from these primitives, so walls, floor and large furniture must stay where they are. Detail, texture, dirt and light are free.
- Doors are painted closed; the door transition shows them opening.
- Glass props (see-through) need the glass layer in the PSD (D-042).
