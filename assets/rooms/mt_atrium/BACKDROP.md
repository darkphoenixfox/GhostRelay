# Atrium (`mt_atrium`)

Act III, The Mast. Draft room (D-290): primitives only, ready for its backdrops.

**In play:** The ground-floor hub: the escalator up to the office floor, the service stair to the labs (a shortcut that opens from above).

## The room

The Mast's atrium, three storeys tall: a dry fountain of black stone in the middle, marble floors, a glass roof far above sagging under mats of black Greywire cable that hang down in ropes and curtains. A long escalator climbs the east side to a mezzanine and the office floor; planters of dead ficus, benches, a steel service door on the west wall. Grey storm light falls through the cable; a few amber uplights still burn.

Size: 12 m wide (x) by 14 m deep (z), walls 8.0 m high. North is the far wall (z = -7.0), south the near wall (z = +7.0).

Doors:
- to **Mast lobby**: the tall glass doors to the lobby
- to **Elevator hall**: glass doors under the mezzanine, beside the escalator's top: the way up to the office floor
- to **R&D lab**: a steel service door, SERVICE STAIR, chained shut from the other side (starts locked)

Not part of the backdrop (3D models drawn live over it, listed in ToDo): enemies, pickups, and meshes (cardboard_box, plastic_chair, traffic_cone, trash_can).

## Camera a

From (-5.7, 4.35, -2.333) looking at (-3.324, 0.6, -4.971), field of view 60 degrees vertical, 1920x1080.

From high over the middle of the west wall, looking north-east: ropes of hanging cable in the foreground, the dry fountain and its spire on the right, the mezzanine and the doors to the office floor ahead on the north side, the escalator climbing the east side.

In view, nearest first:
- a wooden bench, a coat left on it (centre, 4.1 m)
- a steel service door, SERVICE STAIR, chained shut from the other side (left, 5.0 m)
- glass doors under the mezzanine, beside the escalator's top: the way up to the office floor (centre, 7.8 m)

## Camera b

From (-5.7, 4.35, 2.333) looking at (-3.324, 0.6, -0.304), field of view 60 degrees vertical, 1920x1080.

From high over the middle of the west wall, looking north-east: the glass doors to the lobby (left), the mezzanine and the office floor doors on the right, the fountain under its curtains of cable in the middle, the ficus and benches and the service stair door on the far west wall.

In view, nearest first:
- the fountain's stone spire, cable coiled up it (right, 5.3 m)
- a dry fountain of black stone, Greywire roots in its basin (right, 6.5 m)
- a wooden bench, a coat left on it (left, 6.5 m)
- a steel service door, SERVICE STAIR, chained shut from the other side (left, 7.4 m)
- glass doors under the mezzanine, beside the escalator's top: the way up to the office floor (centre, 10.2 m)

## Camera c

From (-5.7, 4.35, 6.7) looking at (-3.317, 0.6, 4.069), field of view 60 degrees vertical, 1920x1080.

From high in the south-west corner, looking north-east: the cable ropes on the left, the lobby doors ahead on the south wall, a bench, the fountain, a dead ficus, the mezzanine and the office floor doors far off on the left, the escalator on the far east side.

In view, nearest first:
- a dead ficus in a steel pot (centre, 3.1 m)
- the tall glass doors to the lobby (right, 4.9 m)
- a wooden bench (centre, 5.4 m)
- a dead ficus in a steel pot (right, 6.3 m)
- the fountain's stone spire, cable coiled up it (centre, 7.6 m)
- a dry fountain of black stone, Greywire roots in its basin (centre, 8.7 m)
- a wooden bench, a coat left on it (left, 8.7 m)
- a steel service door, SERVICE STAIR, chained shut from the other side (left, 9.6 m)

## Camera fight

From (0.0, 4.35, 6.8) looking at (0.0, 0.6, 2.42), field of view 72 degrees vertical, 1920x1080. A fight camera: used while fighting in its zone (the room's middle), so it shows the whole floor from high up.

A fight camera, wide. From high over the middle of the south wall, looking north: the hanging cable, the service stair door and a bench on the left, the fountain in the middle, the escalator on the right, the mezzanine and the office floor doors on the far north wall.

In view, nearest first:
- a dead ficus in a steel pot (right, 3.0 m)
- a wooden bench (left, 5.2 m)
- the fountain's stone spire, cable coiled up it (centre, 6.4 m)
- a dry fountain of black stone, Greywire roots in its basin (centre, 7.4 m)
- a long escalator climbing the east side to the mezzanine (right, 7.5 m)
- a wooden bench, a coat left on it (left, 10.1 m)
- a steel service door, SERVICE STAIR, chained shut from the other side (left, 12.6 m)
- glass doors under the mezzanine, beside the escalator's top: the way up to the office floor (centre, 12.6 m)

## Paint notes

- Keep the greybox framing: the depth map (`cam_<id>_depth.png`) is made from these primitives, so walls, floor and large furniture must stay where they are. Detail, texture, dirt and light are free.
- Doors are painted closed; the door transition shows them opening.
- Glass props (see-through) need the glass layer in the PSD (D-042).
