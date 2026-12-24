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

- **Apply to training** writes `assets/training/combat.json` on the editor server. The preset is versioned with the project. Switching views follows the editor's auto-save preference.
- Press **F10** in the game to restart with the latest settings and room layout.
- **Save A** and **Save B** remember the full panel in this browser. Load either preset, apply it and press F10 to compare. **Reset defaults** also needs Apply and F10.
- The room editor controls the `training` room's cameras and enemy positions. The encounter takes the first N enemy entries in list order. Keep the `practice` spawn and leave the room disconnected from the campaign.
- Timing uses 60 ticks per second. Adjusting recovery scales the point where walking can resume. Retiming the double kick preserves the second contact within its active phase. Speed changes can cause foot sliding while experimenting.

**Attackers at once** (1 by default) sets how many enemy swipes can wind up together; the rest wait at 1.3 m. **Off-screen attacks** at 1 lets enemies outside the picture start swipes, as before D-225.

**Camera cuts** sets the default **Cut hold** (40 ticks) and **Cut margin** (1 m). While a hunting enemy is within 3.3 m, leaving a camera's zone waits for the hold before cutting, unless you go the margin past its edge first. A camera's own **Cuts while fighting** settings in the room editor override these defaults; **Default** clears them. The training room's cuts are the dashed amber lines between its four cameras' zones (D-224, D-276); `node scripts/tools/training_grid.mjs` repaints them after a camera or zone change.

Normal launches and release builds retain the gameplay defaults.

**Previous timing** recalls D-217 and **Current timing** restores the heavier D-218 attacks. Both change startup, recovery, hit-stop and follow-through while preserving encounter and movement settings. The follow-through slider controls the wait after hit-stop or a miss. Dodge timing is independent. Apply and press F10 after each switch. Saved presets retain their own values.

Select **Running kick** to set **Run-up** (12 ticks by default) and **Target range** (4 m). These apply independently of the two timing buttons. The grid marks one metre per square.

### Lazaret authoring

- In room properties, set Overhead services and Cleared room return (0 disables returns, maximum 24%). For containment, add a named inactive enemy at its landing point. Mark the vessel props and choose the subject and enemy. Add the editable release events once. Check the burst arrow, facing, timer and state before testing by inspection and shooting. Select any enemy to change its Health multiplier from 0.1× to 10×. Reset to 1× to inherit the Library value.
- Select a prop and choose Backdrop detailing. Save first. From the project root run `blender -b -P scripts/tools/lazaret.py -- observation` with the room suffix you need. Use these lighting guides and depth overlays under `temp/act` as references for generative AI. In Backdrops → Align, pair matching points in the generated image and greybox. Inspect the preview with the overlay before confirming the upload. Keep the gameplay depth pass aligned. Check both lighting states where applicable.
- Select each door and choose Transition. Pair up and down directions and check the destination spawn. For fitted intake hatches, run `blender -b --factory-startup -P scripts/tools/hatches.py` and review the leaf and frame under `temp/night/doors` before installing them together. Check the return face and match the opposite handle and hinges. Show a bolt only on the release side. Preserve approved custom leaves when restaging guides.
- In player event actions, Change armored outfit takes a folder under `assets/models/characters` with six parts sharing the hero rig. Leave it empty to restore the default. Prepare new models in Blender before selecting them.
- To offer both suits, set Alternate armor folder to `noor_field` in the armor offer on unlock and on reuse. Include a full.gltf for the preview. Set Only in original outfit on any cinematic that depicts the masked suit.
- On paired swings, put the handle on opposite sides in the two views. Enable push on the face without visible hinges.
- Upload or paste native 2560 Ã— 1440 colour plates. Keep depth and glass aligned to the same camera at 1920 Ã— 1080.

### Floor reflections

In the room inspector, expand **Reflections: floor** and enable **Reflect on visible floor**. Save to preview in a running debug game. The camera depth map restricts reflections to the floor. An uploaded floor mask overrides this setting for that camera. Strength zero disables the surface. Other surfaces such as desks still use their own masks.

The first four room lights cast shadows. Later lights add softer local illumination. The room shadow slider also controls the contact shadows of upright props.

### Linked containment tanks

In the room inspector, choose an occupied vessel and a named inactive landing enemy. Use **Link another vessel** for each additional pair. Set the landing positions and facing on the enemies. The arrows show the launch paths. **Add inspect and shoot release events** creates one shared timer. Linking or unlinking updates the standard multi-target triggers and spawn action. For custom events, check that the timer spawns every occupant and set the wide camera before the glass breaks at 1.02 seconds.

### Map and sound

Clear the selection in a room and expand **Map and sound**. Choose a foot surface and a looping source. Set its X/Z coordinates in room metres and adjust the near volume in dB. Place it at a visible source such as a rack, grille, pipe or pump. Leave it off for silence. Loose prop impacts follow the mesh material and weight.

Select puzzle conditions from the room's locked doors, event flags and key offers. Choose completion flags that remain set. A counter that increases on a failed attempt would clear the marker early. Each visited room shows one amber exclamation mark until all selected conditions hold. The inventory map reads the room spec directly. Left and right switch visited floors. Letters identify unexplored destinations, while numbers identify narrow visited rooms.

### Fit a swing door from a room painting

Select the door and choose **Fit from room painting** under **Door sequence**. Pick a camera with the complete door visible. Scroll the full-size image and mark each rectangle clockwise from its top left, following the prompts for the leaf, left jamb, right jamb and top bar. Review the composite before **Replace both paintings**. This saves both PNGs immediately. Check the hinge side and push direction in the fitter and save the room. Repeat from the opposite room with the hinge mirrored.

To rebuild the Tank Room and Hall pair from the editor directory, run `node --import tsx scripts/projectDoors.ts shared/relayDoor.json` with FFmpeg and ffprobe on PATH. The file records source corners in pixels. Recheck them after changing either camera or painting.

### Message tablets

Use **Add → Message tablet** in a room. Right-clicking an upward-facing desk surface places the tablet there. Otherwise move it into place and use **Drop onto the surface below**. Each new tablet has a unique mesh ID and a matching **Read tablet…** event. Use Add for each independent message.

Select the tablet and expand its read event. **What it shows** holds the full text, including any code. Wrap quoted passages in underscores to highlight them. **Tablet sender**, **Tablet subject** and **Tablet preview** fill the device screen in the game. Keep them short for readability. **Keep it in NOTES** stores the message under its subject and room. Leave the Preview model field blank to display the placed object.

The editor shows the base model. The game draws the screen from the event. An unconditional interaction supplies the placed display. Conditional messages appear when read, so locked clues are not exposed early. To show a tablet from another interaction use the **glass_phone** preview model on a read action.

### Quick light checks

Select the floor and adjust **In-game brightness**. Save while the debug game is running to see the result on the backdrop, props and character. Use 100% to return to the baked lighting. This display adjustment leaves Blender renders, depth, menus and door transitions unchanged.

### Fallen staff

In Library → Meshes use `staff_seated` against a wall or `staff_slumped` over a table. Place as a loose box at floor level with 76 kg mass. The Ragdoll toggle requires the flat staff rig exported by `scripts/tools/staff_poses.py`. The separate Body / flesh impact setting selects wet strikes and muffled landings. Set both on the mesh type to reuse them in every room.

### Washbay curtain

Place `pvc_strips` from the mesh library with the origin on the floor. Turn or scale the entire assembly to fit. Its default opening spans 2.64 m. Leave it non-blocking and fixed. The game animates each strip independently when the player or a standing enemy walks through. Preview the motion in Godot.
