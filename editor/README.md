# GHOST RELAY design editor

A web editor for the game's rooms (D-058). It does two things:
- **The world map:** where the rooms are, how their doors link them, and each room's floor shape (drag corners and walls, D-060).
- **Each room in 3D:** floor, walls, boxes and cylinders, doors, cameras, lights, spawns, enemies, enemy areas, items, 3D models and see-through areas.

It saves the files the game reads (`assets/rooms/<id>/spec.json` and the derived `room.json`). It renders each camera's greybox, depth and glass images in the browser, takes paintings as uploads, and syncs with the GitHub repo.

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
