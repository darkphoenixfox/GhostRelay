# B4 north corridor (`lz_north_b4`)

Act I, The Lazaret. Compiled facility pass, pending director review.

**In play**  Links the clinical corridor, stairwell, pharmacy and eastern service route.

## The room

Red light runs along a low conduit above scuffed linoleum. Recessed fire doors interrupt the wall panels. The sealed coolant and shaft accesses have worn warning stripes.

The floor spans 20.63 m east to west and 3.2 m north to south. The walls are 3 m high. North is negative z. Coordinates are in metres.

### Exits

- **B4 east corridor** at (-8.715, 1.325)
- **B4 stairwell** at (-6.315, -1.325)
- **B4 east service corridor** at (8.715, 1.325)
- **Pharmacy store** at (3.5, 1.325) (initially locked)

Leave enemies and pickups out of the painting. The game also draws `cardboard_box`.

## Camera a

From (-2.307, 2.78, -0.82) looking at (-7.655, 0.045, 0.367), field of view 45.9 degrees vertical. Render colour at 2560x1440 against the registered 1920x1080 depth grid.

Keep the stairwell and clinical corridor approaches distinct at the west end.

In view, nearest first

- B4 stairwell door (right, 4.4 m)
- B4 east corridor door (center, 7.0 m)
- sealed coolant access (center, 8.2 m)

## Camera b

From (4.65, 1.35, 0.78) looking at (-1.617, 0.73, -0.37), field of view 44 degrees vertical. Render colour at 2560x1440 against the registered 1920x1080 depth grid.

Let the sealed shaft panels contrast with the working junctions at either end.

## Camera d

From (-1.092, 2.78, -0.38) looking at (6.002, 0.08, 0.341), field of view 46.7 degrees vertical. Render colour at 2560x1440 against the registered 1920x1080 depth grid.

Show the pharmacy threshold clear of the trolley and the turn into the service corridor beyond it.

In view, nearest first

- conduit (left, 1.5 m)
- Pharmacy store door (right, 5.3 m)
- trolley (center, 7.3 m)
- B4 east service corridor door (center, 10.1 m)

## Paint notes

- Keep the render and its depth map aligned. Preserve the floor outline, wall edges and furniture silhouettes.
- Show functional doors closed and keep their thresholds clear.

## Act I visual target

[ImageGen study for camera d](../../../scripts/room_art/library/inset_study_north_b4.png)

North B4. Long narrow low hospital corridor. Recessed quarantine doors. Red emergency lamps above conduit, cool end lights. A small abandoned medical trolley against one wall, vials and bloody dressing on floor, industrial hazard stripes at sealed coolant doors. Tense visibility, no barricades.

Frame the trolley under the cold light and keep the red lamps off the door heads. The discarded gauze leads back toward Pharmacy.

Rebuild with the [room art compiler](../../../scripts/room_art/README.md). The editor owns camera framing and lighting. The service_routes module adds fixed detail.

## Geometry and dressing

Camera D looks down the ward at the directory. The dropped tray and gauze run back from the trolley toward Pharmacy. Keep the trauma pickup visible beside the trolley. Rebuild with the service_routes module through the room art compiler. Regenerate projection guides after camera edits.
