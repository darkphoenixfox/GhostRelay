# Tank hall (`lz_tank_hall`)

Act I, The Lazaret

**In play**  V / 02 holds the Relapse. Inspecting or striking its plinth starts the breakout. Taking the Orison card at the north end also releases it if the tank is intact.

## The room

Two banks of steel plinths flank a dark strip of glass flooring. The window high above the south door looks into Observation. Cold green spill runs along both walls. The floor spans 10 m east to west and 11.29 m north to south, with a 5 m ceiling. North is negative z.

The only exit is the B3 research lab at (0, 5.37).

## Paint notes

- The six `vat_*_base` props anchor live tanks. Paint the plinths, cable run and room shell. Leave all cylinders, labels, fluid, broken glass, spill and the occupant to Godot. No baked vat masks.
- Keep the west middle plinth clear. The Relapse lands at (-1.08, 1.52). Keep the aisle and the card at (2.09, -4.5) clear of painted obstructions.
- The gas canisters, med cart, IV stand, vapour, pickups and characters are live.

## Camera a

From (0.05, 4.35, 2.49) looking at (0.019, 0.593, -3.764), vertical field of view 63.8 degrees.

Frame the northern card pickup between the plinths, with the canisters on the west side.

## Camera b

From (-0.12, 3.3, 5.25) looking at (0, 1.06, -0.8), vertical field of view 71 degrees.

Show both banks and the landing zone. This is the wide shot during the second half of the breakout.

## Camera c

From (0.13, 4.32, -2.5) looking at (0.049, 0.579, 3.764), vertical field of view 63.9 degrees.

Look south toward the research entrance and the observation window.

## Camera breach

From (0.3, 2.15, 3.25) looking at (-3.45, 1.66, -0.91), vertical field of view 41 degrees.

Hold on V / 02 for the first 1.45 seconds. Its camera zone lies inside the blocked plinth so only the event calls it. All four paintings and their depth maps are 1920 by 1080.
