# Tank room (`lz_tank_room`)

Act I, The Lazaret. Painted room.

**In play**  The equipment bench holds the handgun. Leave the rest of the bench free. The shotgun is in the armory. This room also holds the phone clue for the armor case and the training chair. The office keycard opens decontamination.

## The room

Match the opening cinematic. Pale stained porcelain, chipped olive paint below old plaster, exposed cable loops and tarnished fittings surround the live tanks. Keep the corner behind the working tank dark with a cool spill. The game draws all three tanks, including the cracked and breached variants. A twin-display console faces the array. The operator sits south of it. The west equipment bench holds the live weapons beside the armor case. The neural chair docks on the south wall. Leave a clear route between the east phone station and the card reader.

The floor spans 8.1 m east to west and 7.7 m north to south. The walls are 3 m high. North is negative z. Coordinates are in metres.

### Exits

- **Hall** at (2.6, 0.5)
- **Decontamination** at (1.7, -5.425) (initially locked)

Leave enemies and pickups out of the painting. The game also draws `armor_case`, `desk_chair_bloody`, `gas_canister`, `glass_phone`, `relay_tank`, `relay_tank_broken`, `vr_chair`.

## Camera a

From (-4.8, 2.85, 1.8) looking at (1, 0.6, -1), field of view 55 degrees vertical. Render colour at 2560x1440 against the registered 1920x1080 depth grid.

Frame the desk between the two distinct exits. The north door has a card reader and the east door has a keypad.

In view, nearest first

- monitor (left, 5.1 m)
- desk (center, 5.4 m)
- monitor (center, 5.6 m)
- hall door (right, 8.1 m)
- pin keypad (center, 8.2 m)
- phone desk (center, 8.2 m)
- bank screens (center, 8.8 m)
- computer bank (center, 9.2 m)
- decontamination door (left, 10.0 m)
- card reader (left, 10.5 m)

## Camera b

From (0.6, 2.8, -0.6) looking at (-2.6, 0.8, -4.3), field of view 55 degrees vertical. Render colour at 2560x1440 against the registered 1920x1080 depth grid.

Leave the two damaged tanks to the engine. Match the cable runs and two-tone wall visible in the intro. Leave the west end clear for the opening tank door.

In view, nearest first

- monitor (center, 2.4 m)
- monitor (left, 2.9 m)
- desk (left, 3.0 m)
- decontamination door (right, 5.5 m)
- equipment hood (left, 5.8 m)
- equipment bench (left, 6.0 m)
- equipment back (left, 6.0 m)

## Camera c

From (2.45, 2.5, -1.8) looking at (-3.676, 0.6, 0.549), field of view 55 degrees vertical. Render colour at 2560x1440 against the registered 1920x1080 depth grid.

Show the west equipment bench and suit station beyond the desk. Leave the neural link bay open for the live training chair.

In view, nearest first

- monitor (center, 3.5 m)
- desk (center, 4.1 m)
- monitor (right, 4.2 m)
- equipment hood (right, 7.4 m)
- equipment bench (right, 7.5 m)
- equipment back (right, 7.6 m)

## Paint notes

- Keep the render and its depth map aligned. Preserve the floor and walls. Check raised details against walkable space from every camera with the clearance overlay.
- Show functional doors closed and keep their thresholds clear.
- Keep transparent surfaces on the glass layer and preserve the matching depth behind them.

The live armor locker offers two suits. Keep its opening and interaction space clear. The engine draws the locker and previews.

Leave an open knee well between the desk pedestals so a seated operator can reach the console.
