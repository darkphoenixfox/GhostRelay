# Hall (`lz_hall`)

Act I, The Lazaret. Painted room.

**In play**  Links the tank room to the office. The service shortcut unbolts from the service bay.

## The room

A steel dogleg connects the lab, service bay and office. A red warning tube lights the cargo and Med-Dose machine. Loose cable runs follow the inside bend above the sign. A cooler pool marks the turn. Amber lamps pick out the service door and the office at the far end.

The L-shaped floor spans 12 m east to west and 9.5 m north to south. The walls are 3.2 m high. North is negative z. Coordinates are in metres.

### Exits

- **Office** at (4.5, -7.725)
- **Tank room** at (-5.6, 0)
- **Service bay** at (5.725, -2.6) (initially locked)

Follow the blood from the office terminal around the inside bend to the seated staff member. The hall profile stores crawl_path in floor XZ coordinates, plus contact stains in incidents. Move the endpoint and pool with the authored body position if the column moves. Keep the west face of the lit pillar clear for the live seated staff body. Leave bodies, enemies and pickups out of the painting. The game draws three freight cases at the bend (`freight_0`, `freight_2`, `freight_3`).

## Camera a

From (-5.9, 2.6, 1.17) looking at (-1, 1, -1.25), field of view 47 degrees vertical. Render colour at 2560x1440 against the registered 1920x1080 depth grid.

Follow the floor past the cargo and vending machine. Keep the thin route past the pillar visible. The lit service door peeks past the far corner.

In view, nearest first

- bench (center, 3.2 m)
- neon back (left, 4.0 m)
- crate top (left, 4.6 m)
- crates (center, 4.9 m)
- vending panel (center, 7.0 m)
- vending (center, 7.1 m)
- pillar (center, 8.1 m)
- neon front (right, 10.3 m)

## Camera b

From (5.7, 2.9, 1.3) looking at (2, 0.6, -2.6), field of view 55 degrees vertical. Render colour at 2560x1440 against the registered 1920x1080 depth grid.

Coming from the tank room, I can see the crates and pillar, but I have to pass the vending machine before I can tell what waits at the office. Show both arms of the bend. Keep the striped foot of the service door visible at the right edge before the terminal. Keep the corner clear for the live freight crates.

In view, nearest first

- pillar (left, 3.8 m)
- vending panel (left, 5.8 m)
- vending (left, 6.0 m)
- terminal screen (right, 6.1 m)
- terminal (right, 6.2 m)
- pipes (right, 7.8 m)
- crate top (left, 8.5 m)
- crates (left, 8.6 m)
- neon back (left, 9.1 m)
- door frame (right, 9.3 m)
- office door (right, 9.5 m)
- bench (left, 10.3 m)

## Camera c

From (4.5, 2.9, -2) looking at (4.5, 0.8, -8), field of view 55 degrees vertical. Render colour at 2560x1440 against the registered 1920x1080 depth grid.

Use the bright office lamp as the destination beyond the terminal. The pipe run stays tight to the opposite wall.

In view, nearest first

- terminal screen (center, 3.2 m)
- terminal (right, 3.6 m)
- pipes (left, 4.4 m)
- door frame (center, 6.0 m)
- office door (center, 6.2 m)

## Camera d

From (-2.8, 2.05, 0.95) looking at (-5, 1.45, 0), field of view 55 degrees vertical. Render colour at 2560x1440 against the registered 1920x1080 depth grid.

Frame the tank room return door and reader in the spill from the red tube.

In view, nearest first

- bench (left, 2.3 m)
- neon back (right, 2.5 m)
- tank room door (center, 3.4 m)

## Camera e

From (3.01, 2.8, -2.6) looking at (6, 0.94, -2.6), field of view 68 degrees vertical. Render colour at 2560x1440 against the registered 1920x1080 depth grid.

Frame the terminal on the left and the closed SERVICE BAY door straight ahead. The door is painted flush on the east wall at x = 6, from z = -3.2 to -2 and from floor level to 2.2 m. Keep the lamp, stencil and striped kick plate aligned in cameras a and b.

## Paint notes

- Keep the render and its depth map aligned. Preserve the floor and walls. Check raised details against walkable space from every camera with the clearance overlay.
- Show functional doors closed and keep their thresholds clear.

The Office swing door matches the reverse view in lz_office. Use pale steel, an amber header, OFFICE lettering, handle on the right and exposed hinges on the left.

## Rebuild

Use the saved hall environment with synced fixtures and low fill. Keep the two cold haze emitters under the duct and at the risers. The hall profile uses the sealed tile finish and hall_trim.py for wiring, labels, pillar conduit and cases. Render all five finals and door portraits with the local room art compiler, install the matching depth and refresh the environment map. Preserve the split lab door and bolted service shortcut.
