# GHOST RELAY: decisions log

Append-only. To change a decision, add a new entry that supersedes the old one.

## D-001: A standalone product (director, 2026-12-11)
GHOST RELAY started as "a 5th game" for PinGames. The director made it a separate product instead:
- It lives in its own folder (`dev\GhostRelay`) and its own repo.
- It reuses what PinGames taught us, and copies code and assets from it. Nothing is linked.
- It is not a pinball-cabinet game. The PinGames cabinet rules don't apply: no 2+1 buttons, no DMD or backglass, no portrait TABLE. It plays on one landscape screen with keyboards and gamepads.

## D-002: No editor workflows (carried from PinGames D-004)
Everything is text and command line.
- `project.godot` and `main.tscn` are hand-written. Scenes and input actions are built in code.
- No `class_name`: scripts extend or preload by path.

## D-003: The premise and the working title (director)
Human minds are loaded into cyborg bodies. Dying relays your mind into a new body, and that transfer is part of the roguelite loop. Working title: **GHOST RELAY**, chosen by the director from Claude's proposals. It still needs a name check before release.

## D-004: Input
`core/player_input.gd` (the `PlayerInput` autoload):
- It builds the actions `p1_*` and `p2_*` in code: up, down, left, right, attack, jump, special, start, plus a shared `back`.
- It turns them into the sim's bitmask (`game/sim/buttons.gd`).
- Keyboard: WASD to move, J attack, K jump, L special, Enter start, Esc back. Arrows, Z, X and C also work.
- Pads are mapped by button position: left = attack, bottom = jump, top = special.
- Slice 1 gives player 1 the keyboard and every pad. Slice 2 assigns a device to each player.

## D-005: A deterministic sim, ready for online co-op later
`game/sim/` is pure logic.
- It steps at a fixed 60 Hz and takes one input bitmask per player per tick.
- Its only randomness is a seeded `rng`. It uses no trig and no nodes.
- It leaves an `events` list for the view.
- `state_hash()` fingerprints the whole state. A test checks that the same seed and inputs give the same hash after 3,000 ticks.

This is the PinGames sim/view split, kept strict so lockstep or rollback netplay can be built on it later (D-007). An autopilot (`game/sim/bot.gd`) plays the title's demo, the tests and `--gr-bot`. It reads only the state and the tick.

Cross-platform netplay may later need fixed-point maths in place of floats; decide that in the online slice.

## D-006: All visible text through `tr()`
Keys live in `core/locale/strings.csv`, which is loaded at runtime (from PinGames). The tests fail when a `tr("KEY")` has no row.

## D-007: Platforms and co-op (director)
- Platforms: Windows, Android, Steam Deck and Mac/Linux.
- Co-op: local first, with online added later on the deterministic sim (D-005).
- Android needs simple shaders. PinGames D-842 showed a combined shader breaking on an Adreno GPU.

## D-008: Art direction (director: 3D + pixel shader)
- **Rigs:** fighters are low-poly 3D rigs of parts on joints (`game/view/rig.gd`), animated in code. Poses are text (`game/view/poses.gd`) and are blended per frame. Walk cycles step at 8 frames a second, like sprite frames.
- **Pixel look:**
  - The 3D world renders into a SubViewport about 270 pixels tall.
  - The scale up to the window is a whole number, with no filtering.
  - Materials use toon shading, and the neon glows.
  - The street is wet: puddles are glassy, and screen-space reflections are on under Forward+.
  - The HUD is drawn sharp on top.
- **Camera:** a perspective camera at a high three-quarter angle. Its field of view across the width shows exactly `Sim.HALF_W` either side at the middle of the fighting strip, so the sim and the screen agree on where the edges are. Taller screens (16:10) show more of the buildings.
- **Slice 1 is all placeholder:**
  - fighters are boxes: the player in steel with a cyan visor, punks in purple with magenta mohawks
  - buildings are procedural facades with lit windows, shop fronts and neon signs
  - street lamps are real lights
- Final models come in slice 5.

## D-009: Dev runs save nothing
Slice 1 writes nothing to `user://`. When saving arrives, dev and scripted runs must not save.

`core/dev.gd` takes these flags:
- `--press`
- `--screenshot` / `--screenshot-delay` (in frames)
- `--window-size`
- `--dev-screen` / `--dev-offscreen`

`scripts/dev_run.sh` opens the window on the monitor that isn't the main one, without focus and silent.

## D-010: Slice 1 combat: "one street, one fist"
**Depth:** belt-scroll depth in the style of the classic arcade brawlers (director). The street has a depth band 3 m deep, and a hit must be within 0.35 m of depth.

**Player (100 HP):**
- **Jab chain:** jab, jab, hook.
  - The chain only carries on while each hit connects. A jab that whiffs starts again from the first jab.
  - A press during an attack is buffered. After a connected hit there is a 16-tick window to carry the chain on.
  - The hook knocks down.
- **Jump:** carries its run-up. One jump kick per jump, which knocks down.
- **Special:** a spinning hit all round with invulnerability. It costs 6 HP only if it hits, and never takes the last point. It also works out of hurt, as an escape.
- **Hitstop:** 5 ticks on a hit, 8 on a heavy hit.
- **Knockdowns:** airborne bodies can be juggled twice. A knocked-down body lies for 42 ticks, then gets up with 50 ticks of invulnerability.

**Enemy, the Gutter Punk (34 HP):**
- **Attacker slots:** at most 2 enemies go for a player at once. The one that has waited longest takes the next turn. The others hold 3 to 4 m off and drift in depth.
- **Punch:** an engaged punk walks to a flank, lines up in depth and winds up an 18-tick haymaker. Its eyes flash white as the telegraph.
- **Interrupts:** a hit makes it lose its turn.

**Stage 1, the Neon Gutter:**
- The camera only scrolls forward.
- It locks at x = 9 (3 punks, then 2) and at x = 31 (4, then 3), with FIGHT! at each lock and GO → when it lets go.
- Walking off the right end clears the stage: a bonus of 5,000 plus 50 per HP left.
- Losing all HP is SIGNAL LOST. The relay comes in slice 3.

**Balance:** the bot clears all six seeds of `tools/balance.gd`. Enemies rarely land hits on a bot that never stops jabbing, so tune with the director's own play.

## D-011: Slice roadmap
1. **One street, one fist:** 1P core feel (D-010).
2. **Co-op and moveset:**
   - local 2P with drop-in on START
   - grab and throw, a back attack
   - knife punk and brute enemies
   - breakables, food and a pipe weapon
3. **The Relay:**
   - death moves the mind into the next body from the relay stock
   - three chassis classes, each with a signature move
   - pick 1 of 3 implants between stages
   - a run ends when the stock is empty
4. **The city:** a branching district map, a boss per district, and meta progression (memory fragments) saved in `user://`.
5. **Presentation:** final models (Blender, Forma), the director's art and music, menus, HOW TO PLAY.
6. **Platforms:** Android touch pad, Steam Deck, Mac/Linux exports.
7. **Later:** online co-op.

## D-012: HD rendering under test (proposal, waiting for the director)
The director's reference art (a textured kunoichi in a wet, gritty alley) is well past what the 270-pixel world of D-008 can show.
- `--gr-hd` renders the world at the window's own resolution with 4× MSAA, for comparison.
- The proposal: HD becomes the default, and the chunky-pixel look is kept at most as an option.
- Not decided yet. D-008's pixel look stays the default until the director chooses.

## D-013: Modular bodies: parts on one skeleton (director's request)
Characters are made of swappable parts:
- head, torso, arm_l, arm_r, leg_l, leg_r
- every part skinned to the same Mixamo skeleton (41 bones, `mixamorig_*` in Godot)
- any part fits any body of the same frame, and animations drive the bones, never the meshes

**What the director provides:** a whole character in A- or T-pose. If a separate textured copy comes from an image-to-3D tool, that is fine too (see the pipeline).

**The pipeline** (headless Blender, `scripts/tools/`):
1. `transfer_rig.py`: when the rig and the textures arrive as two files of the same model, it fits the textured mesh onto the rigged one's rest shape and copies the bone weights across by nearest surface. The kunoichi fitted with a 0 % gap.
2. `split_parts.py`:
   - scales the body to 1.7 m, feet on the ground
   - gives each face to the part whose bones carry most of its vertices' weight
   - exports `assets/models/characters/<who>/<part>.gltf` plus `full.gltf`, with the images stored once in `<who>/textures/`, and a coloured `preview.png`
   - only meshes bound to the armature are used: Blender's glTF import adds a loose "Icosphere" bone shape, which once got counted as body
3. `inspect_model.py` prints a file's rig, meshes and textures.

**In game:** `game/view/body.gd` builds a body.
- The torso's file brings the skeleton, and each other part's mesh moves onto it.
- `swap(part, who)` changes one part.
- A test checks that every character's parts share one bone list.
- `--gr-model=<who>` shows a body in the street.

**Weapons** will be rigid models attached to a hand bone at a grip point.

**Seams:** cuts follow the weights, so they are jagged (the hip and thigh especially). Collar or joint rings at the seams will hide them, which suits cyborgs.

**Proposal for the director:** parts as the roguelite's loot (a salvaged arm brings its move), merging with the implants of the GDD.

## D-014: HD by default (director; settles D-012, supersedes D-008's pixel look)
The world renders at the window's own resolution with 4× MSAA and linear filtering. The chunky-pixel look of D-008 stays available as `--gr-pixel`. The rest of D-008 (code-built placeholders, toon materials, the camera) still holds until real models replace it.

## D-015: The fighter's moves, keyed in Blender from text (director: "try some animations in Blender")
**How they're made.** `scripts/tools/make_anims.py` keys the moves on the shared Mixamo skeleton, headless, and exports them to `assets/models/anims/fighter.glb`. Every part-built body plays them.
- Moves are text. A pose gives each bone (fwd, side, twist) in degrees about the armature's own axes, as if its parent were at rest, plus a hips offset. Keys are (tick, pose), and "lin" marks a strike's straight snap into the next key.
- The scene runs at 60 fps, so a key's frame is a sim tick. The jab reaches full extension on tick 3, when the sim's jab hits.
- With a folder argument it renders a frame per key, for review.

**The moves (13):**
- idle and walk (both loop)
- jab1, jab2, hook
- jump, jump_kick, special
- hurt and hurt_b
- knock, down, getup

**In game:** `game/view/fighter_view.gd` plays them on the player's body, with the same `show_fighter()` / `flash()` as the box rig.
- **Timing:** a move starts when its sim state starts. It freezes in hitstop, the walk's pace follows the body's speed, and being hit again restarts the hurt.
- **Facing:** the body stands 3/4 to the camera (45°). Facing left is the body mirrored, as a sprite would be, so the camera always sees the same side.
- **Light:** a cool key light travels with the fighter, so dark outfits read at night.
- **Who uses it:** the player is the kunoichi; `--gr-boxes` brings back the box rig. The punks stay box rigs until there is an enemy model.

**Limits:**
- Hand-keyed locomotion (idle, walk) is stiffer than motion capture. Mixamo clips on the same skeleton can replace those two at any time.
- The ponytail, sash and headband tails don't move yet. Spring bones come later.

## D-016: The arcade camera, and a sprite look on test (director: "aim for this camera angle and character sizes", with a Final Fight screenshot as reference)
**Camera.** The view is framed like the reference: fighters about 42% of the screen tall, with their feet near the bottom.
- A long lens from a little above (15° down, 16 m from the middle of the strip), so bodies read nearly side-on and the street's depth is a band in the lower quarter.
- The screen shows 7.2 m of street (`Sim.HALF_W` 3.6, was 6.4).

**The rules scaled with it:**
- walking 2.6 / 1.6 m/s (was 3.4 / 2.1); punks 1.7 / 1.1
- waiting enemies stand 1.9–3.0 m off (was 2.8–4.1)
- camera lead 0.5 m
- the stage exit at x 48.6, just inside the last screen's edge

The bot still clears all 6 balance seeds, in 103–125 s.

**Sprite look (`--gr-sprite`, on test; HD stays the default, D-014).** The 3D body is drawn as if it were a sprite:
- the world at about 270 px tall, scaled up by a whole number
- toon diffuse and specular bands
- an ink outline: an inside-out hull, `game/view/shaders/outline.gdshader`
- the pose changes only 15 times a second, with no blending between moves, and the special's spin snaps to 8 views

The director decides between HD and the sprite look after seeing both. Only the kunoichi gets toon shading and outline; the box punks are placeholders.

**Also:**
- Character textures now import with mipmaps; without them, detail shimmered when drawn small.
- A fighter's key and rim lights light only its own body (render layer 2), not the street.

## D-017: Motion-captured moves from Mixamo; the kunoichi's chain is three kicks (director supplied kuno_kick1/2/3.fbx, "a 3 kick combo")
**How clips get in.** Mixamo clips on the shared skeleton are listed in `MIXAMO` in `scripts/tools/make_anims.py`. They're baked into `fighter.glb` alongside the hand-keyed moves.
- Sources are kept in `assets/source/anims/mixamo/`.
- **Carry-over:** each bone's turn from its rest pose is copied in world space, so small differences between the two rests don't matter.
- **Hips:** they keep their height and sway, scaled from the clip's 1 m figure to the 1.7 m body. The clip's own travel is taken out, because the sim moves the fighter.
- **Retiming:** each clip is retimed by (source frame, tick) pairs, so the foot's furthest reach lands on the sim's first active tick:
  - kick1: frame 20 → tick 7
  - kick2: frame 21 → tick 6
  - kick3: frame 41 → tick 14
  
  The slow wind-ups of the motion capture are compressed; the strikes keep their speed.

**Chain.** ATTACK is now kick → kick → spin kick (`kick1`/`kick2`/`kick3`):

| Kick | start | active | rec | dmg | Other |
|---|---|---|---|---|---|
| kick1 | 7 | 4 | 12 | 5 | |
| kick2 | 6 | 6 | 12 | 6 | |
| kick3 | 14 | 5 | 24 | 12 | knocks down |

- Reach is 1.2–1.3 m, against the punches' 1.0–1.1.
- The chain's damage is unchanged. With the longer reach the bot clears stage 1 in 70–77 s, against 103–125 s with punches.
- The punches stay in the sim and in the moves file, for later (another body, or a close-range variant).
- The box rig shows its punch poses for the kicks.

**Licence:** Mixamo animations are royalty-free in commercial games. The raw clips must not be redistributed on their own, so `assets/source` is not shipped.

## D-018: The kunoichi's idle and walk are Mixamo clips (director supplied kuno_idle.fbx, kuno_walk.fbx)
They replace the hand-keyed idle and walk; the keyed ones stay in `make_anims.py` but are skipped when a clip of the same name is listed in `MIXAMO`.
- **Idle:** the 9 s fighting-stance loop at its own pace.
- **Walk:** a relaxed walk with the arms down, played 1.57× fast.
  - Measured: its planted foot slides back 0.98 m/s at the clip's 1 m scale, which is 1.66 m/s on the 1.7 m body. At 1.57× that matches `Sim.WALK_X`, 2.6 m/s, so the feet don't skate.
  - The game still scales the pace with the fighter's actual speed.

Both loops close because Mixamo's last frame equals its first.

## D-019: Fighters face where they walk; facing left mirrors after the turn (director: "why is she walking in a 45 degree sliding")
**The sliding.** The body stood turned 45° toward the camera, so its walk stepped diagonally while it moved along the street.
- Now it faces along the street with a 10° cheat toward the camera (80°).
- When walking in depth too, it turns toward its heading, up to 50° toward or away from the camera, smoothly.
- Attacks and the idle use the 80° facing, so kicks go along the street.

**A bug fixed on the way.** Facing left mirrored the body *before* the turn, so a left-facing fighter still faced right.
- The mirror now applies to the whole fighter, outside the turn.
- The turn is always worked out facing right, and the same side always faces the camera (D-015).

## D-020: Motion-capture fixes: grounded feet, real speed, travelling kicks, eased idle↔walk (director's notes on D-017/D-018)
**Floating idle.** Two bugs kept the hips' height from ever being written:
- A Python identity check on Blender bone handles was always true, so the hips' offset was reset every tick.
- Sizes were compared by height at rest, but Mixamo's rest skeleton is placed oddly. The ratio came out 3.6 instead of about 1.7; it now compares leg lengths.

The hips' height is now set every tick so the body's lowest point (toes, feet, hands, head or hips; a flip puts the head lowest) sits where the clip's lowest point does, scaled. Planted feet stay on the ground within 1 cm, and leaps keep their height: kick2 leaves the ground by up to 0.49 m, kick3 by up to 0.77 m.

**Half speed.** The FBX importer switches the scene to 30 fps, so every move exported after it played at half speed. The scene is set back to 60 fps after each import.
- The walk's planted foot now slides at 2.56 m/s against `Sim.WALK_X` 2.6.

**Kicks travel.** Attacks can carry a `move` (m), eased (smoothstep) from the first tick to the end of the active ticks. It stops short (0.75 m) of an enemy in the way.
- kick1 moves 0.35 m, kick2 0.7 m, kick3 1.0 m.
- The bot clears in 63–71 s.

**Idle ↔ walk** blend over 0.25 s; other moves keep their short blends.

## D-021: GHOST RELAY becomes a fixed-camera 3D action game (director: "a fixed camera Resident Evil 2 / Onimusha 1 style 3D game")
**The change.** The side-scrolling beat 'em up is set aside; it's tagged `beatemup-slice` and runs with `--gr-street`. Its combat timing, bodies, moves and tools carry over.

**The game now:**
- 3D characters walk through rooms seen from fixed, pre-rendered camera angles.
- There are several cameras per room, and you advance room by room through doors (an occasional scrolling room comes later).

**Director's choices (2026-12-11):**
- Camera-relative controls with the old direction held across cuts.
- The Ghost Relay premise stays, in an authored map like the RE2 police station; body transfer stays as story and lives, not a roguelite.
- Backgrounds are a mix: Claude builds and renders 3D blockouts, and the director may paint over the renders.
- Combat is Onimusha-style melee.

**Backgrounds.** The director described the layers: an image, masks for what characters walk behind, and a floor mask for where they can walk.
- **Depth instead of hand-drawn masks.** Each camera has a depth image computed from the 3D blockout, so a character is hidden behind anything nearer, pixel by pixel, with no masks to draw.
- **Floor:** the walkable floor is the room's outline minus blocking props, as polygons in `room.json`.
- **Spec:** a room is a text spec, `assets/rooms/<id>/spec.json`: outline, props, lights, cameras with the floor zone each covers, doors, spawns.
- **Build:** `scripts/tools/build_room.py` (Blender, headless) builds it and writes per camera:
  - `cam_<id>.png`, rendered with Eevee; the director may repaint it, keeping the framing
  - `cam_<id>_depth.png`: planar depth by ray casts, packed 24-bit into RGB, 64 m range
  - `room.json`
- **Imports:** the images import lossless with no mipmaps and are never recompressed, because the depth bytes must arrive exact. The builder writes those import settings and a test checks them.

**In game (`game/rooms/`):**
- **Background:** each camera's background is a full-screen quad (`backdrop.gdshader`) that writes the depth.
- **Viewport:** the scene renders 1920×1080, letterboxed in any window; tonemapping is linear, because the backgrounds are finished pictures.
- **Rules** (`room_sim.gd`, deterministic, no trig):
  - The camera in use is the one whose zone holds the player, keeping the current one while its zone still does.
  - Camera-relative input is held across a cut until the stick changes.
  - Facing turns smoothly; a 0.28 m footprint collides with the floor edges and obstacles.
  - A door's zone fades through (40 ticks) to its spawn in the next room.
- **Rooms:** an L-shaped hall (3 cameras) and an office (2), joined by a door.

## D-022: Slow walk, and a run on R1 (director supplied kuno_slow_walk.fbx, kuno_run.fbx)
**Walk and run.**
- **Walk:** the walk is now Mixamo's slow walk, replacing `kuno_walk`.
- **Run:** a new run plays while RUN is held: R1 on a pad, Shift on the keyboard (`Buttons.RUN` = 256).
- **Pace:** both play at their own pace, and the room rules' speeds match the measured strides, so the feet don't skate:
  - `RoomSim.WALK` is 1.43 m/s
  - `RoomSim.RUN` is 5.1 m/s, a sprint; slowing the clip would bring it down if the rooms feel small for it
- **Travel:** the slow walk travels forward in its clip; the drift is taken out as for every clip, because the game moves the body.
- **Blends:** idle, walk and run blend over 0.25 s.

**The old street slice (`--gr-street`)** still walks at 2.6 m/s, so the slow walk skates there. It's kept only for its combat.

## D-023: Slower walk and run, neutral studio light on characters, an input readout (director's notes on D-022)
**Slower.**
- The walk clip plays at 0.75 of its pace and the run at 0.7.
- The rules' speeds follow the measured strides: `RoomSim.WALK` 1.07 m/s, `RoomSim.RUN` 3.55 m/s.

**Lighting.** The director wanted "more neutral illumination that shows all the model details". Characters are now lit like a studio turntable:
- **Ambient and reflections:** a soft grey procedural sky, used only for ambient light and reflections. Black glossy armour used to reflect the black background and lose its shape.
- **Studio rig:** a three-light directional rig parented to the camera, so it turns with every cut: key from above left (1.3), fill from the right (0.45), rim from behind (0.9).
- **Room lights:** the rooms' coloured lights stay at 0.35 strength, for a hint of each room's colour.
- The backgrounds are unaffected; they're unlit pictures.

**"Running all the time".** Not reproduced: logged runs show `running` false and the walk clip at 1.43 m/s while only a direction is held. `--gr-input` now shows on screen:
- the held buttons as the game reads them
- each pad's raw pressed buttons
- walk/run state

That will show what the director's pad sends.

## D-024: Square punches, Triangle kicks; walk 15% faster (director supplied kuno_punch1.fbx, kuno_punch2.fbx)
**Buttons.** In the rooms, ATTACK (Square; J/Z on the keyboard) punches: punch1, a left jab, then punch2, a right cross. SPECIAL (Triangle; L/C) kicks: kick1, kick2, kick3 (D-017, D-020).

**Chains (`RoomSim`):**
- Pressing during a move queues the next in that button's chain. It starts 4 ticks after the current strike ends, so chains are quick but each strike shows.
- Pressing the other button queues that chain's first move.
- A move starts facing where the stick points, and carries the body forward, eased, to the end of its strike: punches 0.15 and 0.25 m; kicks 0.35, 0.7 and 1.0 m.

**Timing.** The punch clips are retimed so the fist's furthest reach lands on the first active tick:
- punch1: frame 18 → tick 6 (6/4/10)
- punch2: frame 13 → tick 5 (5/4/13)

**No targets yet.** Nothing can be hit, so chains don't need a connecting hit to carry on. Hits and enemies come with the combat slice.

**Walk.** The walk clip and `RoomSim.WALK` are 15% faster: 1.23 m/s, measured.

## D-025: Moves travel only while in the air (director: "the first kick should not slide on the floor")
**kick1.** It's a standing side kick: in the baked clip the support foot stays within 6 cm, so its 0.35 m step slid that foot. Its travel is now zero.

**The rule (`RoomSim.ATTACKS`).** A move travels only during its airborne ticks, measured from the baked clip (lowest body point above 3 cm):
- kick2: ticks 6–13, 0.7 m
- kick3: ticks 6–16, 1.0 m

The travel is eased within that window, so take-off and landing feet stay planted. The punches stand in place in their clips, so they lose their 0.15 and 0.25 m steps.

**Old street slice.** `kick1` there also loses its step.

## D-026: Updated punch clips (director replaced kuno_punch1.fbx, kuno_punch2.fbx)
- **punch1** is now a right jab, with its furthest reach still on frame 18. The timing is unchanged: tick 6, 6/4/10.
- **punch2** is now a wound-up left cross (61 frames): the fist pulls back, then lands on frame 35.
  - Retimed from frame 13 so the reach lands on tick 12. Its timing is now 12/4/14.
  - The slower start is the wind-up the clip is built around.
- **Feet:** both feet stay within about 4 cm through both punches, so neither punch travels (D-025).

## D-027: New kick set, slower kicks, root motion, running kick (director supplied new kuno_kick1-3.fbx and kuno_run_kick.fbx)
**Speed.** The director found the first kicks too fast in game; they ran at about 2x the mocap's pace. The new kicks play at `KICK_SPEED` 1.4x (`make_anims.py`, `_even(first, last, speed)`). Timings in ticks (start / active / rec), from each clip's strike frames:

| Move | Timing | What it is |
|---|---|---|
| kick1 | 14 / 7 / 28 | a high side kick |
| kick2 | 17 / 16 / 26 | a right kick, then a jumping left |
| kick3 | 24 / 23 / 27 | two advancing kicks |

**Root motion.** This replaces D-025's hand-set travel windows.
- A clip marked `"root"` keeps none of its forward hip motion. The bake writes that motion, a value a tick, to `assets/models/anims/fighter_root.json`.
- `RoomSim` moves the body by each tick's difference along its facing. The body goes exactly where the clip's hips went, so feet can't slide at any speed.
- kick3 travels 1.45 m. The running kick travels 0.42 m net: it leaps forward, then settles back on landing.
- The JSON must be in export filters (with the room JSONs).

**Running kick.** SPECIAL (Triangle) after `RUN_KICK_AFTER` = 60 ticks (1 s) of unbroken running plays `run_kick`: a flying flip kick (start 36 / active 9 / rec 42).
- It plays at 1.1x from source frame 8, so it carries on at about the run's speed.
- Stopping, letting go of RUN or starting any move resets the count.

**Old street slice.** It keeps its own kick timings, which no longer match these clips.

## D-028: Updated kick3 (director replaced kuno_kick3.fbx)
- **The move:** kick3 is now a crouched wind-up and a jumping left kick in place. The hips move under 0.1 m, so it has no root motion.
- **Timing:** it plays source frames 24 to 62, starting in the crouch, at `KICK_SPEED` 1.4. Its furthest reach (frame 41) falls in the active ticks: 21 / 5 / 28.
- **The chain:** none of the three kicks travels now. Only the running kick has root motion (D-027).

## D-029: idle0 after every move, idle after 2 s; crossfades by transition (director supplied kuno_idle0.fbx)
**Idles.**
- After any movement or combat move she stands in `idle0`, an upright relaxed stance (500 frames, played at its own pace).
- After `RoomSim.IDLE_RELAX` = 120 ticks (2 s) of standing with nothing under way, she settles into `idle`, the crouched ninja guard.
- `RoomSim.still_t` counts those ticks. It is in the rules, not the view, so it is deterministic and in the state hash.
- A game starts on `idle`.

**Smoother changes.** Measured, the punches and kicks all start and end in a boxing guard that neither idle uses. idle0 and the walk differ by about 13°; the guard differs from both idles by 80–100° (mean bone angle, hips' facing excluded). So each kind of change gets its own crossfade (`ActorView`):

| Change | Crossfade |
|---|---|
| loop into loop (idle0, walk, run) | 0.25 s |
| loop into a strike | 0.1 s |
| strike into strike | 0.1 s (was 0.06) |
| strike back into idle0, walk or run | 0.3 s |
| idle0 into idle | 0.8 s |

The strike-entry blends stay short so the strikes keep their timing.

**Proposed, not done.** A Mixamo fighting-idle in the same boxing guard as the strikes, used as the on-guard stance after combat, would remove the biggest jump outright.

## D-030: idle0 settles into idle after 1 s (director: 2 s felt excessive)
`RoomSim.IDLE_RELAX` is now 60 ticks (1 s); it was 120 in D-029. The idle0 → idle crossfade stays at 0.8 s.

## D-031: Painted backgrounds sit beside the greybox renders
**Files.** A camera's final background is `assets/rooms/<room>/cam_<cam>_paint.png`.
- `RoomData.image()` uses it when it exists, else the greybox `cam_<cam>.png`.
- The depth image always comes from the greybox build. A painting must keep the blockout's camera and geometry; anything new the characters walk behind has to be added to `spec.json` and rebuilt.
- Rebuilding a room overwrites only the greybox images, never the paintings.

**Import settings.** `tools/paint_imports.gd` writes the rooms' import settings for any new painting (lossless, no mipmaps, never recompressed for 3D). `scripts/run.ps1`, `test.ps1` and `dev_run.sh` run it before importing. `run.ps1` now imports first, so a newly dropped painting shows on the next run.

## D-032: Layered PSDs of every room camera (director asked for background and occlusion in separate layers)
**What gets made.** `build_room.py` writes `assets/source/rooms/<room>/cam_<cam>.psd` for every camera, via `scripts/tools/room_psd.py make` and the system Python's psd-tools. The layers, bottom to top:

- **background:** the whole render.
- **occluders:** a group with one layer per prop and wall, far to near, cut out of the render. Cut-outs are anti-aliased: edge pixels get four sub-pixel rays. Floor and ceiling stay in the background, since no one walks behind them.
- **reference:** a hidden group holding "walkable floor" (red, floor minus blocking props) and "depth" (near is bright).

**How the pixels are sorted.** The builder's depth rays now also record which object each pixel shows (BVH polygon → object), saved to an ignored `cam_<cam>_layers.npz`.

**Editing.** Edits are detected by content: `psd_made.json` holds the MD5 of each PSD as made. A rebuild never overwrites an edited PSD; it writes `cam_<cam>.rebuilt.psd` instead.

**Into the game.** `room_psd.py paint` flattens each edited PSD's visible layers into `cam_<cam>_paint.png` (D-031). `scripts/run.ps1` and `dev_run.sh` run it before importing.

**Occlusion still comes from the greybox depth.** The occluder layers are for painting. Outlines must stay where they are.

## D-033: Each camera's key light; character shadows on the pre-rendered rooms; first painted background
**Key lights.** The director asked to decide where the light is in each room. Each camera in `spec.json` names its key light (`"light": [x, y, z]`), carried into `room.json`:

| Room / camera | Key light |
|---|---|
| hall A | the pink tube on the north wall, as in the director's painting |
| hall B | the ceiling light at (3, 2.7, 0) |
| hall C | the branch corridor's warm light at (4.5, 2.7, -5.5) |
| office A and B | the ceiling lamp |

**Shadow catcher.**
- `room.json` now carries the room as boxes: `wall_h` and every prop's position and size.
- `RoomMain` builds them as invisible meshes (floor polygon, an inward face up each wall, each prop) on layer 8, with `shadow_catcher.gdshader`.
- The shader multiplies the background by 1 where the key light reaches and 1 − strength (0.7) where a character blocks it. Faces turned away from the light are left alone.

**Key light.**
- One `DirectionalLight3D` with orthogonal shadows, blur 1, soft-high filter quality.
- It is re-aimed every frame from the camera's key light to the character's chest, so the shadow falls as from that point light.
- It lights the catcher and, at 0.01 energy, the fighters: Godot only lets objects a light lights cast its shadow. `shadow_caster_mask` = the fighter layer.
- The studio rig and the room's coloured lights are culled to the fighter layer, so they don't light the catcher.

**Depth bias.** The backdrop writes its depth 3 cm back (`depth_bias`) so the catcher's surfaces draw on top without flicker.

**Contact shadow.** The blob shadow under her stays as a contact shadow, lightened to 0.35.

**Tools.** `build_room.py … --json-only` rewrites `room.json` without re-rendering, so geometry and light changes don't churn the images in LFS.

**First painted background.** `hall/cam_a_paint.png`, the director's Gemini repaint, lines up with the greybox outlines. Its "NiCOLA" and "Kang Tao" logos are brands from an existing game; they must be painted out before release (noted in CREDITS).

## D-034: Every room light lights the characters in its colour and casts their shadows (director: rooms have more than one light; the scenery has its light baked in)
**Room lights.**
- All of a room's lights (`spec.json` `lights`, up to `MAX_ROOM_LIGHTS` = 4) replace the one per-camera key light of D-033. The cameras' `"light"` field is gone.
- Each is a shadowed `DirectionalLight3D`, re-aimed every frame from the light's place to the character's chest.
- Its energy is the light's energy × (1 − distance/range)² × `ROOM_LIGHT` (1.6), so it acts like a point light with falloff.
- It lights the fighters in the light's colour, and the shadow catcher.

**Scenery.** The painted backgrounds are never lit; their light is painted in.

**Studio rig.** It drops to 0.6 (`STUDIO`) so the room colours read on her.

**Shadow catcher (rewritten).**
- `EMISSION` is 1. Each light takes away `min(luminance(LIGHT_COLOR/π) × gain 0.9, 0.7) × (1 − ATTENUATION)` on faces turned toward it.
- Shadows from several lights add up, and a near, bright light casts a darker shadow than a far one.

**The hall's lights**, set to match the director's painted cameras A and B:

| Light | Position | Colour |
|---|---|---|
| pink tube | (-3, 2.4, -1.25) | pink |
| east ceiling light | (3, 2.9, 0) | cool white |
| door lamp | (4.5, 2.4, -7.5) | warm, in the branch corridor |

**hall/cam_b_paint.png** is the director's painting for camera B. It lines up with the greybox outlines.

## D-035: No cutting across chains (director: a kick must not interrupt a punch, or a punch a kick)
- **Chains:** during a move, only its own button queues the next move of its chain. The other button is ignored until the move is over; that replaces D-024's "the other button queues that chain's first move".
- **Ends of chains:** pressing during the last move of a chain (punch2, kick3), or during the running kick, queues nothing.

## D-036: The punches chain into the kicks (director)
- **The link:** Triangle during punch2 queues kick1, so Square, Square, Triangle, Triangle, Triangle is one five-move combo.
- **Where it lives:** `RoomSim.LINKS` holds such joins. This is the only one; everything else stays as in D-035: Triangle during punch1 does nothing, and nothing leads from the kicks into the punches.

## D-037: A zombie at the end of the hall that comes for the player on sight (director's zombie from HeroAR)
**The model.**
- `assets/models/characters/zombie/zombie.glb` is the director's HeroAR zombie: a Meshy AI model with a Mixamo rig and ten clips (idle, walk, run, melee, hit, death…).
- Godot couldn't decode its colour JPEG, which is why it imported white. The GLB is repacked with that image re-encoded as a baseline JPEG; nothing else changed.
- `test_body_parts` skips whole-model characters (`<who>/<who>.glb`).
- It is drawn at `Zombie.SCALE` 0.93, so it stands about the kunoichi's height: head at 1.28 m standing, 1.19 m shambling, against her 1.34 m standing. The director asked it not be much taller.
- Its idle plays forwards then backwards, as in HeroAR.

**The rules (`game/rooms/zombie.gd`).**
- Rooms list enemies in `spec.json` → `room.json` `enemies`. The hall has one at (4.5, -5.9), at the far end of the branch corridor, by the door to the office.
- **Sight:** a straight line on the floor plan (`Geom.clear_line`). The room's walls and props at least 1.2 m tall block it; crates and the bench don't.
- **While it sees her:** it turns toward her (slowly; straight behind turns through the side first) and walks only once roughly facing her. Its speed is its walk clip's stride × scale (0.6 m/s), so its feet don't slide. It stops at 0.75 m.
- **When it loses sight,** it stops where it is.
- She can't walk through it.
- Enemies are back at their places each time a room is entered, and are part of `state_hash`.

**Not yet:** attacks, hits or deaths, either way.

## D-038: The zombie takes hits and goes down after five (director)
**Landing a hit.**
- `RoomSim.STRIKE`: during a strike's active ticks, the first enemy within its reach (centre to centre) and within ~66° of her facing (`HIT_CONE` 0.4) takes the hit. Each strike lands at most once.
- Reach and push per move:

| Move | Reach | Push |
|---|---|---|
| punch1 | 1.0 m | 0.05 m |
| punch2 | 1.05 m | 0.05 m |
| kick1 | 1.25 m | 0.08 m |
| kick2 | 1.25 m | 0.1 m |
| kick3 (heavy) | 1.3 m | 0.45 m |
| run_kick (heavy) | 1.3 m | 0.5 m |

- Combo hits only nudge, so the full punch-punch-kick-kick-kick string stays in reach.

**A hit (`Zombie.take_hit`).**
- The zombie turns to face the attacker, is pushed back (eased over a few ticks) and is staggered for 48 ticks: no turning, no walking.
- The view restarts its `hit` clip at 1.6× each time.

**The fifth hit** (`Zombie.HP` 5) kills it: it plays `death` and stays down where it falls, never moves again, and no longer blocks her. The death clip carries the body back about 1 m as it falls; this is left in.

**Sounds and sparks.** `RoomMain` plays the street slice's synth sounds (swing, hit / heavy hit, KO) and its hit sparks.

## D-039: Blood for hits on organic enemies (director: realistic blood splatters)
**Which enemies bleed.** Enemies say whether they are organic (`Zombie.ORGANIC`). A hit on an organic one draws blood (`game/view/blood.gd`); a machine would keep the street slice's sparks. A hit event carries the blow's direction (attacker → enemy) and the enemy's facing.

**What a hit shows:**
- **Spray:** 55 droplets (110 for a heavy or killing blow), each a stretched glossy sphere (1.6 × 11 cm) aligned to its flight. They're thrown in a 26° cone along the blow, slightly upward, at 1–6.5 m/s under gravity, and fall into the floor (the backdrop's depth hides them).
  - They are lit by the room's lights, like the characters.
  - Shades run from dark to fresh red.
- **Mist:** a short red mist at the impact point.
- **Splatters:** one or two (three for heavy) land on the floor 0.35–1.3 m along the blow, a moment after the hit, and spread in.
  - Each is a flat quad on the floor with `blood_splat.gdshader`, using one of six greyscale masks from `scripts/tools/gen_blood.py`: a noisy-edged pool, streaks and droplets thrown one way, and specks. Thick blood is darker and opaque; thin edges are redder and see-through.
  - They land only on the walkable floor, at most 40 at a time, and are cleared when the room changes.

**A killing blow** also spreads a pool (1.6 m, over 4 s) where the body falls, about 1 m behind where it stood, as its death clip carries it.

## D-040: The zombie gets up once; the second time it stays down and bleeds out (director)
**First knockdown.** The first time its HP runs out it falls (`death` clip) and lies for `Zombie.DOWN` 210 ticks (the 2.97 s fall plus a beat). Then it gets up with the director's `zombie_stand.fbx`:
- The clip starts 0.9 s in, skipping most of its lying still, and plays at 1.2×, so it takes `RISE` 250 ticks.
- It gets up with full HP (5 hits again).
- Lying or rising it can't be hit and doesn't block her. If it gets up under her, she can still step away.

**Second knockdown.** It stays down, dead. Once the body has landed (about 2.1 s) a 1.7 m pool spreads under it over 6 s, centred between where the hips and head lie. Only this final death leaves a pool; hits still splatter as in D-039.

**Matching the get-up to the fall.** The death clip carries the body back about 1.1 m. When the rise starts, the sim moves the zombie to where its stand clip's hips meet the death clip's last pose (`RISE_SHIFT`). The hand-off is measured within 5 mm at the hips; the 0.5 s blend covers the rest.

**The clip pipeline.** `scripts/tools/zombie_clips.py` (Blender) retargets Mixamo FBX clips onto the zombie's rig. The rests match exactly, so local rotations copy across and the hips' travel is scaled. It writes `zombie_extra.glb`, which holds only the new clips; `zombie.glb` stays as HeroAR built it. `ZombieView` adds them as the `extra` animation library.

## D-041: Hit blood toned down (director)
- **Darker:** the spray and mist are the dark red of the floor splatters, not bright red. Droplet shades run from (0.13, 0, 0) to (0.26, 0.01, 0.01), and the room lights brighten them. The mist starts at (0.24, 0.01, 0.01).
- **Smaller droplets:** 0.9 × 6 cm (they were 1.6 × 11 cm).
- **Fewer, smaller floor splatters from hits:** none or one per hit, one for a heavy hit, each 0.3–0.6 m across.
- **The death pool on top:** it is drawn above every hit splatter (raised and with a higher render priority), so it always shows.

## D-042: See-through glass in the backgrounds (director: the office's holo screen, from cam_b)
**What it does.** Background masking gains see-through areas: a character behind glass in the picture shows through it, blurred and slightly cool, with the glass's own painted light kept over them. In front of the glass a character is drawn as normal.

**Spec and builder.**
- A prop with `"glass": true` is see-through. The office `monitor` (the holo screen) is the first.
- `build_room.py` writes two images per view that shows glass:
  - `cam_<cam>_glass.png`, a greyscale mask: white is glass, with four rays a pixel so the edges are soft.
  - `cam_<cam>_behind.png`, the depth with the glass props left out (packed like `_depth`, only where the glass is).
- `--glass-only` writes just these two images and touches nothing else.

**PSDs.** Views with glass get a hidden layer named `glass` above the occluders: white (opaque) where the glass is. The director can repaint it to match the painted glass. `room_psd.py paint` exports it as `cam_<cam>_glass.png` along with the painted background whenever the PSD is edited; it reads the layer's alpha times brightness, or brightness if the layer is opaque. Where a painted mask goes beyond the glass prop, the depth there is the room's own, so that part simply isn't see-through.

**Runtime.**
- The backdrop writes the behind-depth under the mask, so a character behind the glass is drawn.
- A full-screen glass pass (`glass.gdshader`) then runs after everything else, drawn only on the mask and only where nothing stands in front of the glass. Its 16-tap blur finds the pixels where a character stands between the glass and what lies behind it, and mixes them over the painting:
  - The character is shown at `show` 0.95, cool `tint`, `lift` 1.25.
  - The painted glass is screen-blended on top at `glow` 0.18.
- A dark figure behind a bright screen otherwise disappears, hence the lift and the low glow.

**Dev flag.** `--gr-pos=x,z` places her for screenshots.

## D-043: The dead stay dead; their blood stays (director)
**The sim.** `RoomSim.killed` remembers, per room, the indices of enemies killed for good. When she leaves a room, its dead enemies are recorded; when she comes back, they aren't created again, so there's no body. It is part of the state hash.
- A zombie only knocked down, not yet dead, when she leaves comes back fresh.

**The blood.** `Blood` keeps each room's floor blood in its own node. It hides that node while she's elsewhere and shows it again, as it was left, when she returns. Hit splatters still cap at 40 a room, oldest first; body pools are never dropped.

## D-044: The kunoichi's headband and sash tails swing as spring bones (director: "fix the headband and belt cloths"; supersedes D-015's "the tails don't move yet")
**What was wrong.** The cloth had no bones of its own:
- The sash tails were weighted to the left thigh, so they were glued to it and stretched with every step and kick.
- The headband tails were on the head with bits of the shoulders and arms, so they were stiff and stretched when she moved her arms.

**Rigging (`scripts/tools/cloth_rig.py`, run by `split_parts.py --cloth <spec>`).**
- **Selection:** the model is many loose pieces, so a chain takes whole pieces: those whose centre lies in the spec's box and that are mostly cloth-red in the texture. No piece is ever split between a limb and a chain.
- **Bones:** each chain's bones follow the cloth's main axis, running away from its knot (`anchor`), through the middle of each slice.
- **Weights:** they blend between neighbouring bones along the chain, and the first third near the knot also holds to the parent bone, so the cloth stays tied on.

**The kunoichi** (`assets/source/characters/kunoichi_cloth.json`): four chains of 3 bones each.
- `Band0` and `Band1`, the headband tails, on `Head`, in the head part.
- `SashFront` and `SashBack`, the sash tails, on `Hips`, in the torso part. They no longer follow the left leg.
- Rebuild: `blender --background --python scripts/tools/split_parts.py -- assets/source/characters/kunoichi_rigged.glb assets/models/characters/kunoichi --cloth assets/source/characters/kunoichi_cloth.json`

**In game (`body.gd`).** Any body with cloth chains gets a `SpringBoneSimulator3D`. It needs no animation: the clips drive only the Mixamo bones, and the springs follow.
- Band: stiffness 0.5, drag 0.35, gravity 0.6.
- Sash: stiffness 0.8, drag 0.45, gravity 1.2.
- The last bone of each chain swings too.
- They collide with capsules on the thighs, shins and neck and spheres at the hips and chest, so they don't pass through her.

## D-045: One sash chain, looser and damped (director: "the sash is rigid and breaks on some movements"; amends D-044)
- **Why it broke:** the sash's front and back tails are pieces that overlap. As two chains they swung apart in fast spins, so the sash came apart on screen. It is now one 4-bone `Sash` chain on `Hips`, so every piece moves together.
- **Why it was rigid:** it was too stiff. Stiffness is now 0.3 (was 0.8) so it sways; drag 0.7 (was 0.45) so it can't whip in spins and kicks; gravity 1.6 (was 1.2) so it settles back to hanging.
- The headband stays as in D-044.

## D-046: The cyber zombie replaces the HeroAR zombie (director)
**Sources** (copied from `PinGamesAssets/beat/cyberzombie_pack`):
- `source/characters/cyberzombie/`: the textured model and the white Mixamo-rigged one (the same 10,000-face mesh). `transfer_rig.py` joins them into `cyberzombie_rigged.glb`.
- `source/anims/mixamo/cyberzombie/`: 13 clips, including the director's `stand_up`.

**`scripts/tools/build_enemy.py`** (new, from a `build.json` spec) writes the game's `models/characters/cyberzombie/cyberzombie.glb`: the body standing on the ground, textures cut from 4096 to 2048 px, and every clip by name.
- **World-space retarget:** each upload binds in its own pose (up to 98° apart), so each bone turns from its rest the way the clip's bone turns from its own.
- **Hips travel:** scaled by leg length, measured joint to joint. glTF bone tails are guesses, and these Mixamo rests sit at the origin, so neither bone length nor hips height works.
- **In place:** the loops the sim moves itself (walk, run, crawl, running crawl) lose their forward travel. The script prints the speed to move at.
- **Clips (14):** idle, walk, run, crawl, running_crawl, attack, bite, bite_low, neck_bite, scream, death, dying, stand and hit. Hit is the HeroAR zombie's until the pack has one; its old model now sits in `source/characters/heroar_zombie/` for that.

**In game.**
- **Size and walk:** `Zombie.SCALE` 0.88 (head 1.31 m standing, about her height). `WALK` is the clip's stride, 0.351 × SCALE = 0.31 m/s, a slower shamble than the old 0.6.
- **Fall and rise:** `DOWN` 200 ticks (the death clip is 2.67 s, landing by 2.0). The stand clip starts at 1.2 s (it lies still until 1.5 s), plays at 1.2× and is on its feet by 6.5 s, so `RISE` is 265 ticks.
- **Hand-off:** `RISE_SHIFT` and `BODY_AT` are measured from these clips. The fall-to-get-up hand-off lines up within 4 mm at the hips.
- **Material:** its generated metal map marks skin as metal, which read as chrome under the room lights, so `ZombieView` scales the metal down to 0.35.
- **Blood droplets:** roughness 0.4 and specular 0.35, because a dark drop with a hard highlight read as silver.

**Removed:** `models/characters/zombie/` and `zombie_clips.py`.

## D-047: Enemy retarget lines up rest poses first (director spotted the zombie crossing its arms)
- **The bug:** the cyber zombie's rig is bound in an A-pose, while Mixamo's clips are in a T-pose. D-046's retarget turned each bone from its own rest by the clip's turn from its rest, which kept that rest difference. The arms ended up about 55° off, crossed in front of the body.
- **The fix:** `build_enemy.py` first turns each bone's rest so it points from its joint to its main child's joint the way the clip's bone does (spine, neck, head and middle finger where a joint branches), then applies the clip's turn.
- **Checked:** idle joints now match the source clip within 2 cm. The fall-to-get-up hand-off is unchanged (4 mm at the hips).

## D-048: Motion blur on punches and kicks, as smears (director)
Godot 4.7 has no motion blur, so it is faked as fighting games do (`game/view/strike_trail.gd`, on the room actor).
- **What it samples:** every frame it takes each hand and foot as a short segment ending at the fist or toe, from just past the middle of the forearm or shin.
- **When it smears:** while a strike is under way (`sim.action`), any limb whose tip moves faster than 2.6 m/s leaves its segment behind. Whichever limb strikes smears, with no list of moves.
- **How it draws:** the samples of the last 0.075 s form a ribbon, alpha 0.3 at the newest end, fading to nothing at the oldest and thinner toward the elbow or knee. The colour is her suit's grey (0.42, 0.42, 0.48), unshaded and see-through.
- **Behind scenery:** it is depth-tested, so the room's furniture hides it as it hides her. It casts no shadow.

## D-049: Zombie: a livelier idle, a faster walk, a scream, and pursuit out of sight (director)
- **Idle:** the pack's idle barely moves (the head travels 4 cm over its 4.3 s). `game/view/idle_sway.gd`, a `SkeletonModifier3D`, layers a restless motion over it: slow spine sways, a lolling head with an occasional sharp twitch, and loosely swinging arms. These are sine waves at unrelated frequencies, so the motion never visibly loops. The head now moves about 15 cm. The layer fades in only while idle and starts at a random phase for each zombie.
- **Walk:** the clip plays 1.9× faster (`Zombie.WALK_PLAY`), and the sim moves the zombie at the matching stride, 0.351 × SCALE × 1.9 = 0.59 m/s (the old zombie walked 0.6), so the feet still don't slide.
- **Scream (my addition, easy to drop):** the first time it sees her it screams for 2 s (the pack's scream clip at 1.4×, `ROAR` 120 ticks), turning to face her, then gives chase. A hit cuts the scream short.
- **Pursuit:** once it has seen her or been hit, it stays aggroed. While she is out of sight it records her trail (a crumb every 0.35 m, up to 64). Each tick it heads for the newest crumb it can walk to in a straight line, past walls and props of any height, so it follows her round corners rather than into them. When it sees her again it goes straight for her.
- **Doors:** rooms are joined by closed doors and each zombie belongs to its room, so it never follows her through one.
- **Determinism:** `aggro`, `roar` and the trail are in the state hash.

## D-050: Bodies are pills, not points, against scenery (director)
**The problem:** she could walk up to scenery until her centre was a body radius away, and then her kicks leaned her torso into the console. A zombie dropped with its back to a wall fell through it, because its death clip carries the body about 1.3 m back.

**Pill footprints.** Each body's footprint is now a pill: a segment along its facing, `RADIUS` wide (`Geom.push_pill`).
- **Her:** from 0.1 m behind to 0.25 m ahead of her centre, 0.28 wide. Facing a wall she stops with her centre 0.53 m from it.
- **The zombie:** 0.1 behind to 0.2 ahead, 0.3 wide.
- **Turning:** turning on the spot swings the pill, so the sim pushes her clear every tick, not only when she moves.
- **Points past an edge:** a point of the pill beyond a wall, or deep inside a prop, is brought back across the nearest edge, not pushed further out.

**Room for the fall.** When a hit drops a zombie, `make_room` finds where its whole fall fits: a pill 0.32 wide from its feet back along the fall, `FALL_LEN` = 1.45 × SCALE. It eases there over the first few ticks of the fall, 12% of the way each tick. The blood pool is placed where the body ends up.

**Limits:** side-on kicks and swings can still pass over low props; a wider pill would keep her too far from everything.

## D-051: Relaxed idle only with room, and bigger, aimed strikes (director)
**The relaxed idle clipped scenery.** It sways and leans more than idle0, so the sim now sets `relaxed` only when she has stood still for `IDLE_RELAX` ticks *and* nothing is within 0.65 m of her (`IDLE_ROOM`). Close to walls or props she stays in idle0. The view plays idle from `relaxed`, and `relaxed` is part of the state hash.

**Punches were hard to land.** The director found connecting unsatisfying. Two changes:
- **Hit box:** each strike now hits a box in front of her, not a centre-distance cone. It runs from 0.2 m behind her centre to `reach` ahead, `width` to each side, both grown by the enemy's radius, so a body that touches the box is hit.

  | Strikes | Reach | Width |
  |---|---|---|
  | Punches | 1.1 / 1.15 | 0.45 |
  | kick1, kick2 | 1.3 | 0.55 |
  | Finishers | 1.35 | 0.6 |

- **Aim assist:** starting a strike turns her straight at the nearest standing enemy within the strike's reach plus 0.7 m, if it is no more than about 100° either side of where she faces (or of where the stick points). A strike goes where the player means it.

## D-052: Jumping kicks slide forward; doors need the interact button (director)
**Kicks 2 and 3 slide forward while airborne.** `AIR_SLIDE` gives each a tick window and a distance, with an eased sine profile, slow at take-off and at landing. The windows were measured from the clips, as the ticks where both feet are above their standing height:

| Kick | Airborne ticks | Slide |
|---|---|---|
| kick2 | 19–37 | 0.35 m |
| kick3 | 15–41 | 0.5 m |

The slide moves her through `_try_move`, so walls, props and enemies still stop her. The full kick chain now travels 0.85 m (the old test pinned it in place).

**Doors take her through only on a fresh press of the interact button.** The director said "X". I read that as the bottom face button: Cross on PlayStation, A on Xbox, and the keyboard's X key (also K), all mapped to `JUMP`. Rooms have no jump, so `RoomSim.INTERACT` = `Buttons.JUMP`. Walking into a door zone alone no longer opens it. There is no on-screen prompt yet.

## D-053: The door sequence between rooms (director)
In the style of the classic survival horror games. Going through a door now plays `game/view/door_scene.gd`, using the director's paintings `<room>_door_<n>.png` and `<room>_door_<n>_frame.png`. Both images are the same size, with the door and frame in register and the hinges on the left. `RoomData.door_images` finds them for a room's n-th door; a door without them just fades.

**The scene:**
- It is its own small 3D world in a SubViewport, on black.
- The frame quad sits 1 cm in front of the door's, because the door painting reaches under the frame. The door turns about its left painted edge.
- The door opens 100° toward the camera with a smootherstep ease (slow out of rest, like a heavy door). It darkens to 35% as it turns edge-on.
- The camera pushes from 3.3 m to 1.5 m, until the dark doorway fills the view.

**Timeline** (sim ticks since the interact press; `DOOR_TICKS` 226):

| Ticks | What happens |
|---|---|
| 0–18 | The room fades to black. |
| 18–38 | The door fades in. |
| 44 | Latch sound. |
| 52–140 | The door swings, with a creak. |
| 62–196 | The camera pushes in. |
| 150 | A thud. |
| 166–196 | The door scene fades out. |
| 200 (`DOOR_ENTER`) | The room changes. |
| 200–226 | The new room fades in. |

The sounds are synth: `gr_door_latch`, `gr_door_creak` and `gr_door_thud`. The scene runs on the sim's door clock, so it stays in step with the room change.

## D-054: Door sequence: smaller, silent, door fitted over the frame (director; supersedes parts of D-053)
- **Smaller:** the camera pushes from 5.4 m to 4.2 m, not 3.3 to 1.5, so the door stays small with black all round it.
- **No sound:** the synth latch, creak and thud are gone (`gr_door_*` removed).
- **The door overlays the frame:**
  - The frame painting's see-through opening is found by scanning from its centre.
  - The door's body is the columns its paint mostly fills, so hinge plates and a handle sticking out don't count. Its height is the painting's full height, because chamfered corners would make the body look short.
  - The body is scaled to cover the opening, 1.5% over each edge, and drawn just in front of the frame. Anything sticking out of the door overlaps the jamb.
- **Hinge:** the opening's left side, so the door turns where the frame's hinges are.

## D-055: Doors overlay their frames as painted and turn about their hinge barrel (director; supersedes D-054's fitting)
**The problems the director saw:**
- **Hall:** D-054 scaled the door to the frame's opening. That left the frame's painted hinge plate showing beside a door that was too small.
- **Office:** the door turned about its body edge, so the hinge strap swung through the jamb.

**The fix:** the door is now laid over the frame as painted, because the two paintings are in register. It is drawn just in front of the frame and turns about its hinge barrel.
- **Per-door file:** `<room>_door_<n>.json` gives `hinge`, the barrel's x in the door painting, and an `offset` [x, y] in door pixels that lines the barrel up with the frame's hinge. Both were measured from the paintings:
  - hall: hinge 20, offset [0, 0]
  - office: hinge 30, offset [48, 0]
- **Defaults:** a door without the file turns about x = 0, with no offset.
- **Removed:** the opening and door-body detection.

## D-056 — Hit-stop on punches and kicks
- **Decision:** when a strike lands, she and the zombie she hit both freeze for a few ticks (`RoomSim.HIT_STOP`): punches 4, kick1 and kick2 5, kick3 and run_kick 6, any knockdown 9.
- **What freezes:** her move's clock (presses during the freeze still queue the next move) and the zombie's step. The zombie's push, stagger and fall all start after the freeze.
- **Everything else** in the room keeps running.
- **View:** both animation players pause, and the zombie shudders ±2.5 cm along the blow. Sparks, blood and sound fire on the impact tick.
- **Why:** the director asked for it, after "punches don't feel satisfying" (D-051). It gives blows weight.
- **Determinism:** the freeze lives in the sim and is part of the state hash.

## D-057 — Items and the pickup window; the BLODEX Injector
- **The first item:** the BLODEX Injector (kind `blodex`), a healing syringe on the office's broken shelving unit. Requested by the director.
  - It lies on the broken shelf at `[3.3, 0.89, 0.3]`.
  - Model: `assets/models/items/blodex.glb`, made in Forma.
- **Data:** rooms list `items` in `spec.json` as `{kind, pos [x, y, z], yaw}`. `build_room.py` copies them into `room.json`.
  - Kinds are in `game/rooms/item_kinds.gd`: the model and the translation key for the name.
- **In the room:** the item's model is drawn live over the backdrop, depth-tested against it, with a soft pulsing glint (`item_view.gd`).
- **Picking up:** pressing INTERACT (X / A) with an item within 0.85 m, anywhere in her front half, opens the pickup window, the way the classic survival horror games do it.
  - The front-half rule exists because the cameras look on at angles.
  - She turns to face the item.
  - The room waits while the window is open.
- **The window** (`pickup_window.gd`):
  - The room dims, and the item turns in the middle of the screen.
  - The text reads "Found a BLODEX Injector. Pick it up?" with YES / NO.
  - Left / right choose and INTERACT settles it.
  - The right stick turns the model. That is view-only: the directions already choose YES / NO. Untouched, it spins slowly.
- **The result:**
  - YES adds the item to `inventory` and it is taken for good in that room, like `killed`.
  - NO leaves it where it is.
- **Not yet:** healing. The player has no health yet. No sounds either (after D-054).

## D-058 — The design editor (web) and what the rooms gained for it
- **The editor:** a web design editor in `editor/`, as the director asked, modelled on HeroAR's. It has two halves:
  - **The world map:** 2D, rooms placed by `assets/rooms/world.json`, with door links drawn and broken ones flagged.
  - **A 3D room editor:** three.js with gizmos, undo, three views (orbit, top, through a camera) and three shadings (clay, flat, lit). Lit uses real-time point lights.
- **The stack:** Node `http` (tsx), React 18, Vite 5, Tailwind 3, three 0.169.
- **Data:** `spec.json` stays the source of truth.
  - The server checks every write (`shared/schema.ts`), writes it atomically and keeps the old file in `editor-backup/`.
  - It derives `room.json` the way `build_room.py` does; a test holds them equal.
- **Rooms gained:**
  - **Props:** `shape: "cylinder"` (a 12-sided footprint), `rot` (yaw), `model` (a `.glb` the game draws live, not painted) and `interact` (X next to it raises an `interact` event).
  - **`enemy_areas`:** `{poly, kinds, count}`. Zombies are placed at seeded random spots inside the area, clear of scenery, of each other and of her entry. The seed is the room plus the number of visits, so play stays deterministic.
  - **`glass_areas`:** see-through boxes that go only into the glass mask.
  - `build_room.py` learned all of these too, so Blender stays a fallback.
- **Backdrops:** they render in the browser.
  - Each camera gets a greybox to paint over (flat colours, for prompting), a packed planar depth image, and the glass mask with the depth behind the glass.
  - Depth parity with Blender is checked: at least 99.97% of pixels are within 1 cm.
  - Paintings are uploaded as `cam_<id>_paint.png`.
- **Access:**
  - **On this PC:** no sign-in, since a loopback request with no proxy header is trusted.
  - **Elsewhere:** Google sign-in. The server verifies the ID token and checks the email against `EDITOR_ALLOWED_EMAILS`, then sets a signed HttpOnly cookie.
- **Sync:** pull, and commit and push, limited to `assets/rooms` and `assets/models/{props,items}`. The NAS clone pushes with a deploy key.
- **Hosting:** the NAS deployment at web.phoenixfox.net is a later step, and it needs the director's go-ahead.
- **Repo:** pushed to the private repo `darkphoenixfox/GhostRelay` (the director's call).

## D-059 — Doors stay in their room (editor)
- **Rule:** a door zone's points must lie on the room's floor or at most `DOOR_MARGIN` = 0.1 m past its outline, so a door can straddle a wall but not leave the room. The director asked for this. 0.1 m is half of the 0.2 m walls `build_room.py` builds. The existing doors end exactly on their wall line.
- **While dragging:** the handle stops at that limit. A whole zone keeps its shape and goes as far as it can along the move; a single corner is pulled to the nearest allowed spot.
- **Every other edit:** typed numbers, duplicates, and floor changes that leave a door outside are put through the same check before they enter the undo history.
- **Code:** `editor/shared/schema.ts` (`doorPointOk`, `constrainDoorZone`), unit-tested and checked end to end.

## D-060 — Rooms are reshaped on the map (editor)
- **Where:** the director asked to edit a room's shape and size on the 2D map. Selecting a room there shows handles on its floor.
- **Editing:**
  - Drag a corner, or drag a wall to move it in or out along its own normal, in 10 cm steps.
  - Double-click a wall to add a corner. Delete removes the selected corner.
  - A Size field (w, d) stretches the floor about its middle.
- **Checks:**
  - A shape that crosses itself, repeats a corner or is under 1 m² is refused.
  - Doors follow their wall in (D-059).
  - Spawns, enemies, items and props left off the floor are listed as warnings, not moved.
- **Saving and undo:** the map has its own undo and one Save, which writes the reshaped rooms' specs (and their `room.json`) and `world.json`.
- **Code:** `floorOk`, `withFloor`, `offFloor` in `shared/schema.ts`.

## D-061 — The editor looks and works like a 3D tool
- **The kit:** at the director's request, following HeroAR's editor kit (Card, Slider), `client/src/ui.tsx` gives:
  - collapsible sections with icons
  - sliders with value fields and end words for bounded values (glow, roughness, light power/energy/range, field of view, turns, counts, wall height, picture opacity)
  - Blender-style drag-to-scrub number fields with x/y/z axis colours, which also take typed arithmetic
  - icon switches, segmented icon buttons and colour swatches
- **Layout:** an icon toolbar with tooltips and keys, an outliner with an icon and a + per group, a properties panel and a status bar.
- **Undo:** while a slider or field is dragged, the view follows live without entering the undo history. Letting go makes one undo step.

## D-062 — Auto-save when switching between the map and rooms (editor)
- **Default:** at the director's request, auto-save is on. Leaving a room or the map saves its changes first. That covers the header Map button, Edit in 3D, double-clicking a room, "Doors lead to" and back/forward in the browser.
- **If saving fails:** the view stays open and shows why.
- **The switch:** an "Auto-save" switch in the header, remembered in the browser's localStorage. When it's off, leaving with unsaved changes asks in the page: Save, Discard or Stay.
- **On the map:** adding or deleting a room also saves pending map edits first when auto-save is on.
- **Code:** the open view registers what is unsaved and how to save it (`client/src/nav.ts`), and `App.go()` is the only way views switch.

## D-063 — New things start as squares on the floor (editor)
- **The bug:** new doors (and areas, zones and props) used to be centred on the floor's centroid. An L-shaped room's centroid lies off its floor, so a new door there had its corners pulled in one by one (D-059) and stopped being square.
- **Now:** at the director's request, everything new is placed at the 5 cm grid spot nearest the floor's middle where a 1 m square fits wholly on the floor. Wholly means its corners and middle are on it, with no inner corner of the room inside it.
- **Shape:** new doors, enemy areas and camera zones are axis-aligned squares of their usual size, moved to the nearest spot where they fit.
- **Code:** `fitSquare`, `squareFits`, `squareAt` in `shared/schema.ts`.

## D-064 — Show/hide each kind of thing in the 3D view (editor)
- **The switches:** at the director's request, a switch bar at the viewport's top right has one icon per kind: props, cameras, camera zones, lights, doors, spawns, enemies, enemy areas, items and see-through areas.
  - A hidden kind is struck through.
  - An eye button at the end shows or hides them all.
- **Hidden things:** not drawn and not clickable, but the selected thing always shows, so it can still be edited from the outliner. Hiding lights hides only their markers; the Lit view still uses them.
- **Scope:** the choice is kept in the browser, and it never affects the exported backdrops.
- **Replaced:** the old "zones" and "cameras" toolbar switches.

## D-065 — Unpainted cameras draw the room live; the game opens on the "start" spawn
- **Live greybox:** at the director's request, a camera without a painting (`cam_<id>_paint.png`) no longer needs exported images. The game draws the room live (`game/view/greybox.gd`, `greybox.gdshader`):
  - checkered floor, inward walls and ceiling, and the props as boxes and 12-sided cylinders
  - colours and glow from the room's `spec.json`, shaded by a fixed light, with see-through props as faint glass
  - characters are hidden behind it by real depth, pushed back 3 cm like the painted backdrop's, so the shadow catcher still draws her shadow on it
- **Painted cameras** keep the painting with its depth and glass images.
- **Exports:** `spec.json` is now read at run time, so future export presets must include `*.json`.
- **Starting room:** with no `--gr-room`, the game opens on the room that has a spawn called `start`, which the director sets in the editor. It falls back to the hall.
- **Tests:**
  - The sim tests play frozen copies of the hall and office (`tests/fixtures/rooms`, through `RoomData.fixtures`), so editing the real rooms can't break them.
  - The room check requires images only for painted cameras.

## D-066 — Snap to objects, duplicate anything, resize areas by their sides (editor)
All three at the director's request.
- **Snap to objects** (magnet button, on by default and remembered; the grid snap moved to its own grid button):
  - While a thing is moved, its sides and middle catch on other props' sides and middles and on the walls that run along x or z. The catch distance is 15 cm, and pink guide lines show what it caught on.
  - Its base settles on the floor or on the top of a prop under it, so boxes stack and items sit on furniture.
  - Corners of zones catch the same way.
  - Code: `shared/snapping.ts`.
- **Duplicate:** works for every kind, now including cameras (the next free camera letter, since it names the image files) and spawns (a free `<name>_2`).
  - Names and ids stay unique, and the copy lands 0.5 m away.
  - There is a Duplicate button in the Properties header and one on each outliner row when hovered, besides Ctrl+D.
- **Sides:** a selected zone (floor, door, enemy area or camera zone) shows a bar at the middle of each side. Dragging a bar moves that whole side in or out along its normal, both its corners together. A door's corners are still kept in the room (D-059).

## D-067 — Her figure on the spawn points, for framing cameras (editor)
- **The figure:** at the director's request, every spawn shows the game's character in the editor, in every view including through a game camera. It is the kunoichi `full.gltf`, at the game's scale (1:1, as `body.gd` loads it), standing on the spawn and facing its way.
- **Pose:** frozen in the `idle0` pose from `fighter.glb` (the director's pick).
- **The switch:** a person icon in the viewport's corner bar hides it (D-064). Clicking the figure selects its spawn.
- **Checked:** against the game at the office's `from_hall` spawn through camera a, she stands at the same spot at the same size.
- **Asset route:** the server serves assets by path (`api/files/<path>`), so a `.gltf` finds its `.bin` and textures.

## D-068 — Props move with the gizmo; painted scenery can be locked (editor)
- **The gap:** props had no move gizmo (only their typed fields), so the director couldn't place a duplicated piece of furniture in another part of a room.
- **Now:** a selected prop moves, turns and resizes with the gizmo like everything else, and snaps to objects (D-066).
- **Locking:** at the director's request, a prop can be locked (`locked: true`, editor only, never written to `room.json`) when it is painted into a backdrop and must stay where it is.
  - A padlock on each outliner row locks one prop; the padlock in the Props header locks or unlocks them all.
  - A locked prop can be selected and duplicated, and the copy comes out unlocked, free to place elsewhere. It has no gizmo, its fields are greyed out, and it can't be deleted.
  - Unlock it from the banner in its properties. Locking is one undo step.

## D-069 — Cameras can aim at the middle of their zone (editor)
- **The switch:** at the director's request, a camera has an "Aim at the middle of its zone" switch (`aim_zone`, editor only, not written to `room.json`).
  - **New cameras:** on by default.
  - **Existing cameras:** left off, so their hand-set aim and the paintings made from it stay as they are.
- **When it's on:**
  - The look-at point's x and z follow the zone's area centroid on every edit, including moving or reshaping the zone.
  - The server applies it on save too, so the saved `look` always matches.
  - Only the look height is set by hand: a slider, or the look-at dot, which then only moves up and down.

## D-070 — The export shows where the backdrops went (editor)
- **The panel:** at the director's request, after Export the Backdrops section shows the folder the images were written to, as the full path on the machine the editor's server runs on.
  - A copy button copies the path.
  - Each exported file is listed as a link that opens the image, and the `cam_<id>.png` files are marked "paint over this".
- **Where the path comes from:** the server's checkout root, which `api/me` already gives to signed-in users.

## D-071 — Greybox floors are a plain colour, not tiles
- **Why:** the 1 m checker on greybox floors made the AI painter turn every floor into tiles (the director's finding).
- **Now:** the floor is a flat colour like the boxes, in the editor's view and exports, in the game's live greybox (D-065) and in `build_room.py`.
- **Setting it:** select the Floor in the outliner; its colour is now there as well as in the room's settings. The floor you want is named in the painting prompt instead.
- **Existing images:** the exported greyboxes already in the repo keep their tiles until they are exported again.

## D-072 — Gradient shading for greybox exports (editor)
- **Why:** the director's idea, so the AI painter reads the depth of walls, floor and objects better than from flat faces.
- **What it does:** a "Gradient shading" switch by the Export button (on by default, remembered in the browser). When on, each camera's greybox has:
  - distance fog from 1 m out towards near-black, so the farthest corner ends about 60% darker;
  - a lamp at the camera that falls off with distance.
  Walls and floor then shade smoothly from near to far, and near objects stand out.
- **Preview:** the Camera view shows it as the export will render it.
- **Unchanged:** only the colour greybox. Depth, glass and behind images are not affected; depth still matches Blender's.

## D-073 — Paintings can be JPG/JPEG and any size (editor)
- **Formats:** the painting upload takes PNG, JPG and JPEG.
- **Conversion:** the browser converts anything that isn't a 1920×1080 PNG into one, scaling with high-quality smoothing. Image generators like Gemini often return larger 16:9 images (e.g. 3840×2160), and these scale down cleanly.
- **The game is unchanged:** it still reads `cam_<id>_paint.png`.
- **Status message:** says what was converted or scaled, and warns when the image isn't 16:9 (it is stretched to fit, so check it in the Camera view).

## D-074 — Held direction across a cut: a 10° / 0.2 s rule, from the analog stick
- **The rule (director):** holding a direction through a camera cut still keeps the old camera's directions. Now they are kept until one of two things happens:
  - the stick turns more than 10° within 0.2 s (`HOLD_DEG`, `HOLD_TICKS` = 12 ticks);
  - the stick is let go.
  A small wobble or a slow drift no longer takes the new camera's directions.
- **The input:** the sim's input was 8-way only, so any change was a 45° step, and a wobble across a diagonal boundary reset the hold. The tick's bitmask now also carries the left stick's angle when it is past the dead zone: an `ANALOG` bit plus 8 bits, 256ths of a turn (about 1.4°).
- **Unchanged:**
  - The direction bits are still set, so movement stays 8-way and everything else reads input as before.
  - Keyboard and D-pad have no analog angle. Their 45° steps always count as a quick turn, as before.
- **Determinism:** the recent angles are part of the sim state and hash.

## D-075 — Door sequences set up in the editor: paintings, fit, hinge, and how the door opens
- **The director's request:** each door's frame and door paintings set in the editor, a visual way to place the door on the frame and position its hinge, and a choice of door types.
- **Data:** a door gets `look: {type, offset, hinge}` in `spec.json`, carried into `room.json`. It replaces `<room>_door_<n>.json` (D-055) for that door.
  - **Types:**
    - `swing`: on hinges. A hinge right of the painting's middle swings the other way, still toward the camera.
    - `slide_up`, `slide_down`, `slide_left`, `slide_right`.
  - **Adding a type:** new kinds of doorway are added to `DOOR_TYPES` and `door_scene.gd`.
- **Paintings:** `door_<door id>.png` and `door_<door id>_frame.png`, named by the door's id so reordering doors can't mix them up.
  - The older `<room>_door_<n>` paintings and their fit files still work until replaced.
  - Uploads take PNG, WebP or JPG; JPG is converted, and warned about because it has no see-through parts.
  - The server writes the Godot import settings.
- **Editor:** the door's "Door sequence" section has:
  - the type dropdown
  - Frame… and Door… uploads
  - a fitter: the door drags onto the frame, and a cyan hinge line drags onto the barrel
  - an "Open" slider that previews the movement as the game plays it
  - pixel fields for fine-tuning
- **Game:** sliding doors sit just behind the frame and slide their own size away. The door is clipped to the frame painting's rectangle (`door_quad.gdshader`), so it vanishes behind the wall.
- **Editor test fix:** the browser test waits for the "✓ saved" marker instead of the status text, which could still show the previous save. That race made a check fail now and then (seen in D-069).

## D-076 — Backdrops open from the toolbar as a floating window (editor)
- **The change:** at the director's request, the Backdrops section left the properties column. A "Backdrops" button at the end of the main toolbar opens it as a floating window under the button. Esc, a click outside, or its × close it.
- **Inside:**
  - the gradient-shading switch and Export
  - each camera's grey, depth and painted state
  - a **Paint** upload button per camera, so the Camera view no longer has to be on that camera
  - the exported folder and files (D-070)

## D-077 — Cameras and lights lock too (editor)
- **The change:** at the director's request, cameras and lights can be locked like props (D-068): a padlock on each outliner row, a lock-all padlock in the Cameras and Lights headers, and a banner with Unlock in the properties. A locked one can't be deleted; a duplicate comes out unlocked.
- **What stays editable**, because it doesn't change the painting:
  - **A locked camera:** position, aim, field of view and id are frozen; its zone (where it is in use) stays editable. Aiming at its zone (D-069) stops while it is locked, so moving the zone never re-aims it.
  - **A locked light:** position, colour and greybox power are frozen; its in-game energy and range stay editable.
- **Saving:** `locked` is kept in `spec.json` only, never in `room.json`.

## D-078 — Paste images with Ctrl+V (editor)
- **What a paste does:** at the director's request, Ctrl+V with an image on the clipboard uploads it to what is selected:
  - **A camera:** its painting, converted and scaled like an upload (D-073).
  - **The Camera view with nothing selected:** the painting of the camera it shows.
  - **A door:** its frame or door painting. A "Ctrl+V pastes into: Frame | Door" switch in the Door sequence section picks which. It starts on whichever is missing, and moves to the door after the frame is pasted.
- **Text pastes are untouched,** so fields still take pasted text.
- **Test aid:** the browser test now prints the line a failure came from.

## D-079 — Transparency for pasted door paintings; drag and drop
- **The finding:** the director's pasted PNGs from Photoshop showed white backgrounds. Photoshop on Windows puts only a flattened 24-bit bitmap on the clipboard, plus private formats that other apps can't read. It offers no PNG, so every browser gets transparent pixels as white. Checked on the director's clipboard.
- **Pasting door paintings:** a frame or door image that is fully opaque, with a mostly white border, gets its white background back as see-through.
  - **The fill:** white (every channel ≥ 248) connected to the image's border is cleared. For a frame, white connected to its middle (the opening) is cleared too.
  - **Edges:** the one-pixel rim beside the cleared area is un-blended from white, so edges don't halo.
  - **What stays:** white enclosed by the painting, such as highlights.
  - Camera paintings are never keyed.
- **Drag and drop, for real transparency:** a PNG file (e.g. Photoshop's Quick Export as PNG) can be dropped on the door fitter (it goes where Ctrl+V would), on the Frame… or Door… buttons, or on a camera's Paint button. Dropped PNGs keep their own alpha.

## D-080 — Door size on the frame; the hinge stays put; swinging doors no longer clipped
- **Door size:** at the director's request, a door's look has a `scale`, its size over the frame (1 = as painted). It is set with a "Door size" slider (25–200%) or by dragging the door's corner square in the fitter.
  - **The hinge stays put while sizing (director):** a swinging door grows from its hinge, its height from the top. The corner square sits on the free edge: bottom-right when hinged left, bottom-left when hinged right.
  - **Sliding doors** keep their top-left.
  - **Units:** the offset is in frame pixels; the hinge stays in the door painting's pixels.
  - **Off the frame:** the fitter's handles sit in an unclipped layer, and the corner square stays inside the fitter even when the door's corner is off the frame, so it can always be grabbed.
- **Fix:** D-075 clipped every door to the frame painting's rectangle. A swinging door's free edge opens out past the frame's edge, so it was cut along a straight line (seen by the director). Only sliding doors are clipped now.

## D-081 — Gradient shading in the game's live greybox
- **The change:** at the director's request, unpainted cameras (D-065) draw the room with the same depth cues as the editor's gradient exports (D-072), to help with getting around before a room is painted:
  - surfaces fade toward near-black with distance from the current camera, the farthest corner about 65% darker;
  - a lamp at the camera lights what faces it, falling off with distance.
- **How:** `greybox.gd`'s `aim()` gives every surface's shader the distance from the camera to the room's farthest corner on each cut.
- **Found on the way:** an early version used `return` in the fragment shader, which Godot rejects. The shader then fell back to plain grey without an error in the screenshots. The test run reports it, so watch for "SHADER ERROR" in the test output.

## D-082 — A swinging door shows its other side's painting
- **The change:** at the director's suggestion, when a swinging door turns past edge-on, its back face shows the door as painted for the room it leads to: the door there that leads back here, nearest her arrival spawn if several do (`RoomData.door_back`).
- **Orientation:** the back face samples that painting with U flipped, so it reads as painted and its hinge lands on this side's hinge.
- **Fallback:** with no painting on the other side, the back stays as before: this side's painting.
- **Sliding doors** never show their back.
- **Dev fix:** `--gr-room=<room>` without `--gr-spawn` now starts at the room's first spawn when it has no "start" spawn. The hall lost its "start" when the director made the start room.

## D-083 — Fix: Commit & push from the editor
- **The failure:** the editor's Commit & push always failed, and the director saw only "command failed".
- **The cause:** the editor commits a fixed list of paths, and `assets/models/props` doesn't exist until a prop model is uploaded. Git refuses an `add` that names a missing path.
- **The fix:**
  - Only the paths that exist are used.
  - The pull before the push autostashes, so other local changes don't block it.
  - Errors carry git's own message, shown in red and readable in the sync bar.
- **Test:** a unit test pushes to a scratch repo with no props folder and an unrelated local change, and checks a bad remote reports git's message.
- **Game test:** it now accepts either name for the office's door painting, since the director replaced `office_door_1` with `door_to_hall`.

## D-084 — Camera cut cooldown
- **The rule (director):** after a camera cut, the camera can't cut straight back to the one it left for 1 second (`CUT_COOLDOWN` = 60 ticks). If she is still in the old camera's zone when the second is up, it cuts then. Stepping back and forth over a zone edge no longer flickers.
- **Cuts to a third camera** still happen at once, so she can never walk off screen into a zone the cooldown is holding back.
- **Determinism:** `prev_cam` and `cut_cool` are sim state, in the hash, and reset on entering a room.

## D-085 — The lab tutorial: locked doors, the keypad, reading, messages
- **The brief (director):** she wakes in a glass pod in a test lab (the `start` room). The lab has two doors: a PIN door to the hall, and a keycard door. The PIN is on a glass phone on a nearby desk (the tutorial for finding codes in the environment). The keycard is on the office desk at the other end of the hall.
- **Locks:** `door.lock` in `spec.json` is either `{kind: "pin", code}` (3 to 8 digits) or `{kind: "item", item}`, set in the editor's door Lock section. Once opened, a door stays unlocked for good: `unlocked` (room id → door ids) is sim state, in the hash.
  - **Keycard door:** without the item, X says what it needs (`LOCK_NEEDS`). With it, X unlocks it and says so (`LOCK_USED`); the next X goes through.
  - **PIN door:** X brings up a 3 × 4 keypad (1-9, EXIT, 0, DEL). Directions move the highlight, which wraps, and X presses a key. When the code is as long as the door's, it is checked: wrong flashes red and clears; right unlocks and says `LOCK_OPEN`. EXIT, or a strike button, leaves.
- **The code:** `7193`, an unremarkable code chosen by Claude as the director asked. It is editable in the door's properties.
- **Windows:** the keypad (`keypad_window.gd`), a message box (`message_window.gd`), and reading in the pickup window. Each pauses the room, like the pickup window (D-057).
- **Reading:** an item can show text, `items[].read`. The device turns above its text; X closes it. The text is the director's own writing, so it is room data, not a `tr` key. The phone holds a placeholder until the director writes it.
- **Content:**
  - **The lab:** her pod (spawn `start` inside it), two broken pods, a desk with two monitors, a computer bank, the phone's desk, the PIN door on the east wall (the existing `door1` → hall), and the keycard door (`to_storage`) on the north wall. Camera b looks at the pods.
  - **`lab_storage`:** a greybox stub room behind the keycard door, to be shaped later.
  - **The office:** the keycard sits on the desk.
  - **Models:** the keycard and glass phone are Forma models; their sources are in `tools/models/`.
- **Dev:** `--gr-pos=x,z,yaw` now also turns her.

## D-086 — The inventory
- **The slots (director):** a belt with 5 units of storage, plus a handgun slot, a melee weapon slot and a utility item slot.
- **Belt rules:** an item takes 1 or 2 units of the belt, and items of the same kind stack.
- **Per kind** (`item_kinds.gd`): `slot` (belt, handgun, melee or utility), `size` (1 or 2) and `stack` (most per stack).
  - The BLODEX Injector is 1 unit, up to 3 a stack.
  - The keycard is 1 unit, 1 a stack.
- **Picking up:** an item goes onto a stack of its kind that has room. Otherwise it starts a new stack if its units are free, or fills its empty gear slot.
- **No room:** a message, and the item stays where it lies (`INV_NO_ROOM`, or `INV_SLOT_FULL` for a gear slot).
- **The sim:** `belt` ({kind, count} stacks) and `gear` are sim state, in the hash. Locks check `carries(kind)`.
- **Not yet:** an inventory screen (viewing, using, dropping), swapping a full gear slot, and stack sizes for future kinds. These wait for the director's calls.

## D-087 — Items are collectible or interactable
- **The choice (director):** each item says whether it is collectible (it goes to the inventory, the default) or only interactable (it stays where it is): `items[].mode` = `"collect"` | `"interact"`. The editor has a Collectible / Interactable switch for it.
- **Interactable items:** X looks at the item and shows its text, if it has any (`read`, D-085). The text is optional.
- **Supersedes** the "read, not picked up" toggle of D-085: an item's text no longer decides whether it stays.

## D-088 — The reading view, and the lab code
- **The sequence (director):** walk to the phone and press X. The phone's model turns on the left, the editor's text is on the right, and "Press X to exit" sits below.
- **Markup:** `_between underscores_` in the text is what is written on the thing itself, shown in cyan, because the pixel font has no italics.
- **The phone's text** is the director's, corrected for tone and grammar. The lab door code is now **2142**, the code the text gives; it supersedes the 7193 of D-085.

## D-089 — The terminal screen: map, notes, inventory
- **The mockup (director):** a cyan terminal frame with MAP, NOTES and INVENTORY tabs; her portrait with STATUS and a pulse line; a tactical minimap; the equipped weapon; weapon and melee slots; 5 belt slots; a description bar; button hints. START opens it (director).
- **The layout** follows the mockup in a 1920 × 1080 frame scaled to fit the window (`game/view/terminal_screen.gd`). The director's utility slot (D-086) sits beside the handgun and melee slots. A 2-unit item spans two belt cells, and stacks show their count.
- **Live, not painted:**
  - The portrait is her own model, with the camera following her head bone. Her idle is a crouched guard.
  - The item icons are their models, tilted toward the camera; the selected one turns.
  - The maps draw the rooms she has visited from their floors, placed as the editor's world map places them, with an arrow where she stands.
  - The pulse line animates.
- **Not real yet:** STATUS stays FINE and the pulse at 72, because there is no health yet.
- **Controls** (pad, keyboard):
  - The stick or D-pad moves the cursor between the gear row and the belt.
  - A equips the handgun or melee weapon (toggle), or says the item can't be used here.
  - X (combine) says there is nothing to combine yet.
  - Y examines: the model turns beside its description.
  - B or START leaves. LB / RB switch tabs.
  - New input bits above the analog bits: CANCEL (B, Backspace / B key), TAB_L (LB, Q) and TAB_R (RB, E). RB also runs outside the menu.
- **Notes:** everything she has read is kept, by room and item, and shown in NOTES with its text.
- **The sim** holds the menu, tab, cursors, examine flag, `equipped` and `notes`, all in the hash. The room waits while the screen is up.
- **Dev:** `--gr-give=blodex,keycard` puts items in her inventory.

## D-090 — No room for an item
- **The rule (director):** pressing X on an item with a full belt shows the item and "My belt is full. I'll need to make some space before picking this up." X closes it and the item stays. Supersedes the plain message of D-086.
- A full gear slot gets its own line (`INV_SLOT_FULL`).

## D-091 — The keypad, after the director's mockup
- **Layout:** a cyan-framed glass panel with 1-9, `*` 0 `#`, then CANCEL, CLEAR, OK. Corner brackets are on every key and the selected key is lit. The hints read A SELECT DIGIT, X CLEAR, B CANCEL, OK CONFIRM CODE.
- **The code is checked on OK,** no longer when enough digits are typed (supersedes D-085). Up to 8 characters can be typed. X clears and B leaves.
- **Added to the mockup:** a slim readout above the keys shows what has been typed. The mockup had none, and without it the player can't see their input.

## D-092 — Moving things in the camera view
The director asked to move things from a camera's point of view, to line them up with the painted backdrops.
- **The gizmo works through a camera.** Click a thing in the view, or in the outliner, and drag its arrows. The pointer is read inside the letterboxed 16:9 frame. You can't move the camera you're looking through.
- **What shows.** The game's live items always show in the camera view, and so does the selected thing. Zones and other markers stay hidden, so the view still matches the game.
- **The painting is drawn in the 3D view,** over the room and under the gizmo, at the "Picture over the view" opacity. Before, it was an image on top of the canvas, which hid the gizmo.
- **Arrow keys nudge the selection in every view:** 1 cm a press, 10 cm with Shift. Directions are as seen on screen: Up moves away from the camera, Left and Right move across. Page Up and Page Down raise and lower it. Things that stay on the floor ignore Page Up and Page Down.

## D-093 — Neon frosted-glass windows (the director's concept)
The director sent a concept for game messages: rounded corners, a frosted-glass background and a neon frame. They asked for the same look on the inventory window.
- **One panel for every window** (`game/view/neon_panel.gd`, shader `neon_glass.gdshader`).
  - **The glass:** the room behind is blurred from the screen texture, darkened and greyed.
  - **The frame:** a rounded neon tube with a white-hot core and a soft glow outside it.
  - **Two looks:**
    - BIG has an inner pane with a thin light edge and small clips on the tube. It's used for message boxes and the terminal window.
    - SMALL has a thin tube and a faint glow, with no clips. It's used for the panels inside a window.
- **Message box:** a BIG panel across the foot of the screen, with the text centred and X / A at the bottom right. The room is no longer dimmed behind it.
- **Terminal screen (D-089):**
  - The whole window is a BIG panel. Its panels are SMALL.
  - Slots and tabs are see-through cells on the glass.
  - The full-screen dimming is gone.
- **Not restyled yet:** the keypad and the pickup and reading windows keep their own look.

## D-094 — Paste a painting by pointing at its camera's Paint button (editor)
The director asked to choose which painting a paste replaces by hovering over the Paint button next to that camera.
- **Ctrl+V while pointing at a camera's Paint button** in the Backdrops window replaces that camera's painting, whatever is selected. A selected door doesn't take the paste then.
- **Otherwise, as before (D-078):** a selected camera's painting, or the camera view's painting when nothing is selected, or a selected door's frame or door.

## D-095 — The pickup and reading windows in the neon glass style
The director asked for the frosted window style (D-093) on the item pickup screens too.
- **The window:** the pickup window (D-057), with its reading (D-085) and examine views, is a BIG neon glass panel covering 90% of the screen. Before, it was a dark dim over the room.
- **Text colours:** the unchosen YES / NO and the "Press X to exit" hint are a light grey-blue, readable on the glass. The hint sits inside the frame.

## D-096 — The keypad in the neon glass style
The director asked for the keypad (D-091) in the neon glass style (D-093) too.
- **The panel:** a BIG neon glass panel. Its inner pane stands in for the mockup's inner frame, and the clips replace the bright corner caps. The room is no longer dimmed behind it.
- **The keys:** see-through cells on the glass, with their corner brackets. The selected key is lit, as before. The readout stays a dark screen above the keys.
- All the game's windows now share one look: messages, the terminal, pickup, reading and examine, and the keypad.

## D-097 — A camera locks when its painting is uploaded (editor)
The director moved a painted camera by mistake: they edited its zone, and "aim at the middle of its zone" (D-069) re-aimed it. The game then looked from a different angle than the painting and its depth, and she seemed to walk into a wall.
- **Uploading a camera's painting locks that camera** (D-077), by file, paste or drop. Unlock it to re-frame. The status line says so.
- **Lab camera c:** its aim is back to the one it was exported with, (-2.984, 0.6, 0.352). Aiming at its zone is off, and it is locked.

## D-098 — The game window remembers its size and position
The director asked for the game to remember its window size and position.
- **Saving:** a `WindowMemory` autoload saves position, size and maximised to `user://window.cfg`, 0.75 s after the window stops moving or resizing, and on close. A maximised window keeps the windowed size to come back to.
- **Restoring:** it happens at start, unless the saved place is no longer on any monitor (at least 100 px of the title bar must be on a screen) or the size is nonsense. In those cases the window keeps the default.
- **Dev runs leave it alone (D-009).** Dev and test runs (`--press`, `--screenshot`, `--window-size`, `--dev-screen`, `--dev-offscreen`, or headless) neither read nor write it. `--window-file=<path>` points it at another file, for checking it.

## D-099 — Camera cuts: steer in the old directions, ease into the new ones (supersedes D-074's 10° rule)
The director found that after a camera cut she would suddenly walk a different way. Under D-074 any steer of more than 10° within 0.2 s (and any key change on keyboard or D-pad) took the new camera's directions at once, so her walk jumped by the angle between the two cameras.
- **Small steers stay in the old camera's directions.** `HOLD_DEG` goes from 10° to 60° (still within `HOLD_TICKS`, 0.2 s). A slower or smaller turn steers her current path. Only a flick of more than 60°, or letting go, takes the new camera's directions. On keyboard and D-pad a diagonal (45°) steers; a key 90° or more away hands over.
- **The handover is a turn, not a jump.** When a flick takes the new camera's directions, her walk turns from the way she was going to the way the stick now points at 12° a tick (`EASE_COS`, `EASE_SIN`, constants: no trig in the sim): half a turn takes 0.25 s. If the stick already points where she is going on the new screen, nothing changes. A fresh push from standing is not eased.
- **The hold is followed every tick** (`_track_hold`), also during attacks, windows and doors. Before, it was only followed while walking, so letting go and pushing again during an attack could keep the old camera's directions.
- **The catch, accepted:** while the old directions hold under a camera facing nearly the other way, steering is mirrored on screen until the stick is flicked or let go.
- **Determinism:** `ease`, the last walk direction and its tick are sim state, in the hash, and reset on entering a room.
- **`--gr-input`** now also shows the camera on screen, the camera whose directions the stick follows, and when her walk is turning.
- **Editor warning (harsh cuts):** a camera's panel warns when another camera's zone adjoins its own (within 0.25 m) and the two face more than 120° apart (`harshCuts` in `shared/schema.ts`). Today that flags hall a/d, office a/b and lab a/c. It is advice only: nothing is blocked.
- **Tests:** a 40° steer after a cut keeps the old directions; a flick hands over with no step over 12°; the keyboard diagonal; letting go during an attack; the editor's check, in its unit and browser tests.

## D-100 — Hand-painted glass masks: `cam_<id>_glassmask.png`
The director asked for a way to say which areas of a view are glass after the room is built, with a 2D greyscale PNG.
- **The file:** `assets/rooms/<room>/cam_<id>_glassmask.png`, the size of the painting. Black is solid. The lighter a spot, the more a character behind it shows through (blurred and cool, as in D-042).
- **It adds to the built glass.** The build's `cam_<id>_glass.png` and `_behind.png` (glass props, see-through areas, the PSD's glass layer) stay as they are; the game uses whichever mask is lighter at each pixel. Exporting backdrops in the editor never touches the hand-painted file.
- **What is behind hand-painted glass:** the build knows what lies behind a glass prop. A painted mask doesn't, so there the game treats everything behind the picture's surface as open: a character anywhere behind that spot shows through. Painted over a solid cabinet, she shows through the cabinet.
- **In front of it** a character is drawn as normal, as before.
- **Editor:** the Backdrops panel has a Glass upload per camera (file or drop; PNG or JPG, scaled to 1920×1080) and a remove button. Uploading it does not lock the camera.
- **By hand:** the file can also be dropped into the room's folder; `tools/paint_imports.gd` gives it the rooms' import settings.
- **Not done:** the editor's Camera view does not preview the mask.

## D-101 — Reflections from a greyscale mask: `cam_<id>_reflect.png` (floor first)
The director asked to define which surfaces are reflective, and how much, with a 2D greyscale PNG. Of two ways offered (a true mirror image per flat surface, or screen-space), the director chose the mirror image.
- **The file:** `assets/rooms/<room>/cam_<id>_reflect.png`, the size of the painting. Black is matt. The lighter a spot, the more it mirrors the live things; white is a full mirror.
- **What is reflected:** everything drawn live on the characters' layer: her, enemies, items, live models, blood droplets. Scenery reflections stay painted into the picture.
- **How:** a second viewport shares the room's world and looks from the camera's mirror image in the floor (y = 0), drawing only that layer on a clear background. A mirrored view is left-handed, so the mirror camera's right is turned round and `backdrop.gdshader` reads its picture flipped back.
- **Where it shows:** only on pixels the depth image puts on the floor plane (within 4 to 10 cm), times the mask. A mask painted over a desk or wall does nothing yet.
- **Lights:** a camera drops lights that are off its layers, so the room's lights and the studio rig are also on `LIGHT_LAYER` (16), which the mirror camera sees. Without it the mirror image was unlit.
- **Cost:** the second viewport only runs on cameras that have a mask.
- **Look:** a slight blur (`reflect_blur`, 2 px) and `reflect_strength` in the shader, not yet per room.
- **Editor:** the Backdrops panel has a Reflect upload per camera beside Glass (D-100), with a remove button.
- **Next (not done):** walls and tabletops, by finding the flat surfaces under the mask from the depth image, one mirror view each, about 3 a camera. Curved surfaces will not reflect.
