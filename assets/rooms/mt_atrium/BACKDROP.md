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

From (-5.7, 7.75, -2.333) looking at (-1.877, 0.6, -6.063), field of view 60 degrees vertical, 1920x1080.

From high on the west wall, north of centre, looking east across the atrium: ropes of hanging cable in the foreground, the dry fountain and its spire on the right, the mezzanine and the doors to the office floor ahead on the north side, the escalator climbing the east side.

In view, nearest first:
- the fountain's stone spire, cable coiled up it (right, 5.9 m)
- a wooden bench, a coat left on it (centre, 7.0 m)
- a dry fountain of black stone, Greywire roots in its basin (right, 7.2 m)
- the mezzanine along the north wall, glass-railed, the escalator arriving at its east end (right, 8.0 m)
- a long escalator climbing the east side to the mezzanine (right, 8.6 m)
- glass doors under the mezzanine, beside the escalator's top: the way up to the office floor (centre, 10.2 m)

## Camera b

From (5.7, 7.75, 2.333) looking at (1.877, 0.6, -1.397), field of view 60 degrees vertical, 1920x1080.

From high on the east wall, south of centre, looking west: the glass doors to the lobby (left), the mezzanine and the office floor doors on the right, the fountain under its curtains of cable in the middle, the ficus and benches and the service stair door on the far west wall.

In view, nearest first:
- a long escalator climbing the east side to the mezzanine (centre, 6.3 m)
- the mezzanine along the north wall, glass-railed, the escalator arriving at its east end (right, 7.8 m)
- the fountain's stone spire, cable coiled up it (centre, 7.9 m)
- a dry fountain of black stone, Greywire roots in its basin (centre, 9.1 m)
- a wooden bench (left, 9.7 m)
- a steel service door, SERVICE STAIR, chained shut from the other side (left, 10.5 m)
- glass doors under the mezzanine, beside the escalator's top: the way up to the office floor (centre, 11.1 m)
- a wooden bench, a coat left on it (centre, 12.4 m)

## Camera c

From (-5.7, 7.75, 6.7) looking at (-1.738, 0.6, 3.119), field of view 60 degrees vertical, 1920x1080.

From high in the south-west corner, looking east and north: the cable ropes on the left, the lobby doors ahead on the south wall, a bench, the fountain, a dead ficus, the mezzanine and the office floor doors far off on the left, the escalator on the far east side.

In view, nearest first:
- a dead ficus in a steel pot (centre, 6.0 m)
- a steel service door, SERVICE STAIR, chained shut from the other side (left, 7.1 m)
- the tall glass doors to the lobby (right, 7.8 m)
- a wooden bench (centre, 8.1 m)
- a dead ficus in a steel pot (right, 9.0 m)
- the fountain's stone spire, cable coiled up it (centre, 9.7 m)
- a wooden bench, a coat left on it (left, 10.7 m)
- a dry fountain of black stone, Greywire roots in its basin (centre, 10.9 m)
- a long escalator climbing the east side to the mezzanine (centre, 12.4 m)
- glass doors under the mezzanine, beside the escalator's top: the way up to the office floor (left, 13.9 m)

## Camera fight

From (0.0, 7.85, 6.8) looking at (0.0, 0.6, 0.119), field of view 72 degrees vertical, 1920x1080. A fight camera: used while fighting in its zone (the room's middle), so it shows the whole floor from high up.

A fight camera high over the middle of the south wall, wide, looking north the length of the atrium: the hanging cable, the service stair door and a bench on the left, the fountain in the middle, the escalator on the right, the mezzanine and the office floor doors on the far north wall.

In view, nearest first:
- a dead ficus in a steel pot (centre, 5.8 m)
- a dead ficus in a steel pot (left, 5.8 m)
- ropes and curtains of black Greywire cable hanging from the glass roof (centre, 6.5 m)
- a wooden bench (left, 7.8 m)
- a steel service door, SERVICE STAIR, chained shut from the other side (left, 8.2 m)
- the fountain's stone spire, cable coiled up it (centre, 8.6 m)
- a long escalator climbing the east side to the mezzanine (right, 9.6 m)
- a dry fountain of black stone, Greywire roots in its basin (centre, 9.8 m)
- the mezzanine along the north wall, glass-railed, the escalator arriving at its east end (centre, 11.5 m)
- a wooden bench, a coat left on it (centre, 12.2 m)
- glass doors under the mezzanine, beside the escalator's top: the way up to the office floor (centre, 14.3 m)

## Paint notes

- Keep the greybox framing: the depth map (`cam_<id>_depth.png`) is made from these primitives, so walls, floor and large furniture must stay where they are. Detail, texture, dirt and light are free.
- Doors are painted closed; the door transition shows them opening.
- Glass props (see-through) need the glass layer in the PSD (D-042).
