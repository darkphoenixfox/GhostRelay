# Ghost Relay backdrop painting

## Golden rule

Preserve the greybox's **occlusion wherever a character or live object can be**. Keep the registered camera, room shell, openings, collision and depth maps. The visible surface can depart from the box. Give the scenery real depth with raised pillows, folds, rails, handles, shelves, dishes and recesses. Keep the reference's character and lighting.

## Find the usable space first

1. Use the current `room.json` floor and obstacle polygons. Allow room for the character's width. A gap too narrow for a body, such as the 12 cm behind the medbay beds, can support extra detail. Ignore movable furniture when deciding what permanently blocks a path. Reserve the actual pickup locations and check live props separately.
2. Check sightlines from every camera, including combat. Compare the original depth and the proposed surface along each ray. Where a character can stand between them the painting can hide a character in empty air or let a character appear over solid scenery. Check head height, feet, the far side of the prop, glass, and the foreground of the reverse view. A visible floor mask alone misses space behind objects.
3. Use `scripts/tools/clearance.py` from the Blender painter. `Clearance.headroom` estimates how high a detail on a blocked worktop can rise before a sightline crosses a walkable area. `audit` compares the evaluated scene to the runtime depth PNG and writes a per-camera overlay. Red indicates possible body centre overlap and orange indicates body edges. Inspect flagged regions, move details or add supporting geometry, then repeat. The 2 cm plan samples a 28 cm radius up to 2.15 m high. This is a review aid. It does not simulate limbs, moving objects, enemy sizes or every animation.
4. From the project root run `blender -b --factory-startup --python-exit-code 1 --python scripts/tools/lazaret.py -- medbay cafeteria kitchen` on an OptiX workstation. These three sets stage paintings and `cam_*_review.html` in `temp/act/lz_<room>/`. Review the overlays and in-game views before accepting. If a camera, collision polygon or prop moves, update the source scene and run the checks again.

Tables can have legs and recessed supports when characters and objects cannot enter the footprint. Check every fixed view, including combat. Each sightline into the greybox must meet a support, a panel, the tabletop or the floor within the footprint before it can reach playable space beyond the table. Repeat the check after any camera or layout change.

Use this rule together with the room's `assets/rooms/<room>/BACKDROP.md`. It takes precedence over conflicting art directions in older briefs.

## Camera and materials

- Work at **1920 × 1080**. Lock camera position, angle, focal length, horizon and perspective. Never crop, reframe, zoom, tilt or distort the lens.
- Trace the floor edges, walls, corners, ceiling and door openings exactly. Keep continuous walls continuous. Preserve foreground edges wherever a live actor or prop can pass behind them.
- Use distinct flat colors as object IDs. Replace them completely with the specified materials and lighting. Remove all placeholder color spill. Use the brief and setting references for illumination.
- Keep light-blue transparent forms transparent, including the view behind them. Preserve the glass layer and its registered mask. Keep emissive surfaces luminous.
- Keep walkable space clear. Use dimensional scenery in protected space. An apparent opening must never expose an area where the depth map would hide a character. Keep the registered outline where an actor can cross it.
- Leave out people, creatures, bodies, volumetric blood and all live meshes and pickups. If a placeholder conflicts with this rule, preserve its registered boundary and flag the conflict. Never silently remove, reshape or reinterpret it.

## Room continuity

Paint every camera of a room in one session. Consult `assets/source/rooms/<room>/reference.png` for the setting and mood. Invent original surface details, lighting and signage within the locked geometry. Keep the reference itself out of shipped assets. Without a style reference, use semi-realistic late-1990s pre-rendered CG with muted teal and grey, cold fluorescent light, sickly highlights, deep shadows and clinical decay. Use short fictional facility labels only. Exclude real brands and logos.

Compare each new view with the preceding views. Track the same panel seams, floor pattern, wear, dents, grime and markings in room coordinates. Keep fixtures fixed and match color temperature and shadow direction across cuts.

## Delivery

1. Overlay each painting on its greybox at native resolution. Check the architectural edges, object outlines, openings and glass against the original depth and masks. Reject misaligned results.
2. Export one **1920 × 1080 PNG** per input beside its greybox. Preserve the camera ID, including combat views. For example, `cam_a.png` becomes `cam_a_paint.png` and `cam_fight.png` becomes `cam_fight_paint.png`.
3. Report ambiguous shapes by room, camera, object ID and screen location after the pass. Identify any views that still need art direction or alignment checks.
