# B3 research lab (`lz_research`)

Act I, The Lazaret. Painted pass, pending director review.

**In play**  The three coolant levers open the tank hall. The terminal log records the sealing date.

## The room

Cold ceiling panels illuminate four specimen benches, a fume hood bank on the west wall and cracked fridges on the east. A lit terminal and a steel lever plate mark the two controls. Leave the plate clear for three working levers.

The floor spans 15.07 m east to west and 11.8 m north to south. The walls are 3.2 m high. North is negative z. Coordinates are in metres.

### Exits

- **B3 west corridor** at (7.26, 0)
- **Tank hall** at (-2.535, -5.625) (initially locked)

Leave enemies and pickups out of the painting. The game also draws `cardboard_box`, `lever`, `med_cart`, `office_chair`.

## Camera a

From (3.02, 3, -0.6) looking at (-5.033, 0.403, -0.19), field of view 66.5 degrees vertical, 1920x1080.

Show the west terminal beyond the lab benches and the fume hoods across the main aisle.

In view, nearest first

- bench (left, 3.0 m)
- bench (center, 7.6 m)
- Tank hall door (right, 7.9 m)
- bench (left, 8.9 m)
- fume hoods (center, 10.6 m)
- terminal screen (left, 11.2 m)
- terminal (left, 11.5 m)

## Camera b

From (-8.1, 3.05, 0.73) looking at (0.014, 0.385, 0.227), field of view 65.8 degrees vertical, 1920x1080.

Look along the cross aisle toward the west corridor entrance, leaving both sides of the benches open.

In view, nearest first

- bench (center, 4.8 m)
- bench (right, 5.9 m)
- Tank hall door (left, 8.8 m)
- bench (center, 10.8 m)
- lever plate (left, 11.2 m)
- bench (right, 11.3 m)
- fridges (center, 15.4 m)
- B3 west corridor door (center, 15.7 m)

## Camera c

From (-3.06, 2.98, -0.45) looking at (5.029, 0.43, -0.142), field of view 66.2 degrees vertical, 1920x1080.

Frame the east fridges and the clear doorway beside them.

In view, nearest first

- bench (center, 6.1 m)
- lever plate (left, 6.8 m)
- bench (right, 7.6 m)
- B3 west corridor door (center, 10.7 m)
- fridges (center, 10.7 m)

## Camera fight

From (0.18, 3.05, 7.99) looking at (0.015, -0.009, -0.71), field of view 63.1 degrees vertical, 1920x1080. Combat view.

Show the central fight lanes and the lever plate on the far wall, with a clean path to the tank hall.

In view, nearest first

- bench (right, 5.1 m)
- bench (left, 6.2 m)
- bench (right, 8.0 m)
- bench (left, 8.7 m)
- fridges (right, 9.2 m)
- B3 west corridor door (right, 11.0 m)
- fume hoods (left, 13.5 m)
- lever plate (center, 14.0 m)
- Tank hall door (center, 14.2 m)

## Paint notes

- Keep the render and its depth map aligned. Preserve the floor outline, wall edges and furniture silhouettes.
- Show functional doors closed and keep their thresholds clear.
