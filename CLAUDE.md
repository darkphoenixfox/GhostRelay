# CLAUDE.md: working rules for GHOST RELAY

GHOST RELAY is a standalone single-player cyberpunk action game with fixed cameras and connected rooms (D-021, D-213). Develop the design editor and gameplay mechanics in parallel. Prioritise gameplay feel. Body transfer is undecided and story work is deferred.

Review rooms as an interior designer first. Use generative AI for every final backdrop at realistic PS3–PS4 fidelity. Blender provides props, layout, lighting and depth guides. Follow `docs/BACKDROP_PAINTING.md`.

## Before you do anything
1. Read `docs/DECISIONS.md`. It is the source of truth for every past decision.
2. Read the relevant parts of `docs/GDD.md`.
3. Check `git log --oneline -20`.

## Roles
- **The user is the Game Director.** They make the final call on design, art, scope and names. Bring them proposals.
- **Codex is lead developer.** Make technical decisions independently within the agreed scope. Work on a feature branch off `main`. When the work is merged and cleaned up, `main` is the only branch left, here and on GitHub (director, 2026-12-16).

## Hard rules
- For room paintings, follow the [Backdrop Painting Golden Rule](docs/BACKDROP_PAINTING.md) and the room's `BACKDROP.md`.
- **No Godot editor workflows** (D-002). Everything is text and command line: scenes in code, `project.godot` hand-edited, and no `class_name` (use `extends "res://..."` or `preload`).
- **Keep both simulations pure and deterministic** (D-005).
  - The active simulation is `game/rooms/room_sim.gd`. Keep it independent of nodes and rendering, with seeded randomness and fixed 60 Hz ticks. The original street simulation in `game/sim/` has no nodes, no engine randomness (only its seeded `rng`) and no trig.
  - Input reaches it only as one `Buttons` bitmask per player per tick.
  - The view only reads it.
- **All visible text goes through `tr("KEY")`** (D-006). Add each key to `core/locale/strings.csv`; the tests fail if one is missing.
- **Original content only.** The genre can follow the arcade classics, but never copy their names, characters, art, music or levels. Record every asset's source and license in `assets/CREDITS.md`.
- **Log decisions.** Every non-trivial technical or design choice gets a `D-xxx` entry in `docs/DECISIONS.md`. The log is append-only: supersede old entries, never edit them.

## Combat and training

- Read [melee routes and timing](docs/GDD.md#melee-routes) and D-215 through D-223. Keep default timings in `game/rooms/room_sim.gd`, the Combat panel in `editor/shared/combat.ts` and the GDD table in sync. The actor view follows the simulation's clip position, including the contact hold. Check both running kick windows when changing startup.
- Only debug launches with both `--gr-room=training` and `--gr-training` load `assets/training/combat.json`. Use [Apply and F10](editor/README.md#combat-training) for tuning and room layout changes. Restart for script or shader changes. Check the saved training preset before comparing defaults.
- Preserve the disconnected training room's `practice` spawn and the camera alignment with the painted grid and depth. In `game/view/shaders/backdrop.gdshader`, packed depth is axial distance. Keep camera ray reconstruction confined to reflections (D-223).

## Commands
```powershell
scripts\training.ps1                  # Combat panel settings, debug only. F10 reloads the encounter (D-215)
scripts\test.ps1                      # import + headless tests (must pass before commit)
scripts\run.ps1 [--gr-god] [--gr-wave=N] [--seed=N]
scripts\build_mac.ps1                 # Intel Mac tester ZIP, requires Python 3.9+ and the Godot macOS export template on Windows
scripts\build_pc.ps1                  # the Windows build: builds\windows\GhostRelay.exe + .pck, and builds\GhostRelay-windows-<yyyyMMdd-HHmm>.zip for testers (D-170, D-354)
scripts\deploy_web.ps1                # browser build to the NAS: https://ghost.phoenixfox.net/ (public, D-151) and https://web.phoenixfox.net/ghostrelay/ (LAN/Tailscale, D-146)
cd editor; npm run dev                # the design editor (D-058) at http://localhost:5173, no sign-in on this PC
cd editor; npm test; npm run build; node tests/e2e.mjs   # editor checks: schema/room.json parity, auth; headless browser incl. depth parity with Blender
```
```sh
scripts/dev_run.sh --gr-play --gr-bot --screenshot=<dir> --screenshot-delay=<frames>   # automated test runs
godot --headless --path . --script res://tools/balance.gd                              # bot plays stage 1, several seeds
godot --path . --script res://tools/closeup.gd -- --out=<dir> [--hold=aim+left] [--ticks=N] [--views=right,left,top,under,front,back,wide] [--dist=0.5] [--floor]   # close-ups of your character: the hands on the gun, a pose at a tick (D-365)
blender --background --python scripts/tools/build_room.py -- assets/rooms/<id>   # build a room from its spec.json (D-021)
blender --background --python scripts/tools/build_room.py -- assets/rooms/<id> --json-only   # room.json only, no re-render (D-033)
blender --background --python scripts/tools/build_room.py -- assets/rooms/<id> --glass-only  # glass mask + behind-depth only (D-042)
python scripts/tools/room_psd.py paint   # edited room PSDs -> painted backgrounds (run.ps1 does this, D-032) and their glass layer -> glass mask (D-042)
python scripts/tools/room_env.py [room] [--force]   # each room's fake environment map from its camera paintings (run.ps1 does this, D-160)
blender --background --python scripts/tools/make_anims.py -- assets/models/characters/kunoichi/full.gltf assets/models/anims/fighter.glb [sheet_dir]   # rebuild the moves (D-015)
```
- `dev_run.sh` is silent, never takes focus and opens on the monitor that isn't the main one.
- `--screenshot-delay` counts frames.
- `--gr-pixel` brings back the chunky-pixel look (HD is the default, D-014).
- `--gr-pos=x,z`: puts her at that spot in the room (with `--gr-room`, `--gr-spawn`), for screenshots.
- `--gr-armor` / `--gr-bare`: start with or without her armor (D-121). A normal start is without; `--gr-room` starts with.
- In the browser build the flags go in the address: `?gr-play&gr-room=lz_hall&gr-god` (D-150).
- `--gr-off=shadows,mirrors,catcher,glass,particles`: switches parts of the picture off (D-150). `--screenshot-seq=N[,from]`: saves N frames in a row.
- `--gr-fx=fire@x,y,z[@nx,ny,nz];smoke@...`: places particle emitters for a test run, facing up unless a normal is given (D-202).
- `--gr-emptied`: the room's containers start open and empty (D-149).
- `--gr-flags=a,b`: start with those mechanics flags set (D-124).
- `--gr-beaten=the_one`: those training programs already beaten, so the ones that wait for them are offered (D-347).
- `--gr-gun` / `--gr-ammo=N`: start with the handgun in hand, and N spare rounds (D-141).
- `--gr-shotgun` / `--gr-ammo=N` starts with the shotgun and N spare slugs. Use `--shotgun` with the close-up tool.
- `--press=back` opens the settings menu.
- `--gr-focus`: holds the perfect dodge's focus on: slow time, slower enemies, afterimages (D-243).
- `--gr-hp=N`: starts her with N life points (25 or less shows the injured look, D-112).
- `--gr-aa=<mode>`: the antialiasing for this run: off, fxaa, smaa, msaa2, msaa4 (the default), msaa8, msaa4_smaa (D-342).
- `--gr-input`: shows what the game reads from the pad and keys (held buttons, raw pad buttons, walk/run, and which camera's directions the stick follows, D-099).
- `--gr-room=<id>` / `--gr-spawn=<id>` select a room and spawn. A normal new game finds the room with the `start` spawn.
- `--gr-street`: the old side-scrolling beat 'em up slice (D-001 to D-020), kept for its combat.
- `--gr-sprite`: the sprite look on test (D-016): low-res pixels, toon shading, ink outline, poses held at 15 fps.
- `--gr-boxes`: the box placeholder rig for the player instead of the kunoichi (D-015).
- `--window-size=1280x800` checks the Steam Deck shape.

**Dev flags**
- `--gr-play`: skip the title. Test runs (`--press`, `--screenshot`) skip it too, unless `--gr-title` (D-209).
- `--gr-wave=N`: start at camera lock N.
- `--gr-bot`: the autopilot plays.
- `--gr-god`: players take no damage. In the rooms a blow still staggers her (D-109).
- `--seed=N`
- `--press=start,attack,hold:right:1.5` (`keep:aim` holds a button to the end of the run)
  - Button names include `quick_u` / `quick_l` / `quick_r` / `quick_d` (the D-pad, D-346), `block`, `evade`, `aim` and `run` (L1, R1, L2, R2 by default, D-351). `--press` holds logical buttons, so it ignores the player's pad layout.
- **F10** in the rooms (debug builds): the room again as it was when she last came in, enemies and items too (D-137).
- **F5** in the rooms (debug builds): every door of the room opens, whatever its lock, key, code or events ask for (D-309).
- **F2** in rooms (debug builds) freezes or resumes all enemies, including mid-attack and mid-flight. Persists through F10.
- **F3** in rooms (debug builds) toggles infinite life for visible enemies, including during ground attacks. Persists through F10.
- **F4** / **F6** in the rooms (debug builds): no damage / infinite ammo for the gun in hand, each on and off, shown top right. They outlast F10 (D-302).
- **F7** anywhere (desktop): report an issue, a screenshot to mark up and a description, saved as a zip in `reports/` next to the game (D-283, D-285).

## Rooms are data (D-152)
- Nothing about one room or one item goes in code. Item, mesh and enemy types, cinematics and panels are in `assets/library.json`; what happens is events (WHEN / IF / DO) in the room's `spec.json` or the Library. Both are edited in the design editor.
- A new *kind* of trigger, condition or action is added in two places: `game/rooms/room_sim.gd` (`_when`, `_ok`, `_do`) and `editor/shared/events.ts`. The editor's tests check that the two agree.
- The desktop game comes first; the browser build is secondary (director, 2026-12-14).

## Gotchas
- A Control that anchors itself in `_ready()` must call `set_anchors_and_offsets_preset()`.
- Blink UI with `modulate.a`, never `visible`, so layouts don't jump.
- Use `CPUParticles3D`, not `GPUParticles3D`, inside the world SubViewport.
- Billboard materials ignore node scale unless `billboard_keep_scale = true`.
- Sim events are cleared at the start of each `step()`. Anything that happens outside `step()` must update the view directly.

## Commit and push
- The repo is public on GitHub. Run the tests before every commit.
- Binary assets go through Git LFS (`.gitattributes`).
