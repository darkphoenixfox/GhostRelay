# Lowtide subway

Camera A establishes the station. No aircraft. Preserve the Lazaret stairs, Orison poster, suspended services, paired vending machines and wet skyline. ImageGen colour export uses FFmpeg Lanczos at 2560 x 1440, with the original 1920 x 1080 camera and depth. Both paintings are installed. Both use the shared tile guides and show seven kiosk rows and six CCTV monitors. Individual grout lines vary slightly.

## Material guides

Run the Blender command in docs/BACKDROP_PAINTING.md for lt_subway. Both views share 150 mm wall and kiosk tiles, 450 mm floor tiles and 4 mm joints. The 1040 mm counter has six full rows plus a cut top row. Grout follows the bevel and hides with cutaway walls. These meshes exist only in the guide scene.

## Camera B paint brief

Use the saved material guide and A together as described in docs/BACKDROP_PAINTING.md.

- Charcoal floor is wet stone with muted cyan and amber reflections. Keep the narrow return of the booth and the shallow front seam. The two planes meet at 90 degrees in plan. Follow the projected grout lines around the corner.
- Petrol green is glazed tile. Preserve the pipe and torn pale paper. No map. Keep both electrical boxes at left, the bronze rail, amber vertical 大東亜機 sign and only the cropped underside of the Station Road light overhead.
- Warm steel gates have cyan readers. Nearest to farthest show red X, red X, green arrow. The first two have fingerprint graphics and the last has contactless.
- The right crop shows the left ticket bay. Keep the worn metal lip, hazard stripe, partly lowered shutter, six cyan monitors in two rows of three and ivory mug with handle left. The terminal is outside frame. Preserve the fascia lettering only where visible.
- Guide props are approximate, for projection only. Never export them into collision or depth.

## Painted occlusion

The editor camera preview, greybox export and Blender depth bake use `editor/shared/subwayGates.json`. Its points are horizontal pixel, vertical pixel from top and optical depth in metres on the 1920 × 1080 camera plane. Groups map the faces to their preview materials. Both views cover gates and kiosk. A also covers the parapet and vending machines. Orbit and top views retain the editable geometry and shared collision.

The standard Blender build applies these corrections to depth automatically. For a depth-only refresh run `blender -b --factory-startup --python-exit-code 1 --python scripts/tools/subway_gates.py` from the repository root and reimport in Godot. A change to camera pose or registered geometry invalidates the correction for that view. Recheck landmarks when changing a painting. The Blender source greybox remains the modelling reference.
