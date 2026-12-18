# R&D lab (`mt_rnd_lab`)

Act III, The Mast. Draft room (D-290): primitives only, ready for its backdrops.

**In play:** Where the private lift stops. Hollow research; a Hollow stalker on a frame wakes. Unbolts the stair down to the atrium.

## The room

Orison's research and development lab high in the Mast: white benches, a glass clean room, a Hollow strapped upright in a steel frame with cables in its spine, racks of forearm blades, a whiteboard of diagrams. Greywire cable has grown in through the ceiling vents and down the walls. Clean, cold white light, very bright.

Size: 10 m wide (x) by 8 m deep (z), walls 3.5 m high. North is the far wall (z = -4.0), south the near wall (z = +4.0).

Doors:
- to **Atrium**: the service stair door down to the atrium, a heavy bolt on this side (starts locked)
- to **Elevator hall**: the private lift's brass doors
- to **Hollow vats**: a pressure door marked VESSEL PRODUCTION

Not part of the backdrop (3D models drawn live over it, listed in ToDo): enemies, pickups, and meshes (gas_canister, iv_stand, med_cart, stool).

## Camera a

From (-4.7, 3.25, -3.7) looking at (-2.5, 0.6, -1.5), field of view 60 degrees vertical, 1920x1080.

From high in the north-west corner, looking south-east: the two lab benches on the right, the glass clean room ahead in the north-west corner, the Hollow in its steel frame, the vat hall's pressure door on the north wall, the blade rack and the service stair door on the east wall (right).

In view, nearest first:
- a glass clean room in the north-west corner, its door cracked (centre, 2.8 m)
- a pressure door marked VESSEL PRODUCTION (left, 3.2 m)
- a steel frame holding a Hollow upright, cables plugged into its spine (left, 5.0 m)
- a white lab bench with blade prototypes and tools (centre, 6.3 m)
- a whiteboard of diagrams: a body, a mind, an arrow between them crossed out (right, 6.6 m)
- a rack of forearm blades on the east wall (left, 7.3 m)
- a white lab bench, a smashed microscope on it (centre, 8.2 m)
- the private lift's brass doors (left, 8.6 m)
- the service stair door down to the atrium, a heavy bolt on this side (centre, 10.2 m)

## Camera b

From (4.7, 3.25, -3.7) looking at (2.5, 0.6, -1.5), field of view 60 degrees vertical, 1920x1080.

From high in the north-east corner, looking south-west: cable growing through the ceiling vent just above, the service stair door below on the right, the benches, the blade rack on the right, the Hollow's frame and the pressure door ahead, the clean room and the private lift's doors on the far west side (left).

In view, nearest first:
- a rack of forearm blades on the east wall (left, 2.2 m)
- the private lift's brass doors (left, 3.2 m)
- a steel frame holding a Hollow upright, cables plugged into its spine (right, 3.9 m)
- a pressure door marked VESSEL PRODUCTION (right, 4.3 m)
- the service stair door down to the atrium, a heavy bolt on this side (left, 5.9 m)
- a white lab bench, a smashed microscope on it (centre, 6.1 m)
- a glass clean room in the north-west corner, its door cracked (right, 6.3 m)
- a white lab bench with blade prototypes and tools (centre, 7.9 m)
- a whiteboard of diagrams: a body, a mind, an arrow between them crossed out (centre, 8.9 m)

## Camera fight

From (0.0, 3.35, 3.8) looking at (0.0, 0.6, -0.098), field of view 72 degrees vertical, 1920x1080. A fight camera: used while fighting in its zone (the room's middle), so it shows the whole floor from high up.

A fight camera, wide. From high over the middle of the south wall, looking north: the two benches below, the clean room on the left, the Hollow in its frame in the middle, the blade rack on the right, the pressure door to the vats on the far wall.

In view, nearest first:
- a white lab bench with blade prototypes and tools (left, 3.5 m)
- a white lab bench, a smashed microscope on it (right, 3.5 m)
- the private lift's brass doors (right, 4.4 m)
- a glass clean room in the north-west corner, its door cracked (left, 6.2 m)
- a steel frame holding a Hollow upright, cables plugged into its spine (centre, 6.5 m)
- a rack of forearm blades on the east wall (right, 6.6 m)
- a pressure door marked VESSEL PRODUCTION (centre, 7.6 m)

## Paint notes

- Keep the greybox framing: the depth map (`cam_<id>_depth.png`) is made from these primitives, so walls, floor and large furniture must stay where they are. Detail, texture, dirt and light are free.
- Doors are painted closed; the door transition shows them opening.
- Glass props (see-through) need the glass layer in the PSD (D-042).
