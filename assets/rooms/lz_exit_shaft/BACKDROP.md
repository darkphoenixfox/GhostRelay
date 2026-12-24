# Lift shaft (`lz_exit_shaft`)

Act I, The Lazaret. Compiled interior, pending director review.

**In play**  The lift takes the player to Lowtide at the end of Act I.

## The room

A scratched steel service car with a mesh ceiling and a single warm lamp. The narrow control plate is set into the east wall. The sealed B4 stop faces the lobby door.

The floor spans 4 m east to west and 4 m north to south. The walls are 3 m high. North is negative z. Coordinates are in metres.

### Exits

- **Lift lobby** at (0, -1.725)

Leave enemies and pickups out of the painting.

## Camera a

From (-1.85, 1.25, 1.15) looking at (1.33, 0.88, -0.13), vertical FOV 68 degrees. Zone from (-0.38, -2) to (2, 2) in (x, z).

Coming from the lobby, the panel and handrail establish the car. Look low across to the controls with both thresholds in frame.

## Camera b

From (1.81, 2.55, -1.47) looking at (-1.03, 0.62, 0.62), vertical FOV 64 degrees. Zone from (-2, -2) to (-0.18, 2) in (x, z).

Look down past the controls toward the sealed shutter. Keep the red indicators and passenger visible.

## Paint notes

- Render at 2560x1440 with registered 1920x1080 depth.
- Keep the render and its depth map aligned. Preserve the floor outline, wall edges and furniture silhouettes.
- Show functional doors closed and keep their thresholds clear.
