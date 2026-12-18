# GHOST RELAY design editor

A web editor for the game's rooms (D-058). It does two things:
- **The world map:** where the rooms are, how their doors link them, and each room's floor shape (drag corners and walls, D-060).
- **Each room in 3D:** floor, walls, boxes and cylinders, doors, cameras, lights, spawns, enemy spawns (with patrol areas and respawn), items, 3D meshes, event areas, 3D models and see-through areas.

- **The Library** (D-152): item types, 3D mesh types and their states, enemy types, cinematics, puzzle panels, and the game's global events (`assets/library.json`).
- **Events** (D-152): what happens in a room is a list of WHEN a trigger, IF conditions, DO actions. Select a thing to see and add its events; with nothing selected the room's whole list shows. Doors and 3D meshes have buttons that write the usual ones (lock with code, lock with a key item, holds an item, shows a text). The tables of triggers, conditions and actions are in `shared/events.ts`; the game's side is `game/rooms/room_sim.gd`.

It saves the files the game reads (`assets/rooms/<id>/spec.json` and the derived `room.json`). A room saved in an older structure is converted when it is read (`shared/migrate.ts`; `npx tsx tools/migrate_rooms.ts` saves every room again). It renders each camera's greybox, depth and glass images in the browser, takes paintings as uploads, and syncs with the GitHub repo.

## On this PC

```powershell
cd editor
npm install          # once
npm run dev          # server :8090 + page :5173; open http://localhost:5173
```

- Nobody signs in on this PC: a request straight from this machine is trusted.
- The editor works on this checkout, so its changes are ordinary working-copy changes. Commit them with git, or with the editor's **Commit & push** button.

## Checks

```powershell
npm test             # schema, room.json = build_room.py's, sessions, file store
npm run build        # the browser check uses the built page
node tests/e2e.mjs   # headless Chromium on a scratch copy: map, edit, save, export, depth parity with Blender
```

## On the NAS (web.phoenixfox.net)

- The server runs from a clone of the repo: `npm start` after `npm run build`, with `BASE=/gr-editor/` for both.
- Behind the NAS web server it needs these environment variables:

| Variable | What it is |
|---|---|
| `DATA_ROOT` | The clone, which has push access through a deploy key |
| `GOOGLE_CLIENT_ID` | The OAuth web client ID |
| `EDITOR_ALLOWED_EMAILS` | Who may sign in, comma-separated |
| `SESSION_SECRET` | A long random string |
| `COOKIE_SECURE` | `1` |
| `BASE` | `/gr-editor/` |

- Secrets live in the Portainer stack's environment, never in the repo.

## Files

| File | What it holds |
|---|---|
| `shared/schema.ts` | The room format, its checks, `room.json` derivation, footprints |
| `server/src/` | `index.ts` (routes, static page), `auth.ts` (Google sign-in, sessions), `store.ts` (files: atomic writes, backups in `editor-backup/`), `git.ts` (pull, commit and push of `assets/rooms` and `assets/models/{props,items}` only) |
| `client/src/` | `ui.tsx` (the controls: sections, sliders, drag fields, D-061), `WorldMap.tsx`, `room/RoomEditor.tsx` (toolbar, outliner, undo), `room/Viewport.tsx` (three.js views and gizmos), `room/Inspector.tsx`, `room/scene.ts` (the room in three.js), `room/exportBackdrops.ts` (greybox, depth, glass) |

## Combat training

Open **Combat** in the header. Run `scripts\training.ps1` from the project root on the same checkout as the editor server. The game starts armoured with one opponent by default. Choose zero for movement practice or up to three to practise fighting a group. **No damage** keeps the stagger reaction.

- **Apply to training** writes `temp/combat.json` on the editor server. Git ignores this file. Switching views follows the editor's auto-save preference.
- Press **F10** in the game to restart with the latest settings and room layout.
- **Save A** and **Save B** remember the full panel in this browser. Load either preset, apply it and press F10 to compare. **Reset defaults** also needs Apply and F10.
- The room editor controls the `training` room's cameras and enemy positions. The encounter takes the first N enemy entries in list order. Keep the `practice` spawn and leave the room disconnected from the campaign.
- Timing uses 60 ticks per second. Adjusting recovery scales the point where walking can resume. Retiming the double kick preserves the second contact within its active phase. Speed changes can cause foot sliding while experimenting.

**Attackers at once** (1 by default) sets how many enemy swipes can wind up together; the rest wait at 1.3 m. **Off-screen attacks** at 1 lets enemies outside the picture start swipes, as before D-225.

**Camera cuts** sets the default **Cut hold** (40 ticks) and **Cut margin** (1 m). While a hunting enemy is within 3.3 m, leaving a camera's zone waits for the hold before cutting, unless you go the margin past its edge first. A camera's own **Cuts while fighting** settings in the room editor override these defaults; **Default** clears them. The training room's cuts are the dashed amber lines between its four cameras' zones (D-224, D-276); `node scripts/tools/training_grid.mjs` repaints them after a camera or zone change.

Normal launches and release builds retain the gameplay defaults.

**Previous timing** recalls D-217 and **Current timing** restores the heavier D-218 attacks. Both change startup, recovery, hit-stop and follow-through while preserving encounter and movement settings. The follow-through slider controls the wait after hit-stop or a miss. Dodge timing is independent. Apply and press F10 after each switch. Saved presets retain their own values.

Select **Running kick** to set **Run-up** (12 ticks by default) and **Target range** (4 m). These apply independently of the two timing buttons. The grid marks one metre per square.
