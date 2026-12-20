# Generator room (`lz_generator`)

Act I, The Lazaret. Painted pass, pending director review.

**In play**  Install three fuses in the north-wall box to restore power and restart the stairwell lift.

## The room

Two yellow and black generator housings anchor the western corners. A steel catwalk runs high along the east side. Thick cable trays cross overhead. Red standby lamps catch an oily drain in the central lane.

The floor spans 7.23 m east to west and 9 m north to south. The walls are 4 m high. North is negative z. Coordinates are in metres.

### Exits

- **B4 east service corridor** at (3.34, 0)

Leave enemies and pickups out of the painting. The game also draws `barrel`, `fuse_box`, `gas_canister`.

## Camera a

From (1.3, 3.17, 3.42) looking at (0.237, 0.096, -2.294), field of view 62 degrees vertical. Render colour at 2560x1440 against the registered 1920x1080 depth grid.

Read the north generator and the fuse-box approach in the same shot. Keep the wall behind the live controls plain.

In view, nearest first

- catwalk (right, 3.8 m)
- generator housing (left, 4.3 m)
- drain (center, 4.4 m)
- B4 east service corridor door (right, 4.6 m)
- generator housing (left, 7.9 m)

## Camera b

From (1.3, 3.17, -3.42) looking at (0.237, 0.096, 2.294), field of view 62 degrees vertical. Render colour at 2560x1440 against the registered 1920x1080 depth grid.

Show the south housing and the supply area beyond the entrance. Preserve the route between the two machines.

In view, nearest first

- catwalk (left, 3.8 m)
- generator housing (right, 4.3 m)
- B4 east service corridor door (left, 4.6 m)
- drain (center, 5.1 m)
- generator housing (right, 7.9 m)

## Paint notes

- Keep the render and its depth map aligned. Preserve the floor outline, wall edges and furniture silhouettes.
- Show functional doors closed and keep their thresholds clear.
- For the `powered` variant, bring up the white work lights without moving any geometry.
- Leave the north-wall fuse box, both floor conduits, cartridges and indicators to the engine in both variants.
