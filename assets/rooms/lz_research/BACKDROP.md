# B3 research lab (`lz_research`)

Act I, The Lazaret. Compiled facility pass, pending director review.

**In play**  A Termininja patrols the south aisle. The three coolant levers open the tank hall. The terminal log records the sealing date.

## The room

Cold ceiling panels illuminate four specimen benches, a fume hood bank on the west wall and cracked fridges on the east. A lit terminal and a steel lever plate mark the two controls. Leave the plate clear for three working levers.

The floor spans 15.07 m east to west and 11.8 m north to south. The walls are 3.2 m high. North is negative z. Coordinates are in metres.

### Exits

- **B3 west corridor** at (7.26, 0)
- **Tank hall** at (-2.535, -5.625) (initially locked)

Leave enemies and pickups out of the painting. The game also draws `cardboard_box`, `lever`, `med_cart`, `office_chair`.

## Camera coverage

The overlapping side views follow the workstations. The centre has a general view in each direction and two closer shots. The combat shot shares the south-facing axis with its approach. Keep the two rows of islands clear of extra furniture. Leave space between the terminal and rear bench for an operator. The fridge and fume hood have separate service aisles.

All eight paintings were generated with ImageGen from the individual greybox guides and scaled to 2560 × 1440 with Lanczos. The depth maps and layered PSD guides use 1920 × 1080. The earlier reference image documents the original material direction.

| Camera | Position | Target | Vertical FOV | Coverage |
|---|---|---|---|---|
| controls | [-0.32, 2.45, 2.15] | [-0.32, 0.91, -4.68] | 41° | Tank Hall threshold and the live lever panel |
| a | [1.25, 3.04, -2.36] | [-5.7, 0.75, -2.36] | 48° | West fume hoods and northern approach |
| b | [-0.22, 3.04, 5.15] | [-0.22, 0.75, -2.55] | 48° | Approach to coolant controls |
| c | [-1.7, 3.04, -2.38] | [5.43, 0.75, -2.38] | 48° | West B3 threshold and sample fridge |
| d | [0.87, 3.04, 3.19] | [-5.5, 0.75, 3.19] | 43° | West terminal and bench aisle |
| fight | [-0.22, 3.04, -5.13] | [-0.22, 0.75, 2.6] | 48° | South-facing approach between benches |
| e | [-1.35, 3.04, 3.17] | [5.2, 0.75, 3.17] | 43° | East bench aisle and fridge |
| aisle | [-0.35, 3.14, -3.34] | [-0.35, 0.9, 2.57] | 41° | Combat priority between specimen benches |
