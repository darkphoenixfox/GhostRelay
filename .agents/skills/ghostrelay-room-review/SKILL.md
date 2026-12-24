---
name: ghostrelay-room-review
description: Review and refine Ghost Relay fixed-camera rooms. Use for next-room walkthroughs, reference matching, lighting or camera passes, Blender rebuilds, gameplay verification and static before/after screenshots of every camera.
---

# Ghost Relay room review

Work from the GhostRelay root. A model without skill discovery can read this file directly. The commands use PowerShell and the repository's own tools. Follow AGENTS.md, CLAUDE.md and the latest docs/DECISIONS.md. Inspect branch, status and incoming references in temp/. Preserve concurrent edits. Read scripts/room_art/README.md, docs/SURVIVAL_HORROR_CAMERAS.md and docs/BACKDROP_PAINTING.md before an art pass. Use docs/ACT_I_CAMERA_REVIEW.md for prior framing decisions.

## Start with the existing room

- For “next room”, choose an unreviewed room, preferably adjacent on the map. Show every current in-game angle and a short critique for direction. When changes are already requested, continue through installation and verification. Respect any requested approval point, including camera A first.
- Read assets/rooms/<id>/{spec.json,room.json,BACKDROP.md}, assets/library.json and the matching scripts/room_art/profiles.json entry. Check each door from both rooms, spawn, zone, patrol, event, pickup, interactive prop, state variant and narrative clue. Identify the room's function, what interrupted it, what the player must notice and how they move through it.
- Capture the installed version **before modifying it**. Keep the original baseline through revisions. Use the actual spawn key from room.json. Import stale assets first. Use a fresh tag for each run. Keep power, spawn, inventory and scripted state consistent.

```powershell
$room = 'lz_east_b3'
$spawn = 'from_lz_security'
$review = '.agents/skills/ghostrelay-room-review/scripts/review.ps1'
powershell -ExecutionPolicy Bypass -File $review -Room $room -Spawn $spawn -Tag firstwalk -Power 1
```

Omit -Power for default state. Set GODOT_BIN to the Godot console executable on another machine. The helper calls scripts/tools/room_review.gd with a graphics device and writes temp/room-art/<room>-<tag>/. It freezes simulation for posed shots. Inspect review.json and each image. If no real baseline exists, say so and identify any archived substitute. Never use an intermediate revision as the original.

## Design one believable place

1. Compare the supplied reference and a reviewed neighbour at gameplay scale. Prioritize silhouette, space, furniture function, camera height, light direction and focal hierarchy. Treat a percentage target as artistic guidance. A texture variation is cheaper than changing the identity of a prop. Challenge conflicts with gameplay or the map.
2. Give the room a distinct incident or landmark. Place localized damage, footprints, spills or debris with a plausible source and direction. Keep quieter surfaces. Reuse the building's finishes and door family. Preserve special doors and puzzles. Add a central obstacle when it creates a meaningful route and leaves combat space. Avoid copying another room's signature prop by default.
3. Compose an establishing view, threat reveal and occasional close-up where useful. Check both directions of travel, corners, zone seams and combat holds. Keep characters readable against the floor and away from foreground walls. Use the RE references in temp/re if present for visual principles.
4. Motivate light with actual fixtures. Synchronize editor lights and Blender, use low sky fill for readability and inspect characters under each source. Check clipping, bloom and floor roughness. Reserve strong reflections for wet areas. Anchor reusable emitters at the visible fault. East B3 is an example of a pipe leak with a local runoff mask. The earlier lz_corridor demonstrates portable lighting.
5. Keep permanent layout, collision, cameras, lights and gameplay in the editor source. Save via the editor or editor/server/src/store.ts and reload. Keep renderer detail in the shared art library or room module. Preserve a matching depth silhouette for cover. Use generative art for final detailing according to the project guide. Keep sources reproducible outside temp/. Never bake moving actors, collectibles or interactive state changes into permanent paint. Generate straight-on door leaves and frames from the same geometry. Check transitions, video and alternate states under the new light.

## Rebuild approved changes

Use background Blender and share preview screenshots as work progresses. Refresh guides for changed geometry or cameras after saving. Set BLENDER if needed. Use unique job names. Inspect compile.log, manifest warnings and images under temp/room-art/<room>/<job>/. Resolve errors before continuing. Keep source inputs stable through installation. A changed fingerprint requires a rebuild.

```powershell
$blender = if ($env:BLENDER) { $env:BLENDER } else { 'C:/dev/Blender/blender.exe' }
& $blender -b --factory-startup --python-exit-code 1 --python scripts/tools/build_room.py -- "assets/rooms/$room" --renders-only
python scripts/room_art/batch.py --job survey01 $room
# Inspect every preview before finals
$job = 'final01'
python scripts/room_art/batch.py --job $job --final $room
if ($LASTEXITCODE) { throw 'Final render failed' }
Push-Location editor
try {
    node --import tsx server/src/installArt.ts $room $job
    if ($LASTEXITCODE) { throw 'Installation failed' }
} finally { Pop-Location }
python scripts/tools/room_env.py $room --force
powershell -ExecutionPolicy Bypass -File scripts/test.ps1
powershell -ExecutionPolicy Bypass -File $review -Room $room -Spawn $spawn -Tag finished01 -Baseline firstwalk -Power 1
```

For a single-camera preview use the compiler's --camera option from scripts/room_art/README.md. Install the complete set together. For editor changes run the editor tests, typecheck, build and end-to-end checks from CLAUDE.md. Document nontrivial decisions and the room's rebuild steps.

## Check play and deliver

- Review every pair. The helper samples static walkable points every 25 cm with 28 cm clearance and tests depth at 0.95, 1.30 and 1.62 m. Investigate hidden, cropped and zero-sample views. A pass cannot prove full-body visibility, connectivity or interaction reach. Check spawns, door approaches, pickup prompts, blockers, enemy movement and camera cuts separately. Verify reflections, particles, alternate lighting and gameplay state in motion where relevant.
- For an interactive test use the director's loadout and chosen room. Keep other requested items in the same give argument. Avoid granting puzzle items when testing their absence unless the director explicitly wants that loadout.

```powershell
.\scripts\run.ps1 --gr-play --gr-gun --gr-ammo=30 --gr-armor "--gr-give=shotgun,data_core,blodex,blodex" "--gr-room=$room" "--gr-spawn=$spawn"
```

- Show **static side-by-side in-game shots for every camera** with before left, after right. Embed compare-<id>.jpg using absolute paths. Show added or removed views individually. Call out unmatched positions, unfinished checks, visible shortcomings and test failures. Distinguish Blender previews, installed art and live gameplay. Leave the director in control of the next room.

