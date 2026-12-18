# Roof garden (`mt_roof_garden`)

Act III, The Mast. Draft room (D-290): primitives only, ready for its backdrops.

**In play:** A relay node (save) before the arena, and the memorial plaque with Lise Vey's dates.

## The room

A roof garden at the top of the Mast, open to the storm: paved paths, raised beds of dead lavender and grass, a single dead cherry tree over a small stone memorial, all fenced by tall glass balustrades (the room's walls) with the city and the storm beyond them: rain, lightning, Lowtide's neon far below. Greywire has rooted in the beds and climbs the glass. A relay node stands in a nest of cable by the east balustrade, glowing cyan. Storm light, rain on everything, the node's glow.

Size: 12 m wide (x) by 10 m deep (z), walls 6.0 m high. North is the far wall (z = -5.0), south the near wall (z = +5.0).

Doors:
- to **Vey's office**: the glass doors into Vey's office

Not part of the backdrop (3D models drawn live over it, listed in ToDo): enemies, pickups, and meshes (bucket, plastic_chair, relay_node).

## Camera a

From (-5.7, 5.75, 4.7) looking at (-2.692, 0.6, 1.692), field of view 60 degrees vertical, 1920x1080.

From high in the south-west corner, looking north-east: the west glass balustrade and the storm beyond, the lavender bed, the wet paths on the right, the dead cherry tree and its memorial, the relay node in its nest against the east balustrade far right, the north balustrade and the city far below.

In view, nearest first:
- the glass balustrade, rain sheeting down it, cable climbing it (left, 5.8 m)
- the glass doors into Vey's office (right, 6.0 m)
- a raised bed of dead lavender, Greywire rooted in it (left, 7.6 m)
- wet paved paths (centre, 8.7 m)
- a dead cherry tree, its branches bare and dripping (centre, 9.1 m)
- a raised bed of dead grass (right, 9.1 m)
- a small stone memorial under the tree with a brass plaque (centre, 9.9 m)
- the tall glass balustrade, the storm and the city's lights far below beyond it (centre, 10.7 m)
- the glass balustrade, lightning beyond (right, 11.2 m)
- a nest of cable against the east balustrade around the relay node, glowing cyan (centre, 11.5 m)

## Camera b

From (1.7, 5.75, 4.7) looking at (1.7, 0.6, 0.446), field of view 60 degrees vertical, 1920x1080.

From high over the south side, east of centre, looking north: the wet paths below, the relay node glowing in its nest on the right, the cherry tree and its memorial ahead, the lavender bed on the left, the storm beyond the north balustrade.

In view, nearest first:
- a raised bed of dead grass (centre, 5.6 m)
- wet paved paths (centre, 6.8 m)
- the glass balustrade, lightning beyond (right, 6.8 m)
- a dead cherry tree, its branches bare and dripping (centre, 7.7 m)
- a nest of cable against the east balustrade around the relay node, glowing cyan (right, 7.8 m)
- a raised bed of dead lavender, Greywire rooted in it (left, 7.8 m)
- a small stone memorial under the tree with a brass plaque (centre, 8.3 m)
- the tall glass balustrade, the storm and the city's lights far below beyond it (centre, 10.0 m)

## Camera c

From (5.7, 5.75, 4.7) looking at (2.692, 0.6, 1.692), field of view 60 degrees vertical, 1920x1080.

From high in the south-east corner, looking north-west: the east balustrade with lightning beyond, the relay node in its nest, the paths, the cherry tree and memorial, the lavender bed and the west balustrade far off (left).

In view, nearest first:
- the glass balustrade, lightning beyond (right, 5.8 m)
- the glass doors into Vey's office (left, 6.0 m)
- a raised bed of dead grass (centre, 6.4 m)
- a nest of cable against the east balustrade around the relay node, glowing cyan (right, 6.7 m)
- a dead cherry tree, its branches bare and dripping (centre, 8.6 m)
- wet paved paths (centre, 8.7 m)
- a small stone memorial under the tree with a brass plaque (centre, 9.4 m)
- the tall glass balustrade, the storm and the city's lights far below beyond it (centre, 10.7 m)
- a raised bed of dead lavender, Greywire rooted in it (centre, 11.0 m)
- the glass balustrade, rain sheeting down it, cable climbing it (left, 11.2 m)

## Paint notes

- Keep the greybox framing: the depth map (`cam_<id>_depth.png`) is made from these primitives, so walls, floor and large furniture must stay where they are. Detail, texture, dirt and light are free.
- Doors are painted closed; the door transition shows them opening.
- Glass props (see-through) need the glass layer in the PSD (D-042).
