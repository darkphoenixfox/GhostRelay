# Tank hall (`lz_tank_hall`)

Act I, The Lazaret. Compiled facility pass, pending director review.

**In play**  V / 02 and V / 05 each hold a suspended Relapse with 20 HP. Inspecting or hitting either plinth or taking the Orison card releases both together.

## The room

Two banks of individual steel plinths flank a recessed service trench with twenty framed glass panes. A north wall stencil uses the Orison headband insignia. The pressure door matches the one in Research. The high south window shows a dark scientific viewing booth above Research. Behind smoked glass, unlit monitors and a microscope frame a faint bloodied scientist slumped against the back wall just right of centre. This is painted scenery only, separate from the playable Observation room. Each vessel lights its own section of the aisle with a desaturated turquoise spill. Keep the ceiling service runs dark. The floor spans 10 m east to west and 11.29 m north to south, with a 5 m ceiling. North is negative z.

The only exit is the B3 research lab at (0, 5.37).

## Paint notes

- The six `vat_*_base` props anchor live tanks. Paint the plinths, cable run and room shell. Leave all cylinders, labels, fluid, broken glass, spill and both occupants to Godot. No baked vat masks.
- Keep both middle plinths clear. The Relapses land at (-1.08, -1.13) and (1.08, -1.13). Keep the aisle and the card at (2.09, -4.5) clear of painted obstructions.
- The gas canisters, med cart, IV stand, vapour, pickups and characters are live.

## Build

The editable room spec controls the camera positions, scopes, glass run, live vat anchors and light sources. The industrial compiler calls `scripts/room_art/containment.py`. The director reference in `scripts/room_art/library/containment.png` supplies the monitor details. The lab and hall share the 25-tile atlas, worn metal and enamel finishes and split-door model. The illustrated monitor carts have matching blockers. The glass trench is a level walkable surface and its pipework stays below the floor.

Use `python scripts/room_art/batch.py --job pressurewear --final lz_tank_hall` and install the complete staged set via the room art installer. Refresh the environment with `python scripts/tools/room_env.py lz_tank_hall --force`. Verify with live tanks in Godot. Camera B cuts the south wall and its observation window together. Camera C sees the intact booth and the exit.

## Camera a

From (0.05, 3.76, 2.49) looking at (0.019, 0.593, -3.764), vertical field of view 63.8 degrees.

Frame the northern card pickup between the plinths, with the canisters on the west side.

## Camera b

From (0, 2.46, 8.35) looking at (0, 1.06, -4.4), vertical field of view 49 degrees.

Show both banks and the landing zone. This is the wide shot during the second half of the breakout.

## Camera c

From (0.13, 3.79, -2.5) looking at (0.049, 0.9, 3.764), vertical field of view 63.9 degrees.

Look south toward the research entrance and the observation window.

## Camera breach

From (0.3, 2.15, 3.25) looking at (-3.45, 1.66, -0.91), vertical field of view 41 degrees.

Hold on V / 02 for the first 0.75 seconds, then cut wide before both tanks break. Its camera zone lies inside the blocked plinth so only the event calls it. All four paintings are 2560 by 1440. Their depth maps remain 1920 by 1080.
