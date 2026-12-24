# Ghost Relay backdrop painting

Choose and test the camera first using [Fixed cameras for survival horror](SURVIVAL_HORROR_CAMERAS.md). Once the view is approved, keep its projection fixed through painting and export.

## Before the first ImageGen call

1. Colour the scene in the editor as you build. Use plausible material colours with enough value contrast to read each plane. Give corners distinct shades of the same material. Keep bright diagnostic masks in review only, including red floor checks. Never send these to ImageGen.
2. Run `blender -b --factory-startup --python-exit-code 1 --python scripts/tools/backdrop_guides.py -- lt_subway` with the saved room ID. Inspect each image under `temp/guides/<room>/` against its current greybox. Append `--floor-check` for separate diagnostics. The subway script projects approximate painted landmarks into both views. Recheck their placement whenever the room changes.
3. Inventory the approved view before requesting another. For each fixture, record its physical face, count, text, orientation, state and visibility in the new camera. Project distinctive details into the guide from shared positions. Resolve conflicts before generating. Identify what the frame crops or hides.
4. Supply the target material guide first and approved painting second. Start the prompt with “Paint directly over image 1. Keep its exact frame, projected edges, floor contacts, face widths and openings. Use image 2 for the same physical set and lighting only.” Describe each colour, location and finish, then include the visibility inventory. Forbid added signs, props and openings in shared areas.
5. Check every shared detail against the inventory and overlay geometry before installation. Check the floor seam, upper edge, verticals and tile convergence on **both** faces of every corner. A matching silhouette alone can conceal a rotated wall. Fix missing guide information before retrying.

## Static scenery geometry

For each fixed camera, trace the player's reachable positions and poses within its activation area, including transitions. Model only the silhouettes that can realistically pass in front of the character. Paint the remaining static detail in ImageGen, including unreachable scenery. A foreground object can still occlude the player even when it is out of reach. Keep movement surfaces, collision and interactive elements as simple as gameplay allows (D-512).

## Interior design review

Plan the room for the people who worked there before the disaster. Trace an ordinary shift from the entrance to each workstation. Check door swings, storage access, equipment service aisles, seating, knee space and reach to controls. Orient seats toward their keyboards and screens. Account for adjacent spaces when drawing windows. Keep movable furniture in the live layer. Check both faces of each door against its transition, including reversed handles and release-side bolts.

## Golden rule

Use generative AI for every final painting. Blender supplies layout, lighting, clearance and depth guides. Resolve small registration errors in **Backdrops → Align** by pairing points on the generated image and greybox. Check the preview over the guide before confirming. Regenerate if correcting one edge would break another. Record upscaling in the art handoff. Align shifts the whole frame by the median landmark offset. Never bend straight lines to fit individual landmarks.

Before generating a door, inspect the connected room's view of the same doorway. Use it as a reference for leaf construction, glazing, grip height and hardware. Compare both views side by side afterward. Keep destination text appropriate to each side.

Preserve the greybox's **occlusion wherever a character or live object can be**. Keep the registered camera, room shell, openings, collision and depth maps. The visible surface can depart from the box. Give the scenery real depth with raised pillows, folds, rails, handles, shelves, dishes and recesses. Keep the reference's character and lighting.

## Find the usable space first

1. Use the current `room.json` floor and obstacle polygons. Allow room for the character's width. A gap too narrow for a body, such as the 12 cm behind the medbay beds, can support extra detail. Ignore movable furniture when deciding what permanently blocks a path. Reserve the actual pickup locations and check live props separately.
2. Check sightlines from every camera, including combat. Compare the original depth and the proposed surface along each ray. Where a character can stand between them the painting can hide a character in empty air or let a character appear over solid scenery. Check head height, feet, the far side of the prop, glass, and the foreground of the reverse view. A visible floor mask alone misses space behind objects.
3. Use `scripts/tools/clearance.py` from the Blender guide generator. `Clearance.headroom` estimates how high a detail on a blocked worktop can rise before a sightline crosses a walkable area. `audit` compares the evaluated scene to the runtime depth PNG and writes a per-camera overlay. Red indicates possible body centre overlap and orange indicates body edges. Inspect flagged regions, move details or add supporting geometry, then repeat. The 2 cm plan samples a 28 cm radius up to 2.15 m high. This is a review aid. It does not simulate limbs, moving objects, enemy sizes or every animation.
4. From the project root run `blender -b --factory-startup --python-exit-code 1 --python scripts/tools/lazaret.py -- medbay cafeteria kitchen` on an OptiX workstation. These three sets stage lighting guides and `cam_*_review.html` in `temp/act/lz_<room>/`. Review the overlays and in-game views before accepting. If a camera, collision polygon or prop moves, update the source scene and run the checks again.

Tables can have legs and recessed supports when characters and objects cannot enter the footprint. Check every fixed view, including combat. Each sightline into the greybox must meet a support, a panel, the tabletop or the floor within the footprint before it can reach playable space beyond the table. Repeat the check after any camera or layout change.

Use this rule together with the room's `assets/rooms/<room>/BACKDROP.md`. It takes precedence over conflicting art directions in older briefs.

## Camera and materials

- Render colour at **2560 × 1440**. Keep the 1920 × 1080 greybox, depth and glass guides registered by normalized screen coordinates. Existing 1080p paintings remain supported. Lock camera position, angle, focal length, horizon and perspective. Never crop, reframe, zoom, tilt or distort the lens.
- Trace the floor edges, walls, corners, ceiling and door openings exactly. Keep continuous walls continuous. Preserve foreground edges wherever a live actor or prop can pass behind them.
- Use flat approximations of the final material colours. Separate similar surfaces with shading and thin edges. Use the brief and setting references for illumination.
- Keep light-blue transparent forms transparent, including the view behind them. Preserve the glass layer and its registered mask. Keep emissive surfaces luminous.
- Keep walkable space clear. Use dimensional scenery in protected space. An apparent opening must never expose an area where the depth map would hide a character. Keep the registered outline where an actor can cross it.
- Leave out people, creatures, bodies, volumetric blood and all live meshes and pickups. The director approved one static body in the inaccessible Tank Hall booth behind the glass. If a placeholder conflicts with this rule, preserve its registered boundary and flag the conflict. Never silently remove, reshape or reinterpret it.

## Room continuity

Paint every camera of a room in one session. Consult `assets/source/rooms/<room>/reference.png` for the setting and mood. Establish original surface details, lighting and signage in the first view. Preserve them in every overlapping view. Keep the reference itself out of shipped assets. Target realistic PS3–PS4 detail with worn mechanisms, readable instruments, varied materials and believable signs of use. Default to industrial cyberpunk with muted teal and grey, cold fluorescent light, sickly highlights, deep shadows and clinical decay. Use short fictional facility labels only. Exclude real brands and logos.

Compare each new view with the preceding views. Track the same panel seams, floor pattern, wear, dents, grime and markings in room coordinates. Keep fixtures fixed and match color temperature and shadow direction across cuts.

## Delivery

1. Overlay each painting on its greybox at native resolution. Check the architectural edges, object outlines, openings and glass against the original depth and masks. Reject misaligned results.
2. Export one **2560 × 1440 PNG** per input beside its greybox. Preserve the camera ID, including combat views. For example, `cam_a.png` becomes `cam_a_paint.png` and `cam_fight.png` becomes `cam_fight_paint.png`.
3. Report ambiguous shapes by room, camera, object ID and screen location after the pass. Identify any views that still need art direction or alignment checks.
