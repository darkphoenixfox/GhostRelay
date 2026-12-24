# Observation room (`lz_observation`)

Act I, The Lazaret. Compiled facility pass, pending director review.

**In play**  The coolant diagram gives the lever order. The log and Blodex share the console.

## The room

Cool surveillance feeds light the north desk. A red fault beacon hangs over the east aisle. The operator has collapsed at the double-sided control island. A marked coolant diagram and a research pad lie at opposite ends of its worn surface.

The floor spans 5.07 m east to west and 5.29 m north to south. The walls are 3 m high. North is negative z. Coordinates are in metres.

### Exits

- **B3 north corridor** at (2.26, 1.045)

Leave enemies and pickups out of the painting. Godot draws the chairs, operator, specimen carrier and cooling haze.

## Camera a

Look across the slumped operator and the control island toward the north wall. Cut away the south equipment with the south wall. Keep the red bypass markings visible above the screen line.

## Camera b

Look south from the surveillance bank. Frame the North B3 door on the left and both aisles around the island.

## Rebuild

Save the layout in the editor. Render both cameras with the Observation profile and install them together with their art depths and door portrait. The monitor artwork is sampled from the director's reference in `scripts/room_art/library/inset_surveillance.png` by `observation.py`. All screens are opaque. The old window mask and behind-glass depth should be absent.
