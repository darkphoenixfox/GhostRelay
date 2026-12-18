# Depot office (`lt_depot_office`)

Act II, Lowtide. Draft room (D-290): primitives only, ready for its backdrops.

**In play:** The dispatcher's office: the tram key, with Pickers stripping the copper.

## The room

Late 22nd century Lowtide, a drowned cyberpunk city in endless rain: towers choked in black cable, neon signs in a dozen scripts bleeding into puddles, rust, wet concrete and plastic sheeting. A small dispatcher's office over the depot floor: a desk with route boards and a dead radio, a key cabinet on the wall, a route map of Lowtide's tram lines, an internal window onto the depot. A green desk lamp, the depot's amber light through the glass.

Size: 6 m wide (x) by 5 m deep (z), walls 3.0 m high. North is the far wall (z = -2.5), south the near wall (z = +2.5).

Doors:
- to **Tram depot**: the door to the depot floor

Not part of the backdrop (3D models drawn live over it, listed in ToDo): enemies, pickups, and meshes (cardboard_box, office_chair).

## Camera a

From (-2.7, 2.75, 2.2) looking at (-0.563, 0.6, 0.063), field of view 60 degrees vertical, 1920x1080.

From high in the south-west corner, looking north-east: the key cabinet close on the left (west wall), the dispatcher's desk with its green lamp, the route map on the north wall, the lockers on the right.

In view, nearest first:
- an internal window in the south wall over the depot floor (right, 1.4 m)
- a key cabinet on the west wall, tram keys on numbered hooks (left, 1.6 m)
- the door to the depot floor (right, 2.4 m)
- the dispatcher's desk: route boards, a dead radio, a green lamp, the last dispatch sheet (centre, 4.8 m)
- a route map of Lowtide's tram lines on the north wall (centre, 5.4 m)
- a pair of lockers (centre, 6.2 m)

## Camera b

From (2.7, 2.75, 2.2) looking at (0.563, 0.6, 0.063), field of view 60 degrees vertical, 1920x1080.

From high in the south-east corner, looking north-west: the lockers on the right, the desk, the route map, the key cabinet on the far west wall (left).

In view, nearest first:
- the door to the depot floor (left, 2.4 m)
- an internal window in the south wall over the depot floor (left, 2.8 m)
- a pair of lockers (right, 3.2 m)
- a route map of Lowtide's tram lines on the north wall (right, 4.3 m)
- a key cabinet on the west wall, tram keys on numbered hooks (left, 5.0 m)
- the dispatcher's desk: route boards, a dead radio, a green lamp, the last dispatch sheet (centre, 5.4 m)

## Paint notes

- Keep the greybox framing: the depth map (`cam_<id>_depth.png`) is made from these primitives, so walls, floor and large furniture must stay where they are. Detail, texture, dirt and light are free.
- Doors are painted closed; the door transition shows them opening.
- Glass props (see-through) need the glass layer in the PSD (D-042).
