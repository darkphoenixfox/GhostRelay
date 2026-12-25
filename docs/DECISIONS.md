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

## D-102 — Reflections behave like a real floor; the hall's floor reflects
The director asked for reflections on the hall floor, then pointed out that a real reflection is not a clean 1:1 mirror: the floor's texture and material affect it.
- **Sharp at the floor, soft above it.** The image is sharpest where a body meets the floor. It blurs with height above the floor (`reflect_blur` 1.5 px, plus `reflect_blur_rise` 5 px a metre) and fades (`reflect_fade`: about a third left at 1.6 m).
- **How the height is known:** the game tells the shader where each body stands (her and up to 7 enemies). For each floor pixel the shader follows the bounced ray to the nearest body's upright axis; the height there is the height mirrored. No extra render.
- **Viewing angle:** the image is stronger seen at a shallow angle, weaker looking straight down.
- **The painted floor shows in it,** read from the painting's brightness: fine detail (dirt, scratches, paper) breaks the image up (`reflect_grime`), relief bends it (`reflect_bend`), and the floor's colour tints it (`reflect_tint`).
- **Light, not paint:** the image mostly adds light, and hides the painted floor under it only in part (`reflect_cover` 0.85), so a dark body shows as a darker patch on a shiny floor.
- **The mask's meaning is unchanged** (D-101): the grey is how reflective that spot is. White is no longer a clean mirror.
- **The hall:** `cam_a` to `cam_d` have `_reflect.png` masks, made from each camera's depth image: the floor's pixels at grey 200, soft at the edges. They are a start for the director to repaint (puddles lighter, dry or dirty areas darker).
- **These values are in the shader for every room,** not yet per room or per camera.

## D-103 — Reflections 15% more subtle
The director asked for the reflections 15% more subtle. `reflect_strength` in `backdrop.gdshader` goes from 1.0 to 0.85, for every room. The masks are unchanged.

## D-104 — Reflective surfaces: sliders in the editor, one mask per surface
The director asked for reflection sliders in the editor, and noted that objects with different values may need their own PNGs.
- **Surfaces:** a room has up to 4 reflective surfaces. Every room has `floor`; more can be added for parts with a different look (a puddle, a metal plate). They are in `spec.json` as `reflect: [{id, strength, blur, rise, fade, grime, bend, tint, cover}]`; values left out are the defaults.
- **Values are per room, masks are per camera.** A surface's look is set once. Each camera has one greyscale mask per surface: the floor's is `cam_<cam>_reflect.png` (D-101), any other's `cam_<cam>_reflect_<surface>.png`.
- **Editor:** with nothing selected, the room's panel has a "Reflections: <surface>" section per surface with the eight sliders, and "Add reflective surface". The Backdrops panel has a Reflect upload per surface per camera.
- **Game:** it reads `reflect` from `spec.json` (not `room.json`, so the Blender builder is untouched). The backdrop shader takes up to 4 masks; where masks overlap, the values mix by how light each is.
- **Live tuning:** a running debug build re-reads the room's `spec.json` when it changes, so saving in the editor shows the new values in the game.
- **Defaults** are held equal in the editor (`REFLECT_FIELDS`) and the game (`REFLECT_DEFAULTS`) by a test. D-103's strength 0.85 is now the floor's default.
- **Still floors only:** every surface lies on the floor plane. Walls and tabletops remain to do (D-101).
- **Known rough edge:** the Backdrops panel is narrow, so the upload buttons wrap onto several lines once a room has extra surfaces.

## D-105 — Reflections on walls and tabletops; a wider Backdrops panel
The director asked for the rest of D-101: reflections on walls and tabletops, not only the floor.
- **Finding the surfaces** (`game/rooms/reflect_planes.gd`): the first time a camera is shown, the game samples its depth image under its reflection masks (every 12th pixel), works out where each sample is and which way it faces, and groups them into planes. The biggest 3 are used. A plane needs at least 2% of the masked samples. It took about 30 ms for a whole-view mask, once per camera per run.
- **One mirror view each:** up to 3 extra views (`MIRRORS`), each from the camera's mirror image in its plane. Each only runs while the camera on screen uses it.
- **Behind the mirror:** a mirror can't show what is behind it (legs under a tabletop, seen from the mirror camera below it). Each mirror view ends with a sheet (`mirror_clip.gdshader`) that clears whatever lies behind its plane, using subtractive blending. The sheets are on layers only their own mirror camera sees.
- **The backdrop** shows each mirror view on the pixels the depth image puts on its plane. Blur and fade now go by distance from that plane, so a body close to a wall mirrors sharply in it.
- **The masks and sliders are unchanged** (D-104): a mask says where and how much; the game works out which surface it is. A mask painted over a desk's front panel mirrors in that panel.
- **Limits:** flat surfaces only, 3 per camera (smaller ones are dropped); curved surfaces do not reflect. Masks changed while the game runs need a restart to be found again.
- **Editor:** the Backdrops panel is wider (34 rem, was 20), so the upload buttons no longer wrap; the hints say flat surfaces, not floors only.

## D-106 — The office's desk top reflects, for testing
The director asked for the office's desk top to be reflective, to test tabletops (D-105).
- **Surface:** the office's `spec.json` has a `desk` surface with values chosen to be easy to see, not final: strength 1.2, blur 0.5, rise 3, fade 3, grime 0.5, bend 4, tint 0.3, cover 0.85.
- **Masks:** `cam_a_reflect_desk.png` and `cam_b_reflect_desk.png`, made from each camera's depth image: the pixels on the desk's top face, white. The holo screen and whatever the painting shows on the desk are not cut out.
- **The office floor has no mask,** so it does not reflect.

## D-107 — Exploration music, out of combat
The director added a music track to play in the rooms while she is out of combat.
- **Track:** `assets/music/exploration.ogg` (3:38, looping), converted from the director's `exploration music.m4a` with ffmpeg to Ogg Vorbis at quality 5, because Godot does not play m4a. It goes through Git LFS like the other binaries.
- **In combat** means a living enemy in the room is hunting her: `RoomSim.in_combat()` is true while any enemy has `aggro` and is not dead for good. One that is down and will get up still counts.
- **Fades:** the music fades out over 1.5 s when combat starts and back in over 4 s when it ends. Faded out it pauses, so it carries on from the same place. It keeps playing through doors, room changes and the terminal.
- **Level:** -10 dB, under the sound effects (the file averages -14 dB).
- **Where:** `Audio.music(path, on)` in the audio autoload; the room view calls it each frame. The sim only answers the question; it plays nothing (D-005).
- **Not yet:** a combat track (combat is silent apart from effects), and a volume setting.
- **D-106's desk values** are the director's to tune in the editor (strength is now 0.27), so the test no longer pins them.

## D-108 — Combat music
The director added a combat theme: jump to it when an enemy detects her; when the enemies are dead or she reaches a safe area, fade it out and start the exploration theme. Supersedes D-107's silence in combat.
- **Track:** `assets/music/combat.ogg` (2:56, looping), converted from the director's `combat music.m4a` the same way as D-107.
- **Into combat:** the moment `RoomSim.in_combat()` turns true (an enemy spots her, or she hits one), the exploration theme stops and the combat theme starts from its beginning at full level. No fade.
- **Out of combat:** when no living enemy in the room hunts her, the combat theme fades out over 1.5 s while the exploration theme fades in over 4 s, carrying on from where it stopped.
- **A safe area is another room:** enemies do not follow through doors, and a room's enemies start unaware each visit, so going through a door ends combat. The change is heard when the new room loads, in the dark of the door sequence.
- **Levels:** combat -7 dB, exploration -10 dB; the combat file averages 3 dB quieter, so they play about equally loud.
- **Code:** `Audio.music(path, jump, db)` keeps one player per track; `RoomMain` picks the track each frame.
- **Open:** an enemy that is down but will get up keeps the combat theme going (D-107). No volume setting yet.

## D-109 — The zombie swipes; life points, her hit reaction, falling, and starting over
The director asked for zombie attacks, the hero reacting to them, and a life points system. They chose: life shown in the terminal only, the swipe alone for now, the game starts over when her life runs out, and their own Mixamo clips for her reactions.
- **Life points:** she has 100 (`RoomSim.MAX_HP`). Nothing on screen during play.
- **Terminal:** STATUS reads FINE above half, CAUTION above a quarter, DANGER below, in cyan, amber and red. The pulse goes from 72 BPM at full life to 132 at none, and the trace beats faster with it. Replaces D-089's fixed text.
- **The swipe** (`Zombie`): hunting her, within 0.95 m and facing her, it plays its `attack` clip at 1.3x (110 ticks). The hand is furthest out on tick 48 (0.8 s): the blow lands then if she is within 1.15 m and within 60 degrees of its front. It follows her during the wind-up, not after. 20 life points. 50 ticks pass before its next swipe. This is the pack's `attack` clip, already in its model (D-046).
- **Avoiding it:** step out of reach or round its side before tick 48, or hit it first: a hit knocks the swipe off.
- **Her reaction:** a blow turns her to face the zombie, breaks off her move, holds both for 5 ticks of hit-stop, then staggers her for 48 ticks: buttons and stick do nothing. She plays `react_high`, whose steps back (1.05 m over the whole clip) move her in the sim, like the running kick's travel (D-027), so her feet don't slide. Blood and the heavy hit sound, as for her hits on it.
- **Out of life:** she plays `fall` and stays down. Zombies finish a swipe and then stand. The room fades out from 2.5 s under SIGNAL LOST, and at 5 s (`DEAD_TICKS` 300) the game starts over from the beginning: the whole scene reloads, so everything resets. The relay into a new body is still to come (D-021).
- **Healing:** using a BLODEX Injector from the belt gives back 50 and uses it up. At full life it says so and is kept. Closes D-057's "not yet".
- **Clips:** the director's `kuno_react_high.fbx`, `kuno_react_low.fbx` and `kuno_fall.fbx` (Mixamo), baked by `make_anims.py` as `react_high` and `react_low` at 1.4x and `fall` at its own pace. `react_low` is baked but not used yet.
- **Dev:** `--gr-god` now works in the rooms: blows stagger her but take no life.
- **Not yet:** the grab bite, a limp or hurt idle when low (the director will add a standby and walk later), sounds of her own, a low-blow reaction, and any knock-on for a zombie hitting her mid-kick beyond breaking the move off.

## D-110 — Her blood is neon blue
The director asked for the character's blood, and its shaders, to be neon blue.
- **Whose:** the kunoichi's only. She is a mind in a cyborg body, so it reads as coolant. Enemies still bleed red (D-039).
- **Look:** the spray of drops is unlit so it glows in a dark room (cyan to pale blue), the mist is blue, and floor splatters run from bright cyan at the thin edges to deep blue where thick, with a brighter core (`glow` in `blood_splat.gdshader`).
- **Her pool:** when her life runs out a neon pool spreads where she falls, as a zombie's red one does (D-040).
- **Code:** `Blood.hit` and `Blood.pool` take a tint, `RED` (the default) or `NEON`.

## D-111 — No round puff on a hit
The director said the round thing that appears when a character is hit, red or blue, looks nothing like blood and breaks the realism.
- **What it was:** the "mist" of D-039: 9 to 16 soft round billboards, 0.45 m across, puffing out.
- **Now:** a fine spatter instead: 50 specks (90 on a heavy hit), each a tiny stretched drop, thrown wide and gone in under half a second. The main spray of drops and the floor splatters are unchanged.

## D-112 — Injured: how she stands and moves at DANGER
The director supplied a pack of Mixamo injury clips (`temp/kuno injured`, 20 clips) to use as needed, and said the injured idle and the injured hurting idle are `idle0` and `idle` when in danger.
- **When:** her status is DANGER (25 life points or fewer, D-109). Above that nothing changes.
- **Standing:** `idle0_hurt` (the pack's "injured idle") after any move, `idle_hurt` ("injured hurting idle") once she has stood a second with room round her, as `idle0` and `idle` work (D-029).
- **Moving:** `walk_hurt` ("injured walk" at 0.85 of its pace) and `run_hurt` ("injured run" at its own pace). She is slower: 1.015 m/s walking (1.23 healthy) and 2.3 m/s running (3.55), the clips' own strides, so her feet don't slide.
- **Fighting is unchanged:** her punches and kicks are the same clips and timings.
- **Used from the pack:** those four. The turns, backward steps, jumps and the stumble and wave idles are not used; the game turns her itself and has no backward walk or jump.
- **Dev:** `--gr-hp=N` starts her with N life points.
- **Housekeeping:** `temp/` has a `.gdignore`, so Godot no longer imports what is dropped there.

## D-113 — Clips made on another body: the bake lines up rest poses
The director saw her arms wrong in the injured clips: the crossed-arms problem the zombie had (D-047).
- **Cause:** the injured pack was made on a T-pose Mixamo body; her rig rests in an A-pose (arms 61 degrees apart at rest). The bake kept that difference, so her arms stuck out.
- **Fix:** `make_anims.py` clips marked `"align": True` first turn each of her bones to point, joint to joint, the way the clip's bone does at rest. Hands and fingers follow the forearm, because her finger bones differ from the clip's.
- **Only the four injured clips** are marked. Her other clips were made on her own rig and are baked as before, so none of their timings or travel changed.
- **Checked:** at the clip's first and last frames her upper arms, forearms, thighs and spine point within 1 degree of the original's.

## D-114 — Music 20% lower; the zombie walks and gets up 20% faster
Director's calls.
- **Music:** both tracks 20% quieter (-1.9 dB): exploration -11.9 dB, combat -8.9 dB.
- **Zombie walk:** its walk clip plays at 2.28x (was 1.9), so it moves at 0.70 m/s (was 0.59). Its feet still don't slide: the speed comes from the clip's pace.
- **Getting up:** the stand clip plays at 1.44x (was 1.2), so `RISE` is 221 ticks (was 265). The time lying before it starts to rise is unchanged.

## D-115 — She coughs blue blood in the hurting idle
The director asked for the idle where she bends down to cough some blue blood on the floor.
- **Which:** `idle_hurt` (the pack's "injured hurting idle"), played once she has stood a second at DANGER. She heaves furthest over at 1.2 s and 3.3 s into its 5.8 s loop.
- **What:** at each of those a small neon spray leaves her mouth, ahead and down, and a small splatter (16 to 30 cm) lands in front of her. They stay like other splatters (the oldest of 40 go first).
- **View only:** the sim knows nothing of it; it costs no life.

## D-116 — The UI font is Oxanium
The director found the arcade pixel font out of place in a cyberpunk game and picked Oxanium from seven candidates shown with the game's own text.
- **Font:** Oxanium, a squared technical typeface, SIL Open Font License 1.1 (commercial use allowed; the license text ships beside it). The variable font is used at weight 500 through `assets/fonts/ui_font.tres`.
- **One place:** `UI.FONT` (`core/ui/ui.gd`); every label, the pickup window and the terminal take it from there. It applies to the old street slice too.
- **Sizes:** layouts keep their sizes in multiples of 12. The smallest, 12, was readable in the pixel font but not in Oxanium, so the smallest is now 18 (item names, EMPTY, the pulse line).
- **Text is no longer all capitals:** PinPixel drew lower case as capitals; Oxanium shows the strings as written.
- **Removed:** `pinpixel.ttf`. Supersedes the font part of D-011's UI.
- **Seen:** the terminal's inventory tab. Other screens (pickup window, keypad, messages, map and notes tabs, the street slice) have not been looked at with the new font.

## D-117 — Step sounds from a pool, quieter far from the camera
The director supplied `steps.mp3` (8 s, several steps) and asked for them to be isolated, played from a pool, and to be louder near the current camera and quieter further away.
- **The steps:** 13 single steps cut at the silences (below -38 dB for 80 ms), each with a 4 ms fade in and 50 ms fade out, mono, and brought to the same peak level, because the recording's steps vary a lot (the quietest peaks at a tenth of the loudest). They are `assets/sfx/steps/step_01.wav` to `step_13.wav`, 0.17 to 0.47 s long.
- **The pool** (`Audio.register_pool`, `Audio.play_pool`): one is picked at random each time, never the same one twice running, at a slightly random pitch (0.94 to 1.06). Any sound can have a pool; steps are the first.
- **When:** as each foot lands. The landing times were measured from her baked clips (the tick each foot comes down): walk 0.40 and 1.07 s, run 0.25 and 0.62 s, injured walk four in its two-stride loop, injured run 0.07 and 0.43 s. The view plays them from the clip's position, so they stay in step with her feet. The sim is not involved.
- **Distance:** a step within 2.5 m of the camera on screen is at full level (-4 dB), and it drops 9 dB for each doubling of the distance beyond that, to a floor of -30 dB. A running step is 3 dB louder. A camera cut changes the level at once, as the listener is the camera.
- **Not yet:** the zombie's steps, different floors, and left or right panning.

## D-118 — The steps are levelled by loudness, not peak
The director heard some steps much louder than others. D-117 had brought each to the same peak, but a step with one sharp click then sounds quieter than a dull heavy one.
- **Now:** each step is scaled so the loudest 60 ms of it (its thud, as RMS) is the same for all 13. The gains range from +5 dB to +23 dB over the recording. A peak above 0.9 would be soft-limited; none needed it.
- **Side effect:** the four quietest takes (2, 3, 4 and 9) are raised over 19 dB, so any hiss in them is raised too. If one sounds noisy, drop it from the pool by deleting its file and renumbering.

## D-119 — Hands that rest on her thighs no longer sink into them
The director saw her hands go inside her legs in the hurting idle.
- **Cause:** the clip was made on Mixamo's thin-legged body. Its palms rest 4 to 6 cm from the thigh bone, which is inside her armoured thighs. Her proportions otherwise match the clip's body (arm to leg 0.548 in both), so nothing else is off.
- **Fix:** clips marked `"clear_thighs": 0.13` in `make_anims.py` keep each palm at least 13 cm from either thigh's axis: where it is nearer, the whole arm turns at the shoulder just enough to bring it out (three passes a tick). The amount changes smoothly, so there is no pop.
- **On:** both injured idles (`idle_hurt`, `idle0_hurt`). The left palm now stays at 13 cm; the right comes to 8.5 cm for a moment when it passes between the legs, where it cannot be 13 cm from both.
- **Not covered:** fingers (only the palm is measured) and the injured walk and run.

## D-120 — Button hints in the UI's style, with the device's own glyphs
The director said the terminal's hint row (coloured A / X / Y / B letters along the bottom edge) did not fit the UI, and showed Xbox letters for a DualSense.
- **One component** (`game/view/button_hints.gd`): each hint is a drawn badge (dark glass, thin neon edge, the UI's ink) and its label in Oxanium. No coloured letters.
- **Glyphs by device:** PlayStation pads get drawn shapes (cross, square, triangle, circle) and L1 / R1; other pads get A / X / Y / B and LB / RB; the keyboard gets its keys (K, J, L, BKSP, Q, E). A pad is PlayStation if its name contains DualSense, DualShock, PS3/4/5, PlayStation, Sony or "Wireless Controller".
- **Follows the device in use:** whichever was touched last, so the glyphs swap when the player moves between pad and keyboard.
- **Terminal:** the row along the bottom edge is gone. The four actions are a panel of their own under her status, beside the portrait. L1 and R1 sit either side of the tabs they switch, with no "SWITCH TAB" label; the tabs moved 60 px left to make room.
- **Keypad and messages:** the keypad's hints and the message window's "X / A" use the same component.
- **Not changed:** the pickup window (it has no button hint) and the old street slice's control text.

## D-121 — She starts without her armor; it is locked in a case
The director: she starts the game without armor and can do nothing but move until she has it back; the code on the lab's table opens a container holding it; trying to leave without it she says "I can't go around like this. Need to get my armor back first."
- **State:** `RoomSim.armored`, in the state hash. A sim has it on by default (the tests' rooms are unchanged); `RoomMain` starts a new game with it off. Dev: `--gr-room` or `--gr-armor` starts with it, `--gr-bare` without.
- **Without it:** she walks, runs, reads, types codes and opens the terminal. The strike buttons do nothing. At any door, X shows `NEED_ARMOR` and the door stays shut. Zombies can still hurt her; the lab has none.
- **Her other body:** `assets/models/characters/kuno_bare/kuno_bare.glb`, one skinned model with its own clips, shown by `ActorView` in place of the part-built kunoichi. Built by `fbx_textured_glb.py` (the Meshy FBX and its PNGs to a glb, shaded smooth: the FBX comes flat-shaded), `transfer_rig.py` (the rig of the director's Mixamo walk file) and `build_enemy.py` (`assets/source/characters/kuno_bare/build.json`).
  - It is 1 m tall as built and drawn at `BARE_SCALE` 1.7, which puts its head joint at 1.37 m against the armored body's 1.38 m.
  - Clips: `walk` and `run` are the director's Female Walk and Slow Run; `idle` is her idle0, retargeted (the director's choice).
  - Speeds from the clips' planted feet, times 1.7: `WALK_BARE` 1.256 m/s, `RUN_BARE` 2.96 m/s. Her steps sound from this body too.
  - Not covered: no hit reaction, fall or injured clips on this body. If she is struck without armor the sim reels her but the body only stands.
- **Containers:** an item with `holds` (an item kind) stays where it is and offers what it holds in the pickup window. With `lock: {kind: "pin", code}` its keypad comes first; once opened it stays open (`opened`), and once emptied (`emptied`) it says `CONTAINER_EMPTY`. Holding `armor`, taking it puts it on; it is never carried.
- **The armor case:** item kind `armor_case`, the director's `armor_container.glb`. `build_armor_case.py` reduces it from 3.57 million triangles to 60,000 and its textures to 2K PNG (Godot could not read the source's JPEG), finds the front opening by casting rays, and sets a pane of blue glass (object `glass`) just behind the frame, with faint diagonal streaks in its texture for a reflection: the game's rooms give a material nothing to mirror.
  - It blocks: a kind's `block` [wide, deep] joins the room's obstacles, and she reaches it from its faces. Quarter turns only (the sim has no trig).
  - The model's armor is part of its mesh and cannot be taken out, so once emptied the glass goes dark.
- **The lab:** the case stands by the west wall at [-4.28, -0.05], facing the room, between the empty north-west corner and the pod (the director's choice). It stands 0.43 m off the greybox wall: the painted wall's foot is nearer than the greybox's, and against the greybox wall the case looked as if it floated. It can be moved in the editor. Its code is the phone's 2142. The hall door lost its PIN lock: the armor is its lock now.
- **Editor:** an item has `Holds` and, when it holds something, `Code`. `armor_case` is in the item kinds, so the editor's 3D view shows the model.

## D-122 — A new unarmored body, with one side of its chest re-weighted
The director replaced the unarmored model (`no armor.glb`, textured, smooth) and its clips: a new Female Walk, Slow Run and an idle of its own. Supersedes D-121's model, clips, scale and speeds; the rest of D-121 stands.
- **The fault:** the director saw the right side of the chest move with the arm. Measured in the Mixamo rig: 15 chest vertices on the right carried up to 0.35 of `RightArm`; on the left, none.
- **The fix:** `transfer_rig.py --mirror-torso=Left`. After the weights are copied across, the torso's right side takes the left side's weights at the mirrored spot, Left and Right bones swapped. It covers spine to neck, inside the shoulder joints, and fades out over the last quarter of the way to the shoulder so the arm keeps its own weights. 492 vertices changed.
- **Clips:** `idle` is now the director's idle for this body (10 s), not idle0. The walk file travels; the build takes its travel out.
- **Size and speeds:** the model is 1.9 m as built; `BARE_SCALE` 0.889 puts its head joint at her 1.38 m. `WALK_BARE` 1.201 m/s and `RUN_BARE` 2.864 m/s, from the clips' planted feet times the scale.
- **Left over:** `fbx_textured_glb.py` is no longer part of this build (the new model is already a glb); it stays for the next FBX that comes with loose textures.

## D-123 — Things that stand still keep their light and shadow
The director saw the armor case's shadow change as she walked. The room lights that light the characters are directional lights aimed from the light's place at her (D-034), and the case was on the characters' layer: its shading and its cast shadow turned with her.
- **A layer of their own:** an item kind with a `block` footprint is drawn on `FIXED_LAYER`, not the characters' layer. The lights aimed at her no longer touch it, and it casts no shadow from them.
- **Fixed lights:** each room light also gets a point light at its place, lighting that layer only (`FIXED_LIGHT` 2.0 times the light's energy, its range). The camera's studio rig lights the layer too.
- **Its shadow:** a soft dark patch on the floor under and 0.3 m around its footprint, the same wherever she stands. It is not a cast shadow: it has no direction.
- **Checked:** two captures from the same camera with her 3 m apart: the case's corner of the frame is identical, pixel for pixel.
- **Not covered:** small pickups (phone, injector, keycard) are still lit by the lights aimed at her; they are too small for it to show. Her own shadow does not fall on the case, and the case is not seen in reflections.
- **Also:** the lab phone's note now reads "This month's locker code", since 2142 opens the case, not the door (D-121).

## D-124 — Room mechanics are data, set in the editor
The director: all room mechanics should be configurable from the editor. D-121's rule that she cannot leave a room without her armor was code, as were the start without armor and the case's dark glass. Supersedes those three parts of D-121.
- **Conditions (`needs`)** on a door or an item, checked in order before anything else: she wears her armor; a named flag is set; she carries an item (she keeps it). Each has `say`, her line when it is not met (empty: `NEEDS_DEFAULT`).
- **Effects (`effects`)** on an item: her armor on or off, set a flag, unlock a door (here or in a named room), she says a line, show a picture (D-125). They happen when she picks the item up, takes what it holds, or, for a thing that only stays there, each time she uses it.
- **Locks on items:** a PIN, or an item she carries (kept), as doors have.
- **Flags:** names in `RoomSim.flags`, in the state hash. Nothing clears a flag yet.
- **Looks by state (`look`):** an item's look once opened and once emptied: no change, its glass dark, hidden, or another item kind's model.
- **Game start:** `start.armored` in `assets/rooms/world.json`, a switch on the editor's map. The start room is still the one with a spawn called "start".
- **The lab, now data only:** both doors need her armor, with the director's line; the case holds the armor behind PIN 2142 and its glass goes dark once emptied; the world file starts her without armor.
- **A change of looks is not shown:** the picture goes to black for about half a second while her body or an item's look changes (the director's request), unless a picture scene covers the screen.
- **Editor:** doors and items have Conditions; items have Lock, When taken or used, Look by state, and a switch to see the room as placed, opened or emptied (not saved). The unsaved check now ignores key order, since the server writes an item's keys in its own order.
- **Text:** `say` lines and effect lines are written in the editor, like the phone's note (D-085). They pass through `tr()`, so a translation can key on the English line, but they are not in `strings.csv`. This is an exception to D-006 the director accepted when asking for editor-set mechanics.
- **Still code:** what an item kind is (its model, footprint, heal amount, that armor is worn); that she cannot strike without armor; enemy behaviour. Doors have conditions but no effects of their own.
- Dev: `--gr-flags=a,b` starts with flags set.

## D-125 — Picture scenes
The director supplied a tall picture of her taking her armor from the case, to show in place of the fade: it scrolls from its foot to its top and stops there until X. They asked that such scenes can be triggered from map actions.
- **An effect:** `{kind: "picture", image}` on any item (D-124). The picture is `assets/scenes/<image>.png`.
- **In the sim:** `picture` and `picture_t`. The room waits. The pan takes `PICTURE_TICKS` (300, five seconds). X during the pan jumps to the top; X at the top closes it.
- **On screen:** 1080 px wide on the 1920 x 1080 canvas (the picture's own size), centred on black, eased at both ends, fading in and out over a quarter of a second. The X glyph shows at its foot once it has stopped.
- **Looks change under it:** her body and the case's glass change once the picture covers the screen, so no fade to black is needed there.
- **The lab:** taking the armor shows `armor_on`.
- **Not yet:** the editor takes the picture's name as text; it cannot upload or list pictures. No sound with the scene.

## D-126 — The armor picture in HD, filling the screen
The director supplied the picture at 2160 x 3840 (`armor_transitionHD.jpeg`). Supersedes D-125's size and pan time.
- **Size:** a picture scene now fills the screen's width. At 1920 wide the HD picture is shown at 0.89 of its own size, so it stays sharp; D-125 kept the 1080 px picture at its own width for that reason.
- **Pan:** the picture is 3413 px tall on screen, 2333 px of travel against 840 before, so `PICTURE_TICKS` is 420 (seven seconds), about 330 px a second.
- **Glyph:** the X glyph sits at the screen's bottom right corner.
- A smaller picture set as a scene is enlarged to the screen's width and will look soft.

## D-127 — Combat feel: quicker strikes, blows that land (director: "fluid and fast like a beat 'em up brawler ... make the blows feel heavy and real")
A review of her moves, the zombie's, and what each does to the other. Measured first (each clip's limb reach and contact tick, tick by tick), then changed. Everything here is in `RoomSim`, `Zombie` and the two views; no clip was re-baked.

**What was slow or weightless.**
- Wind-ups of 0.2 to 0.6 s and recoveries of 0.45 s on every kick: a missed kick1 took 0.8 s, the running kick 1.45 s, and nothing could cut a recovery short.
- A hit pushed the zombie 5 to 10 cm, with the same 48-tick stagger for a jab as for a kick.
- kick2 is two kicks in the clip but only the first could land.
- The 0.1 s blend into a strike was as long as the jab's whole wind-up, so punches started soft.
- Her stagger clip starts slowly: she had moved 4 cm a fifteenth of a second after a blow.
- No camera reaction, and a press a moment early was lost.

**Her strikes (`ATTACKS`): start / active / recovery in ticks.**

| Move | Was | Now | Whole move |
|---|---|---|---|
| punch1 | 6 / 4 / 10 | 5 / 4 / 8 | 20 to 17 |
| punch2 | 12 / 4 / 14 | 8 / 4 / 10 | 30 to 22 |
| kick1 | 14 / 7 / 28 | 10 / 5 / 18 | 49 to 33 |
| kick2 | 17 / 16 / 26 | 12 / 12 / 18, two blows | 59 to 42 |
| kick3 | 21 / 5 / 28 | 14 / 4 / 20 | 54 to 38 |
| run_kick | 36 / 9 / 42 | 22 / 9 / 28 | 87 to 59 |

- **How, without re-baking:** each move has `clip`, its three parts as baked. `RoomSim.clip_pos` maps the sim's tick to the clip's, each part at its own even pace; the view plays the clip at that pace and the sim reads root motion and the air slides through the same map. Wind-ups run about 1.6x the baked pace, recoveries 1.4x, and **the strike itself keeps the clip's pace**, which is what D-027 slowed down. Supersedes D-027's and D-028's tick tables; the bake is unchanged.
- **Contact where the limb is out.** The kicks' wind-ups now end where the foot is measured almost fully out (clip ticks 17, 21, 23), three ticks later in the clip than before, so the hit-stop holds the extended pose.
- **A blow that lands chains sooner:** a queued move starts 2 ticks after the hit-stop (`CANCEL_HIT`), a missed one 2 ticks after the strike ends (`CANCEL`, was 4). The five moves played out in full add up to 152 ticks against 212 before, and chained on hits they overlap further.
- **kick2 lands twice** (`hits`: the right kick, then the jumping left, at its measured second peak). `Zombie.HP` is 6, so the director's five-move string still drops it on kick3 (D-038).
- **Walking breaks off a recovery** from each move's `free` tick (after the landing of the jumping kicks). Standing still plays it out.
- **Presses are kept** for `BUFFER` 10 ticks in two cases: the same button at the end of its chain starts the chain again (mashing Square keeps punching), and a press in the last ticks of her stagger strikes the moment it ends. The other button during a move is still ignored (D-035) and the only link is still punch2 into kick1 (D-036).
- **The step in:** her fist reaches 0.69 to 0.79 m and her feet 0.96 to 1.21 m, but D-051's boxes hit a zombie whose centre is up to 1.4 m (punches) or 1.65 m away, so far hits landed on air. A strike aimed at an enemy its limb would fall short of now carries her up to `STEP_IN` 0.3 m toward it during the wind-up. The boxes are unchanged. This is a short slide on the floor, which D-025 took out of kick1; it only happens when a target is just out of reach. Set `STEP_IN` to 0 to turn it off.

**What a blow does to the zombie (`STRIKE`).**

| Move | Push (was) | Push | Stagger | Hit-stop (was) |
|---|---|---|---|---|
| punch1 | 0.05 m | 0.10 | 28 ticks | 5 (4) |
| punch2 | 0.05 | 0.16 | 32 | 6 (4) |
| kick1 | 0.08 | 0.22 | 36 | 7 (5) |
| kick2, each blow | 0.10 | 0.12 | 36 | 6 (5) |
| kick3 | 0.45 | 0.90 | 56 | 10 (6) |
| run_kick | 0.50 | 1.10 | 60 | 10 (6) |

- The stagger was 48 ticks for everything. Now light blows free it sooner if she stops, and finishers send it reeling. A knockdown's hit-stop is 12 (was 9).
- **A jolt through the body** (`game/view/hit_flinch.gd`): on the frame a blow lands the spine, neck and head snap back and twist, hold through the hit-stop, then spring back with a small overshoot, on top of the hit clip. Harder blows jolt more and each twists the other way, so the one hit clip stops looking the same. She gets it too when hit.
- The hit-stop shudder is bigger (4.5 cm) and dies away over the freeze. The hit clip plays at 1.9x (was 1.6).

**The zombie's swipe.** It was one even 0.8 s wind-up. Now (`Zombie.attack_pos`): the arm goes up over 30 ticks (the telegraph), the swing takes 10, the blow lands on tick 40 (was 48) and the whole swipe is 88 ticks (was 110). `ATTACK_REACH` is 1.05 m (was 1.15): its hand gets 0.78 m out.

**A blow on her.**
- Hit-stop 8 (was 5). `KNOCK`: she is shoved 0.3 m back at once, eased out, before her stagger's own steps.
- The stagger is 40 ticks (was 48) and front-loaded (`HURT_CLIP`): the first 22 ticks of the clip play in 10.

**The view.**
- Blends: into a strike 0.05 s (was 0.1), strike to strike 0.06 (0.1), out of a strike 0.22 (0.3), into a reaction 0.04 (0.08).
- **The screen jolts** when a blow lands: 3 px for a punch, 5 for a kick, 11 for a finisher or knockdown, 14 when she is hit, of a 1080-high picture, gone in about a fifth of a second. The whole picture moves, painting and characters together.

**Checked:** the tests cover the clip maps, both blows of kick2, the faster chain on a hit, the pushes, the step in, walking out of a recovery, mashing, and the kept press. Played once on screen for errors. **Not judged by eye or hand:** the feel itself is the director's to play and tune; every number above is a constant.

**Not done, proposed.**
- A stance in the strikes' own guard between moves (D-029's proposal) would remove the largest remaining pose jump.
- The zombie only falls when its life runs out. A real knockdown from finishers needs a shorter fall and get-up than its death and stand clips (8 s together).
- `react_low` is still unused: a low blow reaction would need the swipe to say where it lands.
- With several zombies she can be hit again as her stagger ends. A short spell of safety after a blow would stop that.

## D-128 — Recorded blows (director supplied `hits.mp3`)
- **The takes:** five hits cut at the silences into `assets/sfx/hits/hit_01.wav` to `hit_05.wav`, 0.58 to 0.73 s, ordered lightest to heaviest by their loudest 60 ms. One gain for all, so they keep their own loudness (3.6 dB between the lightest and the heaviest).
- **Two pools** (`Audio.play_pool`, D-117): the lighter three for the string, the two heaviest for finishers, knockdowns and blows on her.
- **By move:** punch1 -6 dB pitched up 8%, punch2 -4 dB, kick1 -2.5 dB pitched down 6%, kick2 -3 dB; finishers and knockdowns at full level; a blow on her from the heavy pool pitched down about 15%. Each with a few percent of random pitch.
- They replace the synth `gr_hit` and `gr_hit_heavy` in the rooms. The knockdown's synth sweep stays under them, 6 dB quieter than before. The swing sounds are still synth.

## D-129 — Heavy metal doors (director supplied `door_lock_door_open.mp3`)
- **The takes:** the file holds two sounds, cut to `assets/sfx/doors/metal_door_1.wav` (3.55 s) and `metal_door_2.wav` (3.34 s).
- **When:** going through a door, taken in turn. Each starts so its loudest moment falls as the door starts to swing in the door sequence (D-053). D-054 made the sequence silent; it now has this sound.
- **Every door** uses them for now: rooms have no other kind. A door of another material will need a field in the editor to choose its sound.
- **My reading:** I could not tell from the file which sound is the lock and which the opening, so both play as the door opening. If one is meant for a lock releasing (the keypad's OK, a keycard), say which.

## D-130 — The datapad's beeps (director supplied `datapad_beeps.mp3`)
- **The takes:** ten beeps in the file, all near 1500 Hz and 0.1 s. Nine are cut to `assets/sfx/beeps/beep_01.wav` to `beep_09.wav` and levelled; the tenth runs off the end of the file.
- **Keypad:** a key pressed or CLEAR beeps; moving between keys beeps quieter and a little lower; a wrong code is a low beep, the right one a higher beep.
- **Keycard:** using a keycard on a door or a locked container gives the same higher beep (director).
- **Terminal:** moving the cursor over the slots or the notes beeps quietly; changing tab and using or equipping an item beep.
- The view plays them from the sim's events and cursor; the sim is unchanged.

## D-131 — Lab camera c aims where its painting was made (supersedes D-097's aim)
The director saw the greybox desk drawn higher than the painted one from camera c.
- **Cause:** D-097 put the camera's aim back to (-2.984, 0.6, 0.352). The editor's backups show the camera was first saved aiming at (-3.676, 0.6, 0.549), a minute and a half earlier, and the painting's desk corner, monitor top and far floor corner sit where that first aim puts them (within about 12 px, read by eye), 30 to 45 px from where the later aim does.
- **Fix:** the aim in `spec.json` and `room.json` is (-3.676, 0.6, 0.549). The camera stays locked. Camera c's greybox, depth, behind-glass depth and glass mask were rendered again in Blender with `build_room.py`'s own functions, that camera only.
- **Checked:** the new depth's edges over the painting: the pod and the monitors line up; the desk's far edge is still about 15 px above the painted one, which looks like the painting's own drawing of the desk.
- **If the editor was open on the lab,** reload it before saving, or it will write the old aim back.

## D-132 — Loud impacts for combo enders and bodies hitting the floor (director supplied `loud_hits.mp3`)
- **The takes:** eleven impacts cut at the silences into `assets/sfx/impacts/`, one gain for all. The four with the most energy below 120 Hz are the floor set (`floor_01` to `floor_04`); the other seven are the enders (`ender_01` to `ender_07`). The split is by measurement, not by ear: move a file between the sets by renaming it.
- **Enders:** kick3, the running kick, any blow that drops the zombie, and the blow that drops her. They replace D-128's two heaviest hits there; those two still play when the zombie's swipe lands on her and she stays up.
- **The floor:** a body landing plays one of the floor set, with dust and a small screen jolt, at the moment its hips reach the floor in its clip: 1.8 s into the zombie's death clip, 0.72 s into her fall, after the hit-stop.
- **Gone:** the synth sweep on a knockdown (`gr_ko`) no longer plays in the rooms.
- **Not yet:** her kicks landing back on the floor, and the zombie's steps.

## D-133 — The zombie grunts (director supplied `zombie_grunts.mp3`)
- **The takes:** three short grunts (0.2 to 0.4 s) cut to `assets/sfx/zombie/grunt_01.wav` to `grunt_03.wav`, one gain for all.
- **When:** as it starts a swipe (pitched down 10 to 20%, with the synth whoosh), and each time a blow lands on it (7 dB down, under the impact). One pool, never the same grunt twice running.
- **My reading:** the director did not say where they go. They are short and sharp, so they fit exertion and pain; they are too short for its scream on first seeing her or for a moan while it shambles, which stay silent.
- **To watch:** the string lands six blows in under two seconds, so six grunts. If that is too much, the grunt on a hit can go to every other blow or to the heavy ones only.

## D-134 — Her grunts (director supplied `female_grunts.mp3`)
- **The takes:** three grunts (0.3 to 0.4 s) cut to `assets/sfx/kuno/grunt_01.wav` to `grunt_03.wav`. The third is 8 dB quieter in the file and runs to its very end, so all three are levelled to the same loudness and faded out.
- **When:** each time a blow lands on her, and, quieter and pitched up a little, as she starts a finisher (kick3 or the running kick). One pool, never the same grunt twice running. Closes D-109's "sounds of her own".
- **My reading:** the director did not say where they go. Her punches and first kicks stay silent: with three takes, a grunt on every strike of a string would repeat at once.

## D-135 — The zombie's scream has a voice (director supplied `zombie_long_grunt.mp3`)
- **The take:** one grunt, 2.76 s, trimmed and raised to full level (it peaks at 0.39 in the file): `assets/sfx/zombie/scream.wav`.
- **When:** the moment a zombie first sees her and starts its scream (D-049), which lasts 2 s; the sound's tail runs into the start of the chase. `Zombie` tells the view with an `enemy_roar` event.
- **Not when it is hit first:** a zombie struck before it has seen her skips the scream (D-049), so it makes no long grunt either.
- **My reading:** the director did not say where it goes; its length fits the scream. It is at one level wherever the zombie is; D-117's distance fall-off is not applied.

## D-136 — No dust when a body lands (director; supersedes D-132's dust)
D-132 added the street slice's dust burst (grey cubes) where a body hits the floor. The director found it pixelated and out of place with the rest of the artwork: "if you can't make a realistic effect it's better to leave it out".
- **Gone:** the dust. A landing is now the floor impact sound and the small screen jolt only.
- **The rule this sets:** an effect goes into the rooms only if it matches their realistic look; a placeholder from the pixel-look slice is worse than nothing. The blocky hit sparks (`Fx.hit`) are in the same style; they only show for enemies that don't bleed, and there are none yet.

## D-137 — F5 reloads the room (dev)
The director asked for a debug key that puts the room back as it was when she last came in: her at the spawn point she used, every enemy back at full life, all items reset.
- **The key:** F5, in debug builds only (running from the project, as `scripts\run.ps1` does; not in an exported game).
- **What comes back** (`RoomSim.reload_room`): she stands at the spawn she came in by; every enemy of the room is back at its place at full life, those killed on earlier visits too; the room's items, containers and locks are as they were when she came in.
- **So is she:** her life, her armor, what she carries, her notes and the mechanics flags go back to what they were at that moment. Otherwise an item taken since would be both in the room and on her belt.
- **Also cleared:** any window that was open, the SIGNAL LOST fade (it works after she has fallen, before the game starts over), and the room's blood.
- **How:** `RoomSim.enter` notes the state as she comes in (`mark_entry`); a new game notes it again after the dev flags are applied. Enemy areas place their zombies as on that visit.
- **Other rooms** are untouched: what she did elsewhere since coming in stays done.

## D-138 — The leg sweep: a low kick at an enemy on the floor
The director added a Mixamo clip (`Leg Sweep.fbx`) and the rule: it only triggers if an enemy is on the ground and close enough to be hit, and no standing enemy is close enough to be hit by normal strikes.
- **The press:** either strike button (Square or Triangle), from standing or walking, is the sweep instead of its chain's first move when the rule holds. Out of a run it is still the running kick.
- **"On the ground":** the zombie's body has landed (`Zombie.FALL_TICKS` 100 after the blow that drops it) and it has not started to rise (`Zombie.grounded`). Dead bodies are not swept.
- **"Close enough":** within `SWEEP_RANGE` 1.3 m of her, measured to the nearest part of the lying body (it lies 0.65 x its scale each way from its middle), roughly ahead of where the stick points. She turns to it and steps in up to `STEP_IN` if the foot would fall short (the foot reaches 1.17 m).
- **"No standing enemy":** none where that button's first move would aim (its reach plus `AIM_RANGE`, within `AIM_CONE`).
- **What it does** (Claude's proposal, the director did not say): each sweep keeps the zombie down 40 ticks longer, and the second one on the same knockdown finishes it for good (`Zombie.GROUND_HP` 2). Before, a downed zombie could not be touched and always got up once.
- **Timing:** 12 ticks wind-up, 6 active, 18 recovery (12 if she walks off), over the clip's 22 / 6 / 27. The clip is baked from frames 12 to 50 at `KICK_SPEED`.
- **Sound and blood** come from the body on the floor; the finishing sweep plays a loud impact.

## D-139 — A third punch ends the punches
The director added `kuno_punch3.fbx`, a right hook, "to complete the punch sequence".
- **Square, Square, Square:** punch1, punch2, punch3. Mashing Square starts again at punch1.
- **Into the kicks:** Triangle after the second punch still goes into the kicks (D-036), and so does Triangle after the third: up to six moves in a string.
- **Timing:** 9 ticks wind-up, 4 active, 14 recovery (8 if she walks off), over the clip's 17 / 4 / 16.
- **Weight:** between punch2 and the kicks: push 0.4 m, stun 44 ticks, hit-stop 8. It is not a "heavy" blow (no ender sound), so the last kick stays the finisher.
- **Zombie life stays 6:** punch, punch, kick, kick, kick still drops it on the last kick; with all three punches it drops on the second kick's second blow.

## D-140 — The zombie survives a full combo and two kicks on the floor
The director: "give the zombie more life, it should survive a full combo + 2 kicks on the floor". Supersedes the life figures in D-127, D-138 and D-139.
- **`Zombie.HP` 6 → 7:** the full string (three punches, three kicks, the second kick landing twice) is seven blows, and the last kick drops it.
- **`Zombie.GROUND_HP` 2 → 3:** two leg sweeps on a downed zombie do not finish it; the third does (Claude's reading: there is time for three, since each keeps it down 40 ticks longer).
- **Unchanged:** left alone it gets up once at full life, and the second knockdown is for good.
- **Side effect:** the shorter string (punch, punch, kick, kick, kick: six blows) no longer drops it.

## D-141 — The automatic handgun
The director added `automatic_handgun.glb`, the clips `kuno_gun_shoot / walk / walk_backward.fbx`, and the sounds `handgun1.mp3` (two shots) and `casing1/2.mp3`, with the rules: it lies on a desk in the starting area with 10 bullets; its model shows on pickup; it can be equipped; equipped, L1 aims; it aims by itself at the closest enemy in line of sight; Square while aiming shoots, Triangle reloads if there are spare bullets; handguns are hitscan; 3 shots down a zombie, 6 kill; casings fall on the floor.
- **The item:** kind `handgun`, in the handgun slot (D-086), found with a full magazine of 10 (`rounds`). It lies on its side on the lab's desk (`start` room, 0.3, -1.4). Equipping is in the terminal (A on its slot, D-089), as before.
- **Aiming** (`RoomSim._aim_tick`): holding L1 (the `TAB_L` button; Q on the keyboard) with the gun equipped. No new button: outside the terminal L1 did nothing.
  - She turns to the nearest standing enemy she has a clear line to. Walls and tall props block the line (`sight_walls`, the same as a zombie's sight). Zombies on the floor are not aimed at.
  - With no target the stick turns her.
  - Claude's proposal, since the clips are a forward and a backward walk: the stick toward where she faces walks her forward (1.25 m/s), away from it backs her off (0.96 m/s), gun up. No strafing.
  - Strikes are off while L1 is held. Let go, and Square and Triangle punch and kick as before.
- **Shooting:** Square, from 10 ticks after the gun comes up, one shot every 16 ticks. Hitscan: the bullet goes straight at her target (or the way she faces, with none) and the first standing enemy on that line takes it that tick.
- **Damage:** a shot takes 3 of the zombie's 7 life (`SHOT_DAMAGE`), so the third drops it. It gets up once at full life (D-140) and the sixth shot kills it. Blows and shots add up.
- **Reloading:** Triangle while aiming, if the magazine is not full and she has spare rounds; 70 ticks. **There are no spare rounds in the game yet** (`RoomSim.spare`, 0): an ammo item needs the director's model and numbers. `--gr-ammo=N` gives some for testing.
- **Needs her armor,** like her strikes (D-121): the unarmored body has no gun clips.
- **The view:** the gun shows in her right hand only while she aims, always level and pointing the way she faces; a shot kicks it up 16 degrees. The clips: `gun_aim`, `gun_walk` (at half its pace), `gun_back` (at 0.7). The model is the director's at one tenth scale (19 cm long), textures at 1024 px.
- **Casings** (`game/view/casings.gd`): a brass case (9.6 x 19 mm) leaves the gun to her right on each shot, falls, bounces and stays until she leaves the room. One of the two casing sounds plays when it first lands. View only.
- **Sounds:** the two shots, cut and levelled (`sfx/gun/shot_01-02.wav`), and the two casings (`casing_01-02.wav`).
- **On screen:** rounds in the gun and spare ("9 | 0"), bottom right, while the gun is equipped.
- **Left out for now:** a muzzle flash (D-136: no effect unless it matches the art), a reload animation and sound, an empty-gun click, the gun shown when not aiming.
- **Dev:** `--gr-gun` starts with it in hand; `--press=keep:tab_l,...` holds a button to the end of the run.

## D-142 — The running kick needs something to hit
The director: the running kick should only trigger if there is a wall or an enemy close in front of her; otherwise the normal kick sequence starts.
- **The rule** (`RoomSim._run_kick_ok`): Triangle after a second of running (D-024) is the running kick only with a standing enemy within 2.5 m and about 45 degrees of straight ahead, or a wall or tall prop within 2.5 m straight ahead. Otherwise it is kick1.
- **2.5 m** is Claude's figure: about the kick's travel plus its reach, with a little to spare.

## D-143 — Two zombies in the office
The director asked for two more zombies in the office, behind the desk area.
- **Where:** (-1.9, -2.3) and (1.5, -2.5), facing the door she comes in by.
- **Not straight behind the desk:** a zombie heads straight for her and does not path round things, so one placed right behind the desk stood against it for as long as she stayed opposite. From these spots both reach her from wherever she stands (checked from four places).

## D-144 — The gun sits in her hands, and the aim pose holds still
The director: the gun's position was not correct (it lay on top of her open hands), and when idle with the gun up she should stay static, not play the shoot animation.
- **Her hands** (`game/view/gun_grip.gd`, a skeleton modifier): the gun clips hold her palms down with straight fingers. While she aims, each hand is rolled 78 degrees so the palms face each other, and the fingers curl closed. It eases in and out with the gun.
- **The gun:** seated in her right fist (`ActorView.GUN_AT`), the barrel above her hands, at 1.25 x its real size because her gauntlets are large. Set by eye on close-up renders from four sides.
- **Still pose:** `gun_aim` is now the clip's first pose held (re-baked). Shots still kick the gun and jolt her. The two aiming walks are unchanged.

## D-145 — The grip, corrected
The director's close-ups showed her thumb sticking up and the gun passing through her hand (D-144's placement put her fist round the slide, with the grip hanging below it).
- **Thumbs:** each is turned about 40 degrees to lie forward along the gun (`gun_grip.gd`).
- **The gun:** moved 4 cm forward, 2.5 cm up and 3 cm to her right (`ActorView.GUN_AT`), so her right fist wraps the middle of the grip and the slide and trigger guard sit clear above her hands.
- **Checked** on renders at hand distance from her right, her left, above and in front.
- **Director, after trying it:** the gun 2 cm lower still (`GUN_AT` up -0.036).

## D-146 — A browser build on the NAS
The director asked for a web deployment on the NAS (Arcane).
- **Where:** `https://web.phoenixfox.net/ghostrelay/`, reachable from the LAN and Tailscale only. It is a folder of the NAS's static web server (Arcane project `web`): `K:\web\www\web\ghostrelay`. No new Arcane project, no container redeployed.
- **How:** `scripts\deploy_web.ps1` exports the "Web" preset (`export_presets.cfg`) to `builds\web`, writes `.gz` copies of the big files, and mirrors the folder to the NAS. The server's rules for `/ghostrelay/` are in `K:\web\conf\sites\web.conf` (copied from PinGames' block; reloaded with HUP).
- **The preset:** no threads (so no cross-origin isolation headers are needed); all resources plus `*.json` and `*.csv` (room data and strings are read as files); `temp`, `editor`, `assets/source`, `tests`, `tools`, `docs` and `scripts` left out. About 149 MB of game data, 10 MB of engine compressed.
- **The renderer:** browsers run Godot's Compatibility renderer, whose depth runs 0 to 1 where the PC renderers take the device's own. The backdrop wrote its depth the PC way, so in the browser nothing was hidden behind the painted furniture and walls (the director saw enemies through walls and took the lab's camera c for misaligned). `backdrop.gdshader`, `glass.gdshader` and `mirror_clip.gdshader` now handle both. Checked on the PC with `--rendering-method gl_compatibility`: she is hidden behind the lab desk as on Forward+.
- **Not checked in the browser:** glass, reflections, shadows and sound were not compared with the PC build one by one.
- **Dev flags** (`--gr-...`) do not exist in the browser: it always starts a normal game.

## D-147 — A whoosh for her punches and kicks
The director added `woosh.mp3` (one whoosh, 0.17 s) for punches and kicks.
- **Use:** each of her strikes plays it as it starts, in place of the synthesised swing: higher and quieter for the punches (pitch 1.25 down to 1.0), lower and louder for the kicks (0.95 down to 0.74 for the last kick and the running kick), with a little random pitch each time.
- **The zombie's swipe** keeps its own sound.
- **File:** `sfx/swing/whoosh.wav`, trimmed, faded and levelled.

## D-148 — A loading screen before the game starts
The director asked for a preload before the game starts, so the game does not stop during play (in the browser mostly).
- **Why it stopped:** a model, sound or picture was loaded the first time it was needed, and a shader was built the first time something was drawn. In the browser each of those holds the game for a moment.
- **The loading screen** (`game/loading.gd`, shown by `boot.gd` before the rooms): "LOADING" and a bar. It loads every model and sound, the effect and scene pictures and the first room's pictures, a few each frame, and keeps them loaded for the whole game. Then it draws her two bodies, the gun, the zombie, every item model, blood and a casing once in a small hidden view with a shadowed light, so their shaders are built.
- **Each room's pictures** (all its cameras, depth, glass, masks, doors) are loaded together as she comes in (`RoomData.room_images`), so a camera cut inside the room loads nothing. Other rooms' pictures are not loaded up front (about 60 large pictures); a door still loads its room.
- **Not covered:** the room's own shaders (backdrop, glass, shadow layer) are built when the first room shows, behind the first frame; windows (pickup, keypad, terminal) build theirs when first opened.
- The old street slice (`--gr-street`) starts without it.

## D-149 — An emptied container shows as emptied when looked at, and its dark glass is opaque
The director saw the armor case say "It's empty." while the window showed the model with the armor inside.
- **The window** (`pickup_window.gd`) now gets the look the thing has in the room just now (D-124) and shows the model that way: dark glass, hidden, or another kind's model.
- **Dark glass is fully opaque** (director: "make the glass completely opaque"). It was 97 %, and the armor, which is part of the case's model, still showed faintly.
- **Dev:** `--gr-emptied` starts with the room's containers open and empty.

## D-150 — Dev flags in the browser build, and switches for parts of the picture
- **Flags from the address:** in a browser, `Config` reads the dev flags from the page address: `…/ghostrelay/?gr-play&gr-room=hall&gr-spawn=from_start&gr-god`. This replaces D-146's "dev flags do not exist in the browser". The site is reachable from the LAN and Tailscale only.
- **`--gr-off=shadows,mirrors,catcher,glass`** switches those parts of the picture off, to find which one misbehaves on a renderer.
- **`--screenshot-seq=N[,from]`** saves the world's next N frames one by one, for things that show for a single frame.
- **Why:** the director saw black speckles and stripes over the whole picture for one or two frames, twice, on entering a camera's area, in the browser only (their video frame was in the hall). It did not show on the PC with the same renderer, nor in Chrome in the lab across three camera cuts. The director then reported it no longer happens, on the build with the loading screen and the per-room picture loading (D-148). The cause was not found; these switches are here for when it comes back.

## D-151 — The browser build is public at ghost.phoenixfox.net
The director asked for the game to be reachable without Tailscale, at `https://ghost.phoenixfox.net/`.
- **How:** through the NAS's Cloudflare Tunnel `phoenixfox-nas` (Arcane project `cloudflared`), like the other public sites. No router port is open. Three parts: a tunnel rule `ghost.phoenixfox.net` → `http://web.web:8080` (container `web` on network `web`; plain `web` also names HeroAR's server on its own network and gave a 502), a proxied DNS record `ghost` pointing at the tunnel, and the `web` Docker network added to `K:\arcane\projects\cloudflared\compose.yaml`.
- **What is served:** the same folder as D-146 (`K:\web\www\web\ghostrelay`), by its own server block `K:\web\conf\sites\ghost.conf` with the same rules as `/ghostrelay/`. `scripts\deploy_web.ps1` is unchanged in what it does: one deploy updates both addresses.
- **What is not public:** the rest of `web.phoenixfox.net` (PinGames and the others). The tunnel only routes the `ghost` hostname, and that name only serves this folder. `https://web.phoenixfox.net/ghostrelay/` stays as it was (LAN and Tailscale).
- **Dev flags** in the address (D-150) work on the public address too, `?gr-god` included. This supersedes D-150's "The site is reachable from the LAN and Tailscale only".

## D-152 — Everything in a room is data: the Library, 3D meshes, areas, and events
The director: "everything in the game should be configurable through the editor. There can't be hardcoded things or one-shot solutions", with a list of what a room is made of. This entry is that structure. It supersedes the mechanics of D-085 (locks on doors and items), D-121 (the container), D-124 (conditions, effects, flags) and D-125 (picture scenes), and the enemy areas of D-058. What those entries say about how things look and feel (the keypad, the reading view, the pan) still holds.

**What a room is made of**
- **Spawn points**, as before.
- **Enemy spawns:** a type, a start point and a facing. With a **patrol area** it walks about inside it until it sees her; without one it waits. **Respawn:** killed, it is back once she has left the room N times (0: the dead stay dead, D-043). It can have an id, and can start switched off until an event switches it on.
- **Static meshes:** the greybox props painted into the backdrops. One that an event answers to can be used with X.
- **3D meshes:** models drawn live that stay where they are (a container, a phone, a machine). A mesh type can have **states** (closed, open, empty…), each with a look and an animation clip, played once or on a loop.
- **Items:** what she picks up. A type is one of ranged weapon, melee weapon, armor, single use, key, and two more: **ammo** (spare rounds) and **document** (goes to NOTES). A key is anything that is a precondition for something.
- **Areas:** floor zones nobody sees. Walking in or out sets off events.
- **Cinematics:** a scrolling picture, a still, or a video, with its place and size on the screen, what shows behind it, loop, skip and a sound.
- **Panels:** puzzle screens. A panel has a type (the keypad is the first) and settings (its code). It opens, the room waits, and it ends **solved, failed or cancelled**.
- **Events:** see below.

**The Library** (`assets/library.json`, `game/rooms/library.gd`, the editor's Library screen) holds what is defined once for the whole game: item types, mesh types, enemy types, cinematics, panels and global events. Rooms place things by type. The numbers that were constants in code are there now: an injector's healing, the handgun's magazine and damage, a zombie's blows, getups, damage and pace.

**Events: WHEN a trigger, IF conditions, DO actions.** Each can be "only once in a game". A room has its list; the Library has a list tried in every room after the room's own.
- **Triggers:** she presses X at a door, a 3D mesh, a static mesh or an item; a blow or a shot lands on a mesh; she takes or uses an item; she enters or leaves a room or an area; an enemy sees her or dies; the room is cleared; a panel is solved, failed or cancelled; a cinematic ends; a timer runs out; a variable changes; her life falls below a number; she dies; a new game starts.
- **Conditions** (each can be negated): she has an item (a count); a weapon is in her hand; a variable compares with a number; a door or a mesh is in a state; how many enemies are alive; how often she has been in the room; her life.
- **Actions:** a message; look at it and read (kept in NOTES or not); offer an item; give or take items; lock or unlock a door; put a mesh in a state; switch an enemy spawn on or off; set or add to a variable; play a cinematic; open a panel; play a sound; change the music; hold a camera; switch the room's painting set; heal or hurt her; move her to a room; take or give back the pad; start a timer; wait; stop; end the game.
- **Order matters.** Events are tried in the list's order and every one whose conditions hold happens. **Stop** ends it there: no later event answers, and the usual thing (going through the door, picking the item up) does not happen. The usual thing is also skipped when an event shows something.
- **An event's actions happen one after another.** A message, a cinematic, a panel or an offer holds the rest until it closes. **NO to an offer ends that event** (so "open, offer, then empty" leaves the case open). **Wait** parks only its own event; the room and the other events go on.
- **Variables** replace D-124's flags: named numbers, 0 until set. Every door and mesh also answers "which state are you in".
- A locked door no event answers to says "It's locked." (`LOCK_SHUT`).

**How the old mechanics read now.** The lab's case is a mesh with states closed, open, empty: X while closed opens panel `armor_case_pad` (code 2142); solved → state open, offer the armor, state empty, cinematic `armor_on`. A door's "needs armor" is an event with a negated condition, her line, and Stop. The editor has buttons that write these usual events (a door: Lock with code, Lock with a key item; a mesh: Shows a text, Holds an item, Lock with code), so the common cases stay one click, and what they write is ordinary events that can be changed.

**Choices made while building it**
- **One converter, in the editor** (`editor/shared/migrate.ts`): a spec saved in the old structure is brought to the new one when it is read or saved. The four rooms were converted with `npx tsx tools/migrate_rooms.ts`; the game reads only the new structure. Things that only stood there (`glass_phone`, `armor_case`) became mesh types.
- **Enemy areas (D-058) are gone.** No room used them, and the director's enemy spawn has its own patrol area. "Area" now means the event zones.
- **A static or 3D mesh can be used only if an event names it.** D-058's `interact` id on a prop is dropped: events name a prop by its name.
- **A room can have its own panels** besides the Library's, so a code used in one room stays in that room.
- **Renaming** a door, mesh, area, enemy or prop in the editor renames it in the room's events. A Library id cannot be changed, and an entry in use cannot be deleted.
- **Patrol:** from its start it walks to seeded random points inside its area, pausing at each (`zombie.gd`, the sim's own rng, in the state hash).
- **Painting sets:** the action "switch the room's paintings" shows `cam_<camera>_paint_<set>.png` where it exists.
- **Text:** names and lines are a translation key or the text itself (the editor-written-lines exception of D-124).
- **Editor and game agree by test:** the editor's tables of triggers, conditions and actions are checked against `room_sim.gd`, the item types against `library.gd`, and every room's types and event targets against the Library and the room.

**What is still code, said plainly**
- A new *kind* of trigger, condition, action, panel type, enemy base or item type. Everything built from the existing kinds is data.
- A **melee weapon** is carried in its slot, but striking with one is not built.
- **Without her armor she does not strike** stays a rule of the game (D-121).
- **Video:** Godot plays Ogg Theora (`.ogv`) only. It has not been tried with a real file, nor in the browser build.
- Events on a wrong code happen after the panel closes (a failed keypad stays up and clears).
- Not built yet: a checkpoint action, markers on the map, and an in-game view of global variables for debugging.

## D-153 — The zombie's scream is quieter, and enemies have step sounds
- **Scream:** the director found it too loud and asked for 20 % less: from -3 dB to -4.9 dB (0.8 of its level).
- **Enemy steps** (D-117's "not yet"): an enemy's view (`zombie_view.gd`) says when a foot comes down, from its clip's position, as hers does. The zombie's walk is one stride in its 4 s clip: the left foot drags forward and plants at 0.38 s, the right swings and plants at 2.35 s (measured from the toe bones). At the pace the clip plays, that is a step about every 0.87 s.
- **The sound:** the same pool of steps as hers, pitched down (0.78 to 0.9) for a heavier tread and 2 dB under hers, with the same fall-off by distance from the camera. There is no recording of its own yet; one can replace the pool later.
- **Other enemies:** a new enemy body gives its landing times in its view's `STEPS`; the sound follows.

## D-154 — A settings menu, tank controls, and everything inside the 16:9 picture
The director asked for a settings menu on the back button (sound effects volume, music volume, modern or tank controls, restart level, exit), and for the UI to stay out of the black bars on screens wider than 16:9.
- **The menu** (`game/view/settings_menu.gd`): BACK (Esc, the pad's Back button) opens it; it used to quit the game. The game is paused under it (the tree's pause; the menu and the Audio autoload keep running). Up / down pick a row, left / right change it, INTERACT chooses, CANCEL or BACK closes.
- **Settings** (`core/settings.gd`, autoload `Settings`): kept in `user://settings.cfg`. Dev, screenshot and test runs neither read nor write it (as D-098's window memory), so the director's settings never change a check.
- **Volumes:** two sound buses made in code, `Sfx` and `Music`; each volume is 0 to 10 steps, 10 being the mix as made.
- **Tank controls:** part of the sim (`RoomSim.tank`, in the state hash), so they are deterministic like the rest (D-005). Left / right turn her on the spot 3 degrees a tick (half a turn a second; the turn is a fixed cos and sin, no trig). Up walks the way she faces, RUN runs. Down backs away at 0.6 of her walking pace, never at a run. Strikes go the way she faces. With the gun up, left / right turn her when there is no target, and up / down walk her forward and back.
- **Backing away has no clip of its own:** her walk plays backward at the same 0.6. A proper backstep clip can replace it.
- **Restart level** puts the room back as it was when she last came in (D-137's reload): rooms are the game's levels for now.
- **16:9:** the window's stretch aspect is `keep` (was `expand`). The whole game, UI included, is now one 1920 x 1080 picture with black bars around it on other shapes. Before, only the room's picture was kept to 16:9 and the UI spread into the bars. On a 16:10 screen (Steam Deck) the UI is now inside the bars at top and bottom too.
- **Dev:** `--gr-tank` starts with tank controls; `--press=back` presses BACK.

## D-155 — The holographic UI look (supersedes D-093's rounded neon tube)
The director sent a reference for the ammo counter and equipped weapon, and asked for its style on every dialog and inventory window: straight cut corners, a second brighter line outside the corners, and bright glowing blueprint-style drawings.
- **One panel for every window** stays (`game/view/neon_panel.gd`, now on `holo_panel.gdshader`): cut corners, a thin bright frame, brighter corner lines outside it, blue glass with scan lines over the blurred room, a glow. Looks: BIG (windows, dialogs), SMALL (panels inside a window), HUD (plates over the game). The boxes inside the terminal and keypad have cut corners too.
- **Blueprint drawings are made from the models** (`game/view/blueprint.gd`): the model is painted by the way its faces point plus a little of its texture's light and dark, and a second shader draws glowing lines where that picture changes. So every Library item has a drawing with nothing drawn by hand (D-152). The inventory's item pictures use it too. The pickup and examine window still shows the real model, since that is where it is looked at.
- **The weapon panel** (`game/view/weapon_panel.gd`), bottom right while a gun is in hand: the weapon's drawing, a magazine, one round for each the magazine holds (bright while still in the gun), a bar of how full it is, and "in the gun | spare". The numbers of rounds come from the item's Library entry.

## D-156 — An item's window can show a picture instead of a model
The director wanted to choose, in the editor, a model or a PNG for the pickup window; the armor has no model, so its "Put it on?" window was empty.
- **Library:** an item type has an optional `picture`, a .png or .jpg in `assets/scenes` (the cinematics' folder), set and uploaded on the item's page beside its 3D model.
- **Game:** the pickup, reading and examine window shows the item's model; with no model it shows the picture in the same place. The picture does not turn.

## D-157 — Enemies hesitate at random, and hit back in a gap
The director asked for some randomness in the enemies' timing (0 to 1 s added to each action: reacting to the player, steps, attacks; never to being hit), and for a staggered enemy to try to counter-attack when her combo leaves a gap.
- **Hesitation** (`zombie.gd`, `_ready_for`): before it takes her in on first seeing her (then it screams), before it sets off walking from a standstill, and before each swipe, it waits a random 0 to 60 ticks. While it waits it still turns toward her. "Steps" is read as setting off, not each footfall: a wait before every footfall would make its walk stutter. Its patrol keeps its own random pauses (D-152).
- **Never delayed:** being hit, staggering, falling, getting up.
- **Seeded:** the numbers come from the enemy's own seeded generator (the one its patrol uses), so the same visit plays the same way (D-005).
- **Per type:** the most it hesitates is the enemy type's `delay` in the Library (seconds, default 1; 0 = none), set in the editor.
- **The counter:** the tick its stagger runs out without a new blow, if she is within its reach and in front, it starts a swipe at once: no hesitation, and the rest after its last swipe does not apply. Her next blow still knocks the swipe off, and a string that keeps landing before each stagger ends never lets it.

## D-158 — One swipe in five comes at once
The director: zombies have a 1 in 5 chance to try to hit her as soon as she is in range.
- When an enemy first wants to swipe (she is in reach and in front, and it has rested from its last), one time in five it skips D-157's hesitation and starts the swipe that tick. The other four it hesitates as before.
- The chance is the enemy type's `eager` in the Library (0 to 1, default 0.2), set in the editor. It comes from the enemy's seeded generator (D-005).

## D-159 — The dodge, and real backward walks
The director asked for a dodge on circle with a direction, and supplied Mixamo's "Standing Dodge Backward / Left / Right", then "Walking Backwards" and "Injured Walk Backwards". None of the clips she already had would do (none moves sideways; the nearest, the gun's backward walk, holds the pistol up).
- **Input:** CANCEL (circle / B, keyboard Backspace or B) pressed with a direction held, while she stands or walks in her armor, not mid-strike and not staggered. It lowers the gun if it is up. 12 ticks of rest before the next.
- **Which dodge:** she keeps facing the way she faces. The direction (the stick's on the floor; with tank controls her own left / right / back) picks back, left or right, whichever it is nearest to. A direction within 60 degrees of straight ahead does nothing: there is no forward dodge clip.
- **The move:** the clips play 1.25 times their pace (22 ticks to a side; back stops at the clip's frame 19, 29 ticks, as the rest only settles). All of their travel goes to the game (`fighter_root.json`; `make_anims.py` now records sideways travel too, `"root": "side"`), and the sim moves her by 0.75 of it: about 1.3 m to a side and 1.5 m back. At full size the mocap carries her 1.7 and 2.0 m, too far for these rooms. Walls and props stop her as they stop a walk.
- **No invulnerability:** a blow lands or not by where she is when it lands, so a dodge works by getting out of reach. A blow that does land ends the dodge.
- **Backward walks:** backing away with tank controls (D-154) now plays `walk_back` (and `walk_back_hurt` when injured) at the clips' own pace, 1.11 m/s and about 0.45 m/s, instead of the walk in reverse. Without her armor the walk still plays in reverse: that body has no such clip.

## D-160 — A fake environment map for each room, reflected in her black latex
The director asked for a fake environment map for each room, made from its cameras' matte paintings, and for the black latex parts of the character to fake-reflect it: like the floor's reflections, not a full mirror.
- **The map** (`scripts/tools/room_env.py` → `assets/rooms/<id>/env.png`, 512 x 256, longitude by latitude): each camera's picture (its painting, else its render) is laid where that camera looks, as if the walls were far away and 2.2 times wider than the camera saw, so the pictures cover most of the way round. Where cameras overlap they are mixed; what none sees is filled from around it, then the room's average colour. It is blurred: it is only ever seen as a soft reflection. `scripts\run.ps1` rebuilds a room's map when its paintings or `room.json` are newer.
- **The reflection** (`game/view/shaders/latex_env.gdshader`, a second pass on her body's material, added in `body.gd`): it adds the map along the mirror direction, 0.6 of it at grazing angles and 0.22 of that straight on.
- **Which parts are latex** is read from her own textures, since her body is one material: black (albedo's light under 0.11), no colour, and not metal. Her head is left out: her hair is black too. Dark non-metal trim on the armor picks some up as well.
- **Only her armored body** so far: the lighting of the room, the enemies and her body without armor are as before (the grey studio sky still lights everyone, D-023).

## D-161 — The dodge's window with modern controls; feet step when turning on the spot
The director: with modern controls a direction pressed just before circle turned her, so the dodge found her already facing that way and did nothing (there is no forward dodge). And turning on the spot with tank controls slid her feet round.
- **The window:** the sim notes the tick the held direction last changed and how she faced then. A dodge within 14 ticks (0.23 s) of that change is judged from that earlier facing, and she is put back to face that way, so the dodge is the one she meant: away from where she was looking is back, across it is to the side. After the window she is taken to be walking that way and the direction is "ahead": no dodge.
- **Why 14 ticks:** she turns 22 % of the way to a new heading each tick, so by about 10 ticks she has all but faced it; a thumb pressing direction-then-circle lands well inside 0.2 s. A longer window would turn a deliberate walk-then-circle into an unwanted dodge.
- **No jump:** the view swings her back to that facing over 0.08 s as the dodge starts, instead of snapping.
- **Tank controls are unchanged** here: their directions are her own, so there is nothing to judge.
- **Turning on the spot** (tank controls): the sim says which way she is turning (`turning`), and the view plays her walk in place at 0.9 of its pace, so her feet step. Proper turn-in-place clips can replace it.

## D-162 — Turn-in-place clips; the clothes' reflection is a setting
- **Turning on the spot** (tank controls) now plays the director's Mixamo "Left Turn", "Right Turn" and their injured versions, replacing D-161's walk in place. A Mixamo turn clip turns the body itself (90 to 123 degrees), while here the game turns her 3 degrees a tick. So `make_anims.py` ("turn": True) retimes each clip for its hips to turn at exactly that pace and takes that turn out of every bone: what is left is her feet stepping round under a body the game turns, and it loops (30 to 42 ticks a loop).
- **Clothes reflection** (D-160) is a slider in the settings menu, 0 to 10, saved with the others; 6 is the strength it had. 0 switches it off.

## D-163 — Planted feet in the turns; enemies keep apart
- **Turns on the spot (D-162), corrected:** the director saw the foot that should stay put slide. Two faults in the bake: the hips' small moves were dropped, and the turn was taken out about her hips while the game turns her about her origin (her hips sit 11 cm ahead of it). Now the hips are kept where they were in the room. Measured against the Mixamo clips, a planted foot now moves as little as in the mocap itself (5 to 8 cm over a quarter turn, the foot pivoting). The sim also counts the ticks she has turned (`turn_t`) and the view keeps the clip at that place, so the two cannot drift.
- **Still slides a little:** in the first 0.1 s (blending from her stance into the turn) and when she stops part-way through a step and blends back.
- **Enemies do not pass through each other:** two on their feet keep 0.6 m apart, centre to centre (`zombie.gd`, `_slide`). One whose step would overlap another is put beside it and a little round it (each keeps to its own side), so one blocked from behind works past instead of queueing; knockback obeys it too. One lying on the floor is not in the way.

## D-164 — Turns about a pivot; turns and reflection on her other body; the handgun magazine
- **Turns, corrected again (supersedes the bake in D-162/D-163):** the director saw each turn fall short and the body jump as the clip looped. A Mixamo turn ends a little way from where it began (10 to 19 cm), and looping it put her back at the start: the jump. A turn plus that small move is one turn about a point beside her, the pivot. `make_anims.py` now bakes each turn about its pivot and writes it to `fighter_root.json` (`turns`: pivot x, z and the loop's ticks); the sim turns her about that point (`turn_px`, `turn_pz`, in the state hash), through `_try_move`, so walls still stop her. A clip's start and end now meet within 2 cm, and a full turn brings her back to where she stood. Her origin moves up to about 0.2 m while she turns.
- The clips are not all 90 degrees: Left Turn is 123, Right Turn 96, the injured two 90. Each loop is that long (41, 32, 30 ticks).
- **Her unarmored body turns too.** It has the Mixamo skeleton, so the same bake runs on it: `make_anims.py <kuno_bare.glb> assets/models/anims/bare.glb --only=turn_left,turn_right` (`bare_root.json` holds its pivots). `ActorView` adds those clips to that body's own. The other armored clips could come over the same way; its walk, run and idle stay the director's own choices (D-121).
- **Clothes reflection on that body:** it had no reflection pass, so the settings slider did nothing on it. It now gets the same pass (`Body.with_latex`).
- **Handgun magazine:** Library item `magazine`, type ammo, 10 rounds, the director's model (12 cm, lying flat, `build_magazine.py`). Ammo goes to her spare rounds and takes no inventory space. One lies on the office floor at (1.7, 0.9).

## D-165 — Enemies can be hit halfway up; the magazine stands as modelled
- **Hit window:** a dropped enemy could not be hit from the blow that dropped it until it was fully on its feet (about 9 s with the fall, the lie and the 3.7 s get-up). The director: at least halfway up it should be hittable. For the last `RISE_OPEN` ticks of getting up (110 of 221) blows and shots land again (`Zombie.open()`); a hit there puts it on its feet at once with its restored HP, then hurts and staggers it as any blow. Aim and target picking use the same rule. Falling and lying are unchanged (lying, the leg sweep hits it, D-138); it still does not block while rising.
- **Flat items in the pickup window:** a model much thinner top to bottom than its other sides (a card, a phone; `FLAT` 0.5) is shown stood up, its top face to the viewer and its long side across, instead of edge on. Other items are unchanged (level, long side to the viewer).
- **Magazine (D-164, corrected):** the model stays standing, as the director made it, so the pickup window shows it that way. In a room the Library's `lay` lays it down; `lay` now tips a model that is thinner front to back over backwards, flat on the floor (the gun, thinner side to side, lies as before).

## D-166 — The reload: an arm reach, its sound, and it holds her still; the injector's model and sound
- **Reload motion:** no clip. `game/view/reload_reach.gd`, a skeleton modifier after the aiming clip: her left hand leaves the gun, goes to her waist by her left hip, waits a beat and comes back, then a short push seats the magazine. The hand's place is moved along that path and her shoulder and elbow are bent to reach it (two-bone reach). Her right hand keeps the gun up. No magazine is shown in her hand.
- **Rules (director):** a reload takes 60 ticks (was 70: the reload sound is a second long). While it runs she does not walk, turn, fire or dodge, and the gun stays up even with L1 let go. A blow stops it and no rounds go in (`reload_cancel`); the sound is cut too.
- **Sounds:** the director's `reload` at the start of a reload and `inject` when a healing item is used from the inventory (`heal_used`).
- **Injector model:** the director's `bloodex.glb` replaces the Forma model at the same path, same length (15.7 cm) and resting height, so placed ones stay where they are.
- **Tool:** `scripts/tools/build_item.py <source.glb> <out.glb> <metres>` readies a director-made item (it replaces `build_magazine.py` of D-164).

## D-167 — The injector is spelled BLOOD/EX
The director: the visible name is "BLOOD/EX Injector", as on the model's label (was "BLODEX Injector", D-057). Only the texts change; the item's id (`blodex`) and its keys stay.

## D-168 — Reload: elbow back, the empty magazine drops, the sound when the hand is back
The director's notes on D-166:
- **Elbow:** it bends back and down behind her, hardly out to the side (`ELBOW`), and the hand's path bows out much less (`SWING` 0.08).
- **The empty magazine** drops from the foot of the grip as the reload starts: the director's magazine model, falling, one bounce, then lying flat. It stays with the casings until she leaves the room. View only (`casings.gd`, `drop_magazine`). It has no landing sound: there is none for it yet.
- **Sound:** the reload sound now plays when her hand is back at the gun (`reload_seat`, tick `RELOAD_SEAT` 49 of 60), not at the start. Its tail runs about 0.45 s past the end of the reload. A reload cut short before that makes no sound.

## D-169 — The fresh magazine in her hand
The director: a magazine shows in her left hand on the way back to the gun. The director's magazine model, in her palm from the moment her hand is at her waist (0.40 of the reload) until it is seated (0.93), held upright like the gun's grip. View only (`ActorView._show_gun`).

## D-170 — The Windows build and tester releases
- **Build:** export preset "Windows" (x86_64, release, the game in `GhostRelay.exe` with `GhostRelay.pck` beside it, same file filters as the web preset). `scripts\build_pc.ps1` exports it to `builds\windows\` and zips both files to `builds\GhostRelay-windows.zip` (about 190 MB). Not code-signed: Windows SmartScreen will warn testers the first time.
- **Tester releases:** a GitHub pre-release on the private repo, tagged `tester-<date>`, with that zip attached. Only people with access to the repo can download it.
- A release build has no dev keys (F5, debug builds only).

## D-171 — An item's hint is a white glint of light on metal
- Director: the hint that shows where an item lies was a pulsing reddish blob at the model's origin, often a corner. It is now white and sits on the middle of the model (the centre of its bounds, after it is laid down).
- **Look:** a small steady white core with a faint halo, and every 2.6 s a four-pointed glare that opens, turns a little and closes in 0.9 s (longest rays 0.42 m across). Items start at different points in the cycle, so they do not flash together.
- **How:** one small shader on a camera-facing quad (`item_view.gd`), additive, still depth-tested against the painted room, drawn 12 cm towards the camera so the floor or desk under the item does not cut it. Supersedes the glint of D-057.

## D-172 — Magazines hold their rounds; her aim locks on one enemy; the empty gun clicks
- **Magazines (director):** her spare ammo is now magazines, each with its own rounds (`RoomSim.mags`; `spare` is their total, as the HUD shows it). A reload drops the magazine in the gun with whatever is in it: the gun is empty from that moment, and the fullest spare magazine goes in when her hand seats it. Rounds are never topped up from one magazine to another. Supersedes the filling from loose spare rounds of D-141 / D-166.
- **A dropped magazine with rounds left** lies on the floor as an item (under the gun, or at her feet when that spot is in a wall or prop) and is picked up like any other, as a spare magazine with those rounds. It stays in its room while she is away (`RoomSim.dropped`). An empty one is only the view's prop, as before (D-168).
- **A reload cut short by a blow** leaves the gun empty: the old magazine is already on the floor, and the new one stays with her.
- **Which item a dropped magazine is:** the Library's item of type "ammo" (`ItemKinds.ammo_kind`), so nothing names it in code (D-152). With a second gun this needs a field on the gun.
- **Aim lock (director):** as the gun comes up her aim locks on the nearest enemy in sight and stays on it: another coming nearer does not take it, nor does it drop when her target is knocked down or goes out of sight. The right stick left / right (keys `,` and `.`) moves the lock to the next enemy in sight on that side of the picture, wrapping round; one push, one switch. When her target dies she goes on facing the same way with no lock: she then turns by hand as with no target, picks one with the right stick, or lets go of L1 and aims again. Supersedes the every-tick nearest target of D-141.
- **Input:** two new bits in the mask, `AIM_L` / `AIM_R`.
- **Dry fire (director):** `sfx/gun/dry_fire.wav`, the director's click with the silence before and after cut (1.0 s to 0.16 s), plays when she fires an empty gun.

## D-173 — The pickup window waits a second before it takes an answer
- Director: for its first second (`RoomSim.PICK_WAIT`, 60 ticks) the pickup window takes neither YES / NO nor a change of choice, so a button still going down from the fight does not settle it unread. Where YES and NO will be, a bar fills; they show when it is full. The same for an item an event offers.
- The wait is in the sim (`pick_t`, in the state hash). The tests answer at once (`RoomSim.pick_wait = 0`) except the one that checks the wait.

## D-174 — Fainter floor reflections, stronger character shadows, contact shadows under enemies
- **Reflections (director):** a reflective surface's default strength is 0.5, was 0.85 (`RoomData.REFLECT_DEFAULTS`, and the editor's slider default in `schema.ts`). A surface whose strength is set in its room keeps that value (the office desk).
- **Shadows (director):** the shadow catcher darkens more: `gain` 0.9 to 1.35 and one light's darkest shadow 0.7 to 0.85 (`shadow_catcher.gdshader`). Supersedes the values of D-034.
- **Enemies (director: on the floor they seemed to float):** an enemy had no contact shadow at all. It now has soft dark patches on the floor under its hips, chest, head, knees, feet, forearms and hands (`zombie_view.gd`, `CONTACT`), each fading out as that bone lifts more than 14 cm off the floor. Standing, that leaves a patch at its feet, as she has (D-033); lying, one along the whole body.

## D-175 — Contact shadows for her too, and visible; hall floor 0.5; ammo in the handgun slot; the pickup bar's corners
- **Contact shadows (director: she had none either; stronger):** the per-bone patches of D-174 are now one script, `contact_shadow.gd`, used by her (both bodies) and the enemies. Her old single patch (D-033) is gone: like the first version of D-174 it was all but invisible, because the picture is blended in linear light, where a soft 35 to 60 % black barely darkens what the eye sees. The patch's shader now turns `dark` into the alpha that takes that share of brightness as seen (`1 - (1 - dark)^2.2`). Feet 0.92, torso 0.8, a foot's patch 0.5 m across; a bone keeps its full shadow up to 20 cm off the floor (an ankle in heels) and loses it over the next 35 cm. Supersedes D-174's numbers.
- **Hall floor (director):** its reflection strength is set to 0.5 in the hall's spec, whatever the default is.
- **Inventory (director):** a gun in its slot shows "rounds in it | spare" at the bottom left of the cell, as the weapon panel does.
- **Pickup bar (director):** a framed bar with the cut corners of the UI's other boxes (D-155), the fill inside the frame.

## D-176 — A window that waits for the player stops the room; contact shadows follow the body's shape
- **The room stops (director):** while a cinematic, the pickup window, the terminal, a puzzle panel, something to read or a message is up (`RoomSim.waiting()`), the view holds everything in the room still: `_world` stops processing, so bodies, effects and glints freeze mid-motion. The sim already waited; before this the enemies went on playing their clips. The settings menu pauses the whole tree as before (D-154).
- **Contact shadows (director: the round patches looked fake):** a patch is now laid along each part of the body, from one joint to the next (foot to toe, knee to ankle, hip to knee, hips to chest, chest to head, the arms), as long as the part is seen from above and a little wider than it, darkest along its middle and gone at its rim. It fades by the height of the part's middle: full to 13 cm, gone 22 cm higher. Standing, that leaves a small dark under each sole (0.62); lying, a body-shaped one (torso 0.55). Supersedes the round patches and numbers of D-174 / D-175.

## D-177 — Contact shadows wider than the body part
- Director: in the hall no contact shadow showed. The patches of D-176 were as narrow as the foot, and the cameras look down, so the foot itself covered them. Each patch is now wider than its part (a foot's 0.30 m across and 13 cm longer at each end, 0.8 dark; torso 0.6 m, 0.7), dark through the middle and soft from 30 % of the way out, so what shows is the soft edge round the part. Supersedes D-176's sizes; the shape along each part and the fade with height stay.

## D-178 — Contact shadows as in a rendered picture: a dark line at the outline, a faint wide shadow round it
- Director's reference (a render of her boots on tiles): the contact shadow is a thin, nearly black line right where the sole meets the floor, and a wide, faint darkening round it. No even soft patch.
- Each part's outline on the floor is a rounded bar (its real width, from joint to joint). Its shadow is drawn from the distance to that outline: a line 3 cm out (feet 0.92 dark, torso 0.88) and a faint shadow 20 cm out (feet 0.34, torso 0.38). The fade with the part's height stays (D-176). Supersedes the patch shapes and numbers of D-177.

## D-179 — Softer contact shadows that lean the way the room's lights throw shadows
- Director: the shadows of D-178 were too harsh and did not sit with the shadows the lights cast.
- **Softer:** the dark by the outline has no edge: it falls away smoothly from the outline (to about a third 2 cm out), and is weaker (feet 0.55, torso 0.55; was 0.92 / 0.88). The faint wide shadow is 0.22 (feet) and 0.26 (torso), was 0.34 / 0.38.
- **Direction:** the faint wide shadow is pushed away from the room's lights, up to 14 cm: the room view adds up each light's direction over the floor, weighed by its strength (`ContactShadow.lean`), so with the light from one side the shadow lies to the other, joining the cast shadow, and under an overhead light it stays centred. The dark by the outline does not move: that is where the body touches the floor. As the lights are aimed at her (D-034), enemies take her direction, as their cast shadows do.

## D-180 — The lights' cast shadows start at the soles and harden toward the contact
- From the director's note on grounding characters in Godot 4 (tight shadow bias and contact-hardening shadows, tight SSAO, a height-faded decal under each foot). What fits these rooms:
  - **Taken:** on the room lights, `shadow_normal_bias` 0.8 (default 2.0, which held the shadow off her feet) and `light_angular_distance` 0.6, so the cast shadow is sharp where she touches the floor and softer further from her. No shadow acne seen on her or the floor in the hall.
  - **Already there in another form:** the foot decal is what `contact_shadow.gd` does (D-174 to D-179), per body part and fading with height. A Decal node cannot be used: it projects on meshes, and the floor here is a painting with a depth image, not a mesh.
  - **Not possible here:** SSAO darkens the ambient light of shaded surfaces. The room is one unshaded painting, so it would darken nothing on the floor.

## D-181 — Inventory models use the whole card and are never cut
- Director: the turning gun was cut off at the top and bottom of its slot. A slot's model was drawn in a strip smaller than its card and sized by its longest side, so turned end-on to the camera it reached past the strip.
- A model is now drawn over the whole card (gear slots, belt slots, the equipped-weapon panel top to bottom), under the card's text, and sized by its corner-to-corner length (`FIT` 0.8 of the view), so no turn of it reaches the picture's edge.

## D-182 — Cast shadows keep their soft edges
- Director: with D-180 the shadows had a harsh, pixelated shape; the soft ones were better. The light's angular size (contact hardening) is taken out again: near the body it showed the shadow map's own pixels. The lower normal bias stays, so the soft shadow still starts at her soles. Supersedes that part of D-180.

## D-183 — Editor: a zone's corner dots and side bars are dragged straight off
- Director: sizing a zone took a click on the side, then a drag on the gizmo's arrow. Now a press on a corner dot or a side bar of the selected zone (floor, camera zone, door, area, patrol) drags it at once, over the floor under the pointer; a plain click still only selects it, and the gizmo is still there.
- The drag keeps what a gizmo move has: a side only slides across itself, the 5 cm grid, snapping to objects, a door's corner stays in the room. The zone's new outline shows in white while it moves; letting go writes it (one undo step).
- A dot or bar under the pointer wins over the gizmo's arrows, which often lie right over a side bar.
- The e2e checks now start from a copy of the rooms with what they assume (no camera locks in the office, default reflections in the hall), since the director edits the rooms.

## D-184 — Editor: a camera's marker follows while it is dragged
- Director: the camera's frame should draw and update while its controls are moved. Dragging the body or the look-at dot with the gizmo now redraws its frame, its turn and the dashed line on every move, not only on letting go. (The Properties fields already previewed live.)

## D-185 — Editor: a selected camera shows its view in the 3D view's corner
- Director: with a camera selected in the 3D view, a small view through it shows in the lower right corner (16:9, up to 360 px wide), labelled with the camera's id. It is the room and her figure as the camera sees them, without zones and markers, and it follows a drag of the camera's body or look-at dot (D-184) and the Properties fields.
- Only in the 3D view: the top view stays clear, and the Camera view is that picture already. It shows the 3D room, not the painting.

## D-186 — Editor: the room is sized in its own 3D and top views
- Director: change the room's size from the room's 3D view, not only on the map (D-060). Each wall now has a grey bar at its foot at all times; dragging it moves that wall in or out (D-183's direct drag), with nothing selected first. Selecting the floor still shows its corner dots.
- The room's panel (nothing selected) and the Floor panel have the map's Size field (w, d), which stretches the floor about its middle. Doors still follow their wall in (D-059).

## D-187 — Editor: Alt moves both sides at once
- Director: with Alt held while a side is dragged, the opposite side moves as much the other way, so the shape grows or shrinks from its centre. It holds for every zone's side bar and the walls' bars, dragged directly or with the gizmo's arrow. The shape is stretched across the dragged side about its middle (a rectangle's far side moves exactly opposite; an odd shape keeps its proportions), and never through its own middle.
- A prop's or a glass area's scale gizmo already sizes it about its centre (its height from its base), so Alt changes nothing there.

## D-188 — Props: five primitives, and joined props
- Director: the toolbar's "Add box" becomes a dropdown of primitives, and primitives can be joined into a single prop.
- Shapes: box, cylinder, sphere, cone and wedge. Round ones (cylinder, sphere, cone) stand upright: w is their diameter and they don't turn, as the cylinder already worked (D-058). The sphere is w across and h tall. A wedge is a ramp: full height at its back (-z), nothing at its front (+z). A round shape's footprint is the cylinder's 12-gon; a wedge's is its box. The prop panel's Box/Cylinder switch is now a Shape list.
- A joined prop has `parts`: primitives with their base centre and yaw in the prop's own frame. The prop keeps one name, look and behaviour (colour, glow, blocks, glass, events). Its `pos` is the middle of its parts' base and its `size` is their bounds, kept in step by the editor, so moving, turning and the scale gizmo work as for any prop. Resizing scales the parts.
- Joining: the prop panel's "Join with…" lists the other props, nearest first, and joins the picked one into the selected one. Its primitives stay where they were in the room. Its own name, look and events go, and the status line says when events still name it. "Add a part" puts a new shape on top and joins it in. Each part can be edited, or removed, in the Parts list. "Split into separate props" gives every part back as a prop of its own (name, name_2, …). 3D models and locked props can't be joined. Setting a 3D model on a joined prop drops its parts.
- Everything that draws or blocks reads a prop as its "solids" (itself or its parts, moved and turned by the prop): `solids()` in schema.ts, `_solids` in build_room.py and `Greybox.solids` in Godot all agree. A blocking joined prop gives one obstacle per part. room.json keeps `parts`, so the shadow catcher and the greybox draw each part. The sim's sight walls, interaction reach and bullet targets use the prop's bounds, which keeps trig out of the sim (D-005).
- Blender builds a joined prop as one mesh object, so it is one layer in the room PSD (D-032).

## D-189 — Editor: a duplicate lands on the original's exact spot
- Director: Ctrl+D puts the copy at the same exact spot. This covers the panel's Duplicate button and the outliner's too, since they share one function. It used to be 0.5 m off (D-066).
- The copy is selected, so the gizmo moves it off the original. Everything else stays as before: a free name or id, and the copy of a locked prop is unlocked (D-068).

## D-190 — Editor: a view cube in the 3D view's corner
- Director: a cube in the 3D view's bottom-left corner that turns with the view. Its faces read TOP, BOTTOM, FRONT (+z, toward the viewer), BACK, LEFT and RIGHT, and x, y and z axes stick out of it in the move gizmo's colours.
- Clicking a face, edge or corner turns the view to look from that side, with a short ease. The part under the pointer lights up. Dragging the cube orbits the view around its target, as dragging in the view does. The house button above it goes back to the view the room first opened with.
- Bottom-left, because the bottom-right corner holds the selected camera's small view (D-185). It shows in the 3D view only: the top and camera views have fixed directions. It has its own small renderer, so the room's render loop doesn't change.

## D-191 — Editor: select several things with Shift or Ctrl
- Director: Shift-click or Ctrl-click, in the view or the outliner, adds a thing to the selection, or takes it out if it was already in. The last one clicked is the one the Properties panel shows. A plain click or Escape selects just one again. Things are added whole: a corner or side counts as its zone, and a camera's zone counts as the camera.
- A bar over the panel says how many are selected, and its × keeps only the one shown. The others are outlined in the view and lit in the outliner.
- With several selected, the move gizmo moves them all by the same amount, and they follow live while it is dragged. A camera's aim and zone, and an enemy's patrol area, go with it. Turning and resizing still act on the shown one only. Duplicate (Ctrl+D) copies them all, each onto its own spot (D-189), and selects the copies. Delete deletes all but the locked ones, and the status line says how many stayed.
- When all of them are props, the bar has "Join into one prop" (D-188): the rest join into the one shown.

## D-192 — Editor: the toolbar's add buttons are one Add menu
- Director: the row of add icons becomes a single "Add" dropdown with icons and labels. It is grouped as Shapes (box, cylinder, sphere, cone, wedge, and a 3D model upload), Scene (light, camera, door, see-through area) and Gameplay (spawn point, enemy spawn, item, 3D mesh, area). It replaces D-188's separate shape menu. The outliner's + buttons stay.

## D-193 — Editor: a right-click menu in the view
- Director: right-click in the 3D, top or camera view opens a menu. A right-button drag still pans the view; only a click opens the menu. Right-clicking a thing that isn't selected selects just it first. Right-clicking one of several selected keeps them all. A camera's zone covers the floor, so right-clicking it counts as right-clicking the floor unless that camera is selected.
- **Nothing selected:** the Add menu (D-192). The new thing goes where the click was, if that is on the floor.
- **One thing:** Frame in view, Duplicate, Delete and Lock/Unlock, then its own actions. A prop has Shape ▸, Add a part ▸ and Split (D-188). A camera has Look through it and Aim at its zone's middle (D-069). A prop, item, 3D mesh or see-through area off the floor has Put on the floor.
- **Several:** Frame in view, Duplicate, Delete and Lock/Unlock all, plus Align ▸:
  - across (x): left sides, middles or right sides;
  - in depth (z): backs, middles or fronts;
  - height: bases level, or all on the floor;
  - spread evenly across x or in depth, which needs three or more.
- Sides and middles line up on the selection's own outer edge or middle. Spreading evenly keeps the outermost two where they are. Each thing is lined up by its box: a prop's footprint and height, a zone's outline, otherwise its point. Locked things stay put. When all of them are props there is also Join into one prop (D-188).
- Every menu ends with Add here ▸ and Select none. The menus share one panel with the toolbar's Add menu, and their submenus open on hover.

## D-194 — Library: upload a .glb for an item or mesh type
- Director: the Library's 3D model fields take a .glb from the PC, not only the ones already listed. Each one has an "Upload a .glb" button beside it. The file becomes that type's model at once, and is kept when the Library is saved.
- Item types' models go in `assets/models/items`; 3D mesh types', like the room editor's uploads, in `assets/models/props` (both are in the editor's commit paths). Names are made safe (lower case, digits and _, at most 40 characters) and the file must really be a .glb. The server takes `PUT models/<folder>/<name>`, with the folder props or items only.
- Godot imports a new model the next time it runs (scripts\test.ps1 or run.ps1) before the game can use it.

## D-195 — Placed 3D meshes have a size
- Director: a 3D mesh placed in a room can be sized. It has `scale` [x, y, z] against its model's own size (0.05 to 20; absent = as modelled). Its panel has a Size slider that scales all three at once, and the three axes can be set separately. The scale gizmo (R) sizes it too.
- In the game the model, its floor shadow and the floor it blocks are all scaled. The block is its type's [width, depth] times the x and z scale, swapped by a quarter turn as before (D-121). The editor's orange outline shows the same.

## D-196 — Library: a preview of each model, and how it is shown in the windows
- Director: an item or mesh type's page shows its model as the game shows it. One preview is the pickup, examine and read window (pickup_window.gd). Items carried on the belt or in a weapon slot also get one for the inventory icon, with its blueprint look (terminal_screen.gd). Each preview has the game's own fit and camera. Dragging it looks around (only the look, nothing is saved), and Spin turns it as the game does.
- Each window has its own framing on top of the automatic fit, saved as the type's `show.dialog` and `show.inventory`:
  - turn (about the vertical), tilt toward the viewer and roll, in degrees, applied in Godot's YXZ order;
  - zoom;
  - for a flat thing lying down, "auto", "always stood up" or "as modelled". In the window, auto stands it up when it is flat (D-165); in the inventory, auto leaves it as modelled.
- Settings left at their defaults are not saved. "Back to the automatic fit" clears them all.

## D-197 — Enemies lying in wait
- Director: an enemy spawn can start lying on the floor (`down`). It lies still in the zombie's fallen pose, already landed, until it is woken. Then it gets up with its usual stand-up and hunts her at once, without the scream it gives on first seeing her.
- It is woken by:
  - the event action "Wake an enemy lying in wait" (`wake`, by the spawn's id), for example when she walks into an area;
  - a blow or shot aimed at it;
  - her leg sweep, which lands as on any enemy on the floor;
  - with `wake_sees`, the moment it sees her. Without it, it lies still even in plain sight.
- It comes back lying down each time the room is built again, as the rest of its spawn does.

## D-198 — Renaming rooms
- Director: a room can be renamed on the world map, from the selected room's panel.
- Its id is its folder, so renaming changes these:
  - The folder moves, and so do its PSD sources (`assets/source/rooms/<id>`).
  - Each image's `.import` names the new path and Godot's import file for it (`<file>-<md5 of its path>`). Godot imports them again on its next run.
  - Everything that names the room is changed: its spec's id, every door leading to it, every event in any room or in the Library that names it, and its place on the world map.
- The old files go to the backup folder first.
- Not changed:
  - Saved games that were in the room under its old name.
  - The tests' own uses of `hall` (the fallback room when no room has a "start" spawn).

## D-199 — A zone moved with the gizmo shows its new shape as it goes
- Director: dragging an area with the move gizmo draws its new shape, filled and outlined, as it moves, as a dragged camera does (D-184). The same holds for a door, a camera's zone, a patrol and the floor, and for moving one corner or side with the gizmo. Dragging a corner dot or side bar directly already did this (D-183).

## D-200 — A thing's Events section keeps the event being edited
- Any event can be set off by anything (its WHEN) and act on anything (its DO), in this room or another. A thing's Events section is a view of the room's events: those that name the thing in their trigger, a condition or an action.
- Director: an event added or changed in a thing's section stays listed there while that thing is selected, even when it doesn't name the thing yet (for example its trigger was just changed to "Player walks into an area"). Until it does, it is marked "not about it yet".
- A new event for an enemy spawn starts as what sets it going: for one lying in wait (D-197), "Player walks into an area → Wake it"; for one switched off, "→ Switch it on"; otherwise "It dies".
- The view updates where things are before picking. A click in the first frame after the scene was rebuilt (just after an undo) used to miss what had just been built.

## D-201 — Events can ask a YES / NO question
- Director: a new action, "Ask a question (YES / NO)" (`ask {text, no_var}`), asks in the pickup window. The thing the event is about turns on the left, if it has a model, with the question beside it. Without a model the question goes across the window. YES / NO sit below, chosen and settled as in the item offer (D-057, D-173), and the room waits meanwhile.
- YES goes on with the event's next actions.
- NO ends the event there, as the item offer does. If "NO sets variable" is given, that variable is set to 1, which sets off its own "a variable changes" events.
- An answer is used elsewhere through variables: YES's next action sets one (`set system_on 1`), and other events check it in their IF.

## D-202 — Particle emitters, and particle presets in the Library
- Director: a new room entity, the particle emitter (`emitters` in the spec, passed to room.json by both builders). It is placed on a surface: the floor, a wall, the ceiling or a prop's face. It has `pos`, the surface's `normal` (particles leave along it), a Library `preset`, `rate` and `size` (× the preset's), an optional `id` and `off`.
- In the editor:
  - Add › Particle emitter puts one on the surface that was right-clicked (or on the floor in the middle of the view).
  - Dragging it slides it over the surfaces under the pointer, the ceiling when seen from below, and turns it to face out of them. It has no gizmo.
  - Its panel sets the preset, amount, size, the way it faces, and "Starts switched off".
  - The view draws its particles live. It has its own visibility switch and outliner section.
- Events: "Switch a particle emitter on / off" (`emitter_on`, `emitter_off`, by id, in this room or another). The state is kept like other event state (`emitter_on`, KEPT). When an emitter is switched off, the particles already in the air finish their lives.
- The Library has a Particles section of presets. Each preset has:
  - its sprite and blend;
  - amount, lifetime, speed, spread, rise, drag, start and end size, 2 to 4 RGBA colour stops over a particle's life, spin and source radius;
  - an optional flickering light (colour and strength, lighting the characters);
  - optionally another preset it "comes with" at the same spot.
  A Library without the section starts with smoke, gas, fire and fire's smoke (`PARTICLE_PRESETS`), which were also written into `assets/library.json`. Each preset page has a live preview (on a floor, a wall or a ceiling, with a 1.8 m figure for scale) that follows the game's rules.
- In the game (`game/view/emitter_view.gd`), emitters are CPUParticles3D:
  - billboard quads that keep their scale, sorted by depth;
  - soft (proximity fade), so they melt into the painted backdrop, which writes the room's depth;
  - already going when she comes in (preprocess).
  - Smoke and gas are lit per vertex by the room's character lights (on the fighter layer), so they are as bright as the painting around them. Unlit smoke looked self-lit in a dark room (no placeholder effects, D-136). Fire glows (unshaded, additive).
  - Preset colours are sRGB in both the game and the editor.
- Sprites: `scripts/tools/gen_particles.py` makes `assets/textures/fx/smoke.png` (ragged puffs) and `flame.png` (teardrop licks), 2 × 2 variants each, from fractal noise.
- Dev flags: `--gr-fx=preset@x,y,z[@normal]` places emitters for a test run; `--gr-off=particles` hides them.

## D-203 — An event's trigger or action can name several things
- Director: when an event field names a thing, it can name more than one. Examples: several emitters for "Switch a particle emitter on", or several areas for "Player walks into an area".
- Which fields: those of triggers and actions that name things (items, doors, 3D meshes, static meshes, areas, enemies, emitters, panels, cinematics, timers). Conditions, variables, rooms, spawns, cameras, states and files stay one name each.
- In the data, one name stays a plain string, as before, so no event changes. Several are a list (2 to 32, repeats dropped, a list of one saved as one name).
- In the game:
  - A trigger with a list goes off for any of the things named.
  - An action with a list is split into one action per thing when it is queued, in order. A cinematic, panel or question for each therefore comes after the one before, instead of all at once.
  - The interact and hit index counts each thing named.
- In the editor:
  - The field shows one box per name, each with × to take it out, and a "+ or another …" (trigger) or "+ and another …" (action) button. The button adds the next thing not yet named.
  - An event's summary reads "area1 or area2" and "fx1 and fx2".
  - Renaming a thing renames it inside lists. A thing's Events section lists events that name it anywhere in a list.

## D-204 — Particle emitters build up when switched on; "Already going when she comes in"
- Director: an emitter switched on by an event starts from no particles and builds up at its rate. Before this, it was already full, because the prefill (Godot's preprocess) ran again whenever it was switched on.
- Bug fixed: an emitter that starts switched off was still built with the prefill. On room entry and on F5 this showed a room full of gas that blew away in a second or two (lab_storage). An emitter is now switched off before it is added to the room, and gets no prefill unless it is on as she comes in.
- A new emitter setting, "Already going when she comes in", is on by default. Off (`cold: true` in the spec), the emitter starts from nothing on room entry as well. It is only shown for emitters that don't start switched off.
- The editor's view follows `cold`. The Library preview has a "Switch on" button that shows the build-up.

## D-205 — Sparks: particles that come in bursts
- Director: a Library particle preset for electric sparks from broken electronics (short circuits, metal scraping metal). Tiny, nearly one pixel, white-hot dots that turn yellow, then orange, and fade over their life. They jump out in groups of 5 to 10 and fall in an arc.
- New preset fields, edited in the Library's Particles page:
  - `burst: [fewest, most]` and `gap: [shortest, longest]` (s): "Comes out: in bursts". Instead of a steady stream, groups of that many at once, a random gap apart. `amount` is unused then. The emitter's `rate` shortens the gaps.
  - `soft` (m, "Soft edge"): how far from a surface a particle melts into it (0.35 m before, still the default). Sparks are born on the surface, so theirs is 0.01 m, or they would be invisible at first.
  - A new sprite, `spark`: a hard white core with a faint glow (`gen_particles.py`, 32 px cells).
- The "sparks" preset: additive, 0.8 s life (each 50–100 % of it), 2.4 m/s out within 70°, rise −9.8 (they fall as a stone), drag 0.4, 0.024 → 0.016 m. Colours white-hot → yellow → orange → dark red, faded out. Gaps 0.25–2.2 s. Its light (1.2, warm white) flashes with each burst and dies in about 0.1 s, instead of a fire's flicker.
- In the game (`emitter_view.gd`), a burst preset is a pool of 4 one-shot CPUParticles3D, explosiveness 1, taking turns so a burst doesn't cut off the one before. The view picks each burst's size and gap with the engine's randomness, which is fine there (the sim never sees it). No prefill: a burst emitter looks the same at any moment.
- The editor's preview follows the same rules. The Rise slider now goes down to −10.

## D-206 — Dialogs mark the chosen answer in blue; particle emitters get a move gizmo
- Director: in dialogs (the pickup window's "Pick it up?" and the Ask action's questions, `pickup_window.gd`), the chosen answer is no longer yellow. It is a deeper, stronger blue (`#4f9dff`) than the pale blue-grey of the other answer and the hints.
- Director: particle emitters have the move gizmo, like the other things in a room. It supersedes D-202's "It has no gizmo".
  - The gizmo's arrows and planes move the emitter freely (with the snaps); it keeps facing the same way.
  - Its middle, and the emitter itself, still drag it over the surfaces and turn it to face out of them (D-202).
  - Several selected things move together, emitters included (D-191).
- The editor's browser test now checks the emitter it adds, not the room's first one: the office has an emitter of its own.

## D-207 — Button prompts are the button's glyph and the action, not "Press X to …"
- Director: prompts such as "Press X to exit" become the device's glyph and the action alone: "(X) Exit", as the other hints already are (D-120).
- The reading window (`pickup_window.gd`) shows the interact button's glyph and "Exit" (`READ_EXIT`). The old text named X, which is not the button that closes it on any device: interact does (K, A, or cross).
- Director, further: the title's "PRESS START" is the Start button's glyph and "Start" (`GR_START_GAME`, drawn large by `hud.gd`). Item descriptions can name a button as `{action}` (e.g. `{tab_l}`): `ButtonHints.fill()` writes the device's button in brackets, "(L1)", "(LB)" or "(Q)", where a description is shown (reading, the terminal). The handgun's description ends "{tab_l} Aim (hold)." instead of "Hold L1 to aim.", which was wrong on the keyboard and Xbox.

## D-208 — The room's lights colour the characters; the studio light is turned down
- Director: the room's lights did not seem to light her or the other 3D models. They did, but the neutral studio light (D-023) was about three times stronger and washed out their colour: under lab_storage's red lamps she looked grey.
- The studio light is kept, much lower: without it, she is too dark away from the lamps. `STUDIO` 0.6 → 0.25.
- The room lights are stronger and fall off more gently with her distance from them: `ROOM_LIGHT` 1.6 → 2.2, and the falloff (1 − distance / range)^1.5 instead of squared. Supersedes the values of D-034.
- Checked in lab_storage (she takes the red and stays readable), the office (only the zombie under its green lamp turns green) and the hall.
- The still models' fixed lights (D-123) are unchanged; they take the same lower studio light.

## D-209 — The title: the logo, Start, then modern or tank controls
- Director: before the level loads, a logo screen with a Start prompt. Then a question, tank or modern controls. Then the game loads.
- `game/title.gd`, run by `boot.gd` before the loading screen (D-148). The order is: title, then loading, then the first room. `--gr-play` skips it (as it skipped the street mode's title), and so does `--gr-street`.
  - **The logo:** the director's `logo.png` (transparent background), cropped to its content and scaled to 1366 px wide (`assets/textures/ui/logo.png`). It fades in over a dark radial background. Under it, the Start button's glyph and "Start" blink, in the button-hint style of D-207 rather than the words "PRESS START". Start or the interact button go on.
  - **The question:** "How do you want to move?", MODERN or TANK, left and right to choose. The chosen one is marked in the dialogs' blue (D-206), with a line saying what it means. "(interact) Confirm" goes on. It opens on the setting already saved, and the choice is saved (`Settings.tank`, D-154). A note says it can be changed in the settings at any time.
- The title's input is read outside the sim, and nothing it does reaches a run (D-005).
- Test runs (`--press`, `--screenshot`) skip the title too, since they would wait on it forever. `--gr-title` shows it in a test run; the boot node then runs the dev presses and screenshot, which happen once a game (`Dev.ran`), so the room's own dev node doesn't replay them.

## D-210 — Zombies attack sooner and connect more often
- Director: the zombies should be more dangerous, more likely to attack and to land a hit. The biggest problem was their build-up before a swipe.
- Before, from her coming into reach to the blow landing took about 1.2 s on average: 0 to 1 s of hesitation (none one time in five), then a 0.67 s wind-up. It also only started once it faced her within about 32°, and it turns slowly. Now it takes about 0.65 s:
  - Before a swipe it hesitates at most half its type's `delay` (0 to 0.5 s by default). Hesitation before reacting and setting off is unchanged (D-157).
  - `eager`, the chance it swipes at once, defaults to 0.4 (two in five) instead of 0.2 (D-158).
  - The wind-up is shorter: the hand starts forward at tick 22 (was 30) and is furthest out at tick 30 (was 40). The recovery, her chance to punish it, keeps its length (the swipe still ends at 88).
  - It starts a swipe from 1.05 m (was 0.95), facing her within 45° (was about 32°); it keeps turning to her through the wind-up.
  - The blow lands within 1.15 m (was 1.05), so a step back during the wind-up no longer always escapes it.
  - It rests 35 ticks after a swipe before the next (was 50).
- The editor's defaults and hints follow (`eager` 0.4; "Hesitation, at most" says a swipe waits up to half of it).

## D-211 — The loading screen fades out, and the game fades in
- Director: fade out the loading screen and fade in the start of the game.
- When loading is done, the loading screen's words and bar fade to black over 0.45 s (`loading.gd`).
- Then the first room fades up out of black over 1 s, eased in and out (`boot.gd`): a black layer over everything (canvas layer 50, above the game's windows) that fades away. It waits 3 frames first, so the room's first, heavier frames are drawn under the black and the fade doesn't stutter on them.
- Test runs (`--press`, `--screenshot`, without `--gr-title`) skip both fades, so screenshots aren't darkened. The street mode has neither.


## D-212 — Deleting a room keeps the world's start settings
- Deleting a room in the world map saved only the room list, so it dropped `start` (`{"armored": false}`, D-124) and new games began armored. It now saves the whole world file without that room. `world.json` got its start setting back.

## D-213 — Single-player scope and development priorities (director, 2026-12-15)

- The fixed-camera game is single-player. This supersedes the co-op plans in D-007 and D-011.
- Develop the design editor and game mechanics in parallel. Focus on gameplay feel before deciding how body transfer works. Defer story until the director is satisfied with the engine, editor and mechanics.

## D-214 — Development responsibilities (director, 2026-12-15)

- Codex leads development on a separate branch from main and makes technical decisions within scope. The director retains creative and scope decisions.
- AGENTS.md is the Codex entry point. CLAUDE.md holds the shared workflow and command reference.

## D-215 — Combat training and tuning (2026-12-15)

- Director chose a repeatable encounter and editor tuning as the first gameplay feel task. The isolated `training` greybox uses standard room data and a `practice` spawn. The room editor owns its layout and enemy positions.
- `scripts\training.ps1` opts into debug training with `--gr-room=training --gr-training`. F5 builds a fresh simulation from the latest room and settings. The training panel selects the first zero to three enemy entries and can suppress damage.
- The editor validates and writes checkout-local settings to ignored `temp/combat.json`. Two browser-local presets support comparisons. Campaign defaults stay in code until the director chooses changes.
- Attack phases, root motion and animation sampling use the same per-simulation timeline. Recovery scales the walk exit and the double kick retains its relative second hit. No new combat actions or cancel rules in this pass.

## D-216 — Training room grid matte (2026-12-15)

- The director requested a classic fighting game training grid. Camera a uses one-metre panels with 10 cm ticks, red axes, a centre ring and a dark apron beyond the playable floor.
- The editor locks the painted camera. After changing its framing, regenerate both the matte and planar depth with `node scripts/tools/training_grid.mjs` (Node 22+), then run `scripts/training.ps1` to refresh the environment and import. The generator assumes a centred rectangular floor and an open camera side.

## D-217 — Melee responsiveness pass (2026-12-15)

- Director requested a combat tuning pass. The second punch starts in 6 ticks, the hook in 8 and the opening kick in 8. Shorter light hit pauses and recoveries keep the hook and finishers distinct. Step-in limit increases from 30 to 36 cm. Training can compare both timing sets.
- A connected opening kick can link to the hook on punch from contact onward. This extends D-035 and D-036. A kick reached through a punch chain cannot link back to the hook.
- Buffer a directional dodge for 7 attack ticks, preserving the camera at input. Pause the buffer during hit-stop. Grounded hits open after two ticks, misses after four recovery ticks or the end of recovery if shorter. Airborne moves use their walk exit. No invulnerability. A strike tapped in the last seven dodge ticks comes out on landing.
- Neutral combo follow-ups prefer the prior eligible opponent. A directed attack weighs alignment and distance. Overlapping contacts prefer the aimed enemy, then the closest valid contact.

## D-218 — Give attacks more weight (2026-12-15)

- Director found D-217 too fast with little separation between moves. Preserve the opening jab startup. Extend subsequent wind-ups, recovery and hit-stop. Hold the exact contact frame. Knockdowns pause for 14 ticks.
- Give queued attacks seven ticks of follow-through after hit-stop or a missed active window, capped by recovery. A held direction cannot discard a queued attack. Grounded dodge exits remain available two ticks after hit-stop.
- Expose follow-through in training and compare D-217 against D-218 without changing the encounter.

## D-219 — Shorter run-up and longer running kick (2026-12-15)

- Director found the running kick hard to trigger and connect. Run for 12 ticks (0.2 s) and kick toward a standing enemy up to four metres away. Keep the 2.5 m wall trigger. Training exposes both run-up and enemy range.
- Choose one visible target ahead at takeoff. Ease extra travel into the baked leap to bring the foot to contact. Shorten it for an approaching opponent. Preserve strike reach, collision checks and a fixed heading.

## D-220 — Keep close opponents in front for dodges (2026-12-15)

- Director reported that walking turned intended dodges into unsupported forward dodges. Armoured modern movement faces a visible aggressive enemy within 2.5 m, keeping it until 3.3 m, cover or a fall. Hitting or being hit can change focus. Running keeps free steering.
- Resolve side and back dodges relative to the opponent even after the 14-tick direction window. Accept diagonal sidesteps in combat. Preserve D-161 outside combat, tank controls and the rule against forward dodging.

## D-221 — Smooth crowd movement and impact displacement (2026-12-15)

- Investigating visible jumps in three-enemy training showed crowd separation rotating a whole collision radius per step and knockback moving a third of a heavy shove at once.
- Move around neighbours by a stride. Limit scenery corrections and ease enemy knockback at up to 8.5 cm per tick. Ease the player's own shove and turn enemies through rear headings gradually.
- Apply the existing stand animation origin offset over its 30-tick blend, keeping the final position. The running kick keeps its authored travel and extra leap.

## D-222 — Running kick strikes twice (2026-12-15)

- Director requested an extra hit as the first leg rises. The right leg can hit once during baked clip ticks 9 through 32. The heavy strike keeps its existing window and can land independently.
- Check the rising leg after travel, with a shorter reach, a 6 cm push and up to five ticks of hit-stop. Only the heavy strike can trigger props. Training displays both windows as startup changes.

## D-223 — Stabilise painted backdrop depth (2026-12-16)

- Reproduced intermittent black floor lines and wall speckles in training. The affected pixels followed the packed depth values.
- Project axial distance directly in backdrop.gdshader. Reconstruct the camera ray only for reflections. Keep the existing depth bias, shadows and antialiasing.
- The director confirmed the fix in play. The exact GPU trigger remains unconfirmed.

## D-224 — Training camera cut and combat camera hold (director, 2026-12-16)

- Director chose to test fights across camera cuts in training, then hold cuts during fights. Both assessments named cuts during exchanges as the main risk for fixed cameras.
- The `training` room gains camera b, about 88° from camera a. Zones meet at x = 1 m, one metre from the preserved `practice` spawn. `training_grid.mjs` paints every camera, opening the side each camera stands beyond, and marks the cut with a dashed amber line. Camera a's matte and depth are unchanged apart from that line.
- While a hunting enemy is within 3.3 m, a cut out of the current camera waits `COMBAT_HOLD` (40 ticks) unless the player goes `COMBAT_MARGIN` (1 m) past its zone first. Outside fights, D-084's cut and cool-down are unchanged. Event-held cameras still win.
- Cameras may set `combat_hold` (0 to 120 ticks, 0 = off) and `combat_margin` (0 to 3 m) in spec.json, carried into room.json by the editor and build_room.py. The room editor shows them outside the framing lock. The Combat panel tunes the defaults in training as `cam_hold` and `cam_margin`.
- Risk: a camera must keep the player in frame for the margin beyond its zone. Reduce or switch off the hold on cameras that cannot.

## D-225 — Enemies take turns to attack (director, 2026-12-16)

- Director chose enemy turn-taking so three-enemy tests measure the controls, not overlapping hits. Both assessments list unfair overlaps and attacks from outside the frame.
- At most `MAX_ATTACKERS` (1) swipes may be between their start and their blow. A waiting enemy stops at `WAIT_GAP` (1.3 m), just beyond `ATTACK_REACH`, and faces the player. Turns go to the first enemy in list order, so the simulation stays deterministic. Counters after stagger (D-109) also need a turn.
- No swipe starts unless the camera in use shows the enemy's chest, 5% in from the picture's edges (`RoomSim.in_view`). The enemy still chases and waits at 1.3 m.
- Zombies have no sidestep or retreat clips, so waiting enemies stand rather than circle. Circling needs those animations first.
- Training tunes `attackers` (1 to 3) and `offscreen` (0 or 1) in the Combat panel. Three attackers with off-screen attacks restore the earlier behaviour.
- Two hall chase tests opt out of the off-screen rule, because the zombie reaches the player just below the junction camera's picture. In play, such an enemy waits unseen until the player moves it into view.

## D-226 — Armor cinematic changes picture through a blur (director, 2026-12-16)

- Director added `armor_on_2.png` and asked for: the current pan up, a fast, progressive, heavy Gaussian blur, the change to the second picture, the blur undone and a quick pan down.
- A scrolling cinematic may name a second picture, `then`, with `blur` (seconds each way, 0.35) and `down` (seconds of the pan down, 1.5). `armor_on` uses them, with a 3 s pan down (director: 1.5 s was too fast). `Library.cine_phases` gives both the sim's length and the view's timeline. X while it moves jumps to the end, the second picture at its foot.
- The blur reads the screen texture, whose mipmaps Godot filters with a Gaussian, at up to mip level 6 with nine smoothing taps. It builds quadratically to the change and clears the same way after it. The scene images need no mipmaps.
- The Library's cinematic editor sets the second picture and both durations.

## D-227 — Opening comic page (director, 2026-12-16)

- Director supplied two videos of the character in the tank, to play before gameplay as a comic page whose panels advance the story. Asked not to zoom into the videos, because their camera moves are generated.
- New cinematic kind `comic`: `panels` in order, each a video or picture with `seconds`, a screen box `rect`, `tilt` and `from`. Each panel slides in over 0.7 s from its side and settles from a tilt with a slight overshoot. Its video starts as it arrives. The next panel comes when the previous one has played, and the page holds for `hold` seconds after the last. X skips it.
- A panel shows its whole picture in its own shape, centred in its box, with a light border and shadow: no crop, no zoom, no page movement. Earlier panels stay on their last frame.
- `Library.comic_times` drives both the sim's length and the view (`game/view/comic_page.gd`).
- The Library's `intro` holds `float1.ogv`, `float2.ogv` and `wake3.ogv` as three portrait columns, converted with ffmpeg to Theora and Vorbis. The `start` room's "game starts" event plays it, so dev starts in other rooms and training skip it. `.ogv` files go through Git LFS.
- The Library editor edits comic panels: file, timing, box, tilt and entry side.
- F5 (D-137) at the start spawn of the opening room also replays the "game starts" events, so the intro can be watched again. Its view opens at full strength with no fade, here and at a new game, so the room never shows first.

## D-228 — Comic panels turn to ink (director, 2026-12-16)

- Director asked that each panel's last video frame turn into a black-and-white comic line version.
- Director's reference is manga inking: white paper, crisp black contours and flat solid blacks, without halftone. `comic_ink.gdshader` draws lines from a difference of Gaussians on brightness, on the darker side of edges, and solid black below 20 % brightness. It takes the strongest edge within half a screen pixel, so thin strokes stay joined when a panel is drawn smaller than its video. The blur is never narrower than 0.6 of a screen pixel (director: wider made the strokes too thick).
- Before inking, each panel's last frame is measured once and brightened toward an average of 0.42, between 0.7 and 3 times. Dark wide shots then ink like the close-up.
- When a panel has played its seconds, its frozen last frame cross-fades to the ink version over 0.8 s, eased, before the next panel arrives. The finished page holds as an inked page.
- On by default. A comic page with `"ink": false` keeps colour. The Library editor has a toggle for it.

## D-229 — Putting the armor on is a comic page of cut pictures, with a page turn
**Date:** 2026-12-16
**Supersedes:** the armor pan, blur and pan down of D-226 (`armor_on` is no longer a scroll; scroll cinematics keep `then`, `blur` and `down`).
- Director: instead of the scroll, comic panels with pans, zooms and horizontal cuts of the two armor pictures, each inked after its cut like the intro (D-228).
- A comic panel showing a still can be cut: `view` [x, y, width] is the point of the picture at the panel's middle and the share of its width shown, filling the panel's box; `view_to` is where that view has moved by the end of its seconds (a pan, a zoom or both, eased). The cut never shows past the picture's edges. A video is always shown whole (D-227).
- `page: true` on a panel starts a new page. The page before turns over from its left edge like a book's (narrowing, lifting a little, darkening, with a lit edge and a shadow cast on the page under it) over `COMIC_FLIP` 0.8 s, and the panel comes after it. Each page has its own dark sheet so the turning page reads as paper.
- `armor_on`: three fast close-up strips of the first picture (face, gauntlet, ankles; 0.9 s each), then its full picture with a pause (2.6 s); the page turns; three strips of the second picture from the bottom up (boots, belt, eyes and mask), then its full picture (2.8 s). Director tried stacking the second set over the first and preferred the page change.
- The Library editor edits a panel's cut, its end and "Starts a new page".
- Director, same day: no page turn. The page before just fades out, over `COMIC_FLIP` 0.5 s, before the new page's first panel comes; pages have no sheet of their own.

## D-230 — The running kick's flip lands with a sound
**Date:** 2026-12-16
- Director: the running flip kick had no landing sound.
- The actor view emits `landed` when the run_kick clip passes tick 69 of 88, where its hips come back down to standing height (read from the clip's Hips track). In play that is action tick 56 of the default timing; it follows the clip position, so tuned timings move it too.
- The room plays a running footstep 2 dB louder and pitched down, with the body-on-floor thud under it, 10 dB quieter and pitched up: her weight coming down, not a fall. No camera shake.

## D-231 — Things resting on furniture cast no shadow
**Date:** 2026-12-16
- Director: shadows of 3D models moved about the floor as you walked (the start room's handgun on the desk and glass phone on the table).
- An item or mesh without a footprint is lit like the characters, so it cast a shadow from the room lights, which are re-aimed at the player every frame (D-034). Resting on painted furniture with nothing to catch it, that shadow fell through to the floor and slid about.
- Now anything placed more than 5 cm above the floor casts no shadow from them, as fixed things already did (D-123). Things on the floor keep theirs.

## D-232 — Test runs skip the intro
**Date:** 2026-12-16
- Director: automated test runs must not wait behind the intro comic page.
- A test run (`--press` or `--screenshot`, without `--gr-title`, as D-209) ends the opening cinematic as soon as the game starts, through `RoomSim.end_cinematic()`, so its end events still run. `--gr-intro` keeps it for a test run that is about the intro. Normal starts, `--gr-play` and F5 at the start still play it.
- (D-229, armor page) Director: the first page faded before its last panel could be seen inked. A new page now waits `COMIC_INKED` 2.3 s (the 0.8 s ink and 1.5 s to look at the inked page) before the 0.5 s fade.

## D-233 — Perfect dodge and counter (2026-12-16)
**Context:** the assessment's combat responsiveness list; director chose slow motion plus a counter.
- A dodge begun within `PERFECT_WINDOW` 10 ticks before an enemy's swipe would land, with her within its reach (plus 0.2 m) and inside its cone, is perfect. Ordinary dodges keep D-217's rule: no invulnerability. A perfect one cannot be hit until it ends.
- The first strike begun within `COUNTER_WINDOW` 75 ticks after her feet settle is a counter: its wind-up runs two ticks per tick (never skipping its first contact tick), and its blows deal `COUNTER_DAMAGE` 2, stagger 1.5× and add 4 ticks of hit-stop. Counter hits are heavy for sound and shake. Only that strike: the rest of the string is ordinary.
- The view slows the engine clock to 0.35 for 0.3 real seconds and plays a low whoosh. Slowing `Engine.time_scale` slows the fixed ticks and every clip alike, so the sim stays deterministic; it is restored when the room leaves the tree.
- Training exposes both windows (`perfect`, `counter`); 0 switches the perfect dodge off.

## D-234 — The fight's last blow slows time (2026-12-16)
- Director chose a short slow-motion beat. A hit, shot or sweep that kills an enemy for good, with no other enemy that has seen her still alive, flags `last`; the view slows time to 0.3 for 0.5 real seconds.

## D-235 — Dodge buffering and a kick-to-hook branch (2026-12-16)
- Assessment: buffer defensive input and add combo branches between punches and kicks.
- A dodge (CANCEL with a direction) pressed when it cannot start (dodge cooldown, a dodge under way, a stagger) is kept for `BUFFER` 10 ticks and starts the first tick it can, with the direction held at the press. Dodges out of attacks keep D-217's evade buffer.
- New route: kick 2 + punch queues the hook (punch 3). Each string may change between the punch and kick chains once (`switched`); D-139's punch-to-kick links and D-217's opening-kick-to-hook count as that change. This keeps every route finite and replaces D-217's narrower "a kick reached through a punch chain cannot link back" with one general rule.
- Directional attacks (a different move for a held direction) need new clips: left for the director.

## D-236 — Switching opponents with the stick (2026-12-16)
- Assessment: deliberate target switching. Retention (D-217), aimed strikes (D-217) and facing a close enemy while walking (D-220) were already there; walking while she faces an opponent is the strafe.
- With modern controls, armoured and not running, the stick held within `SWITCH_COS` (about 20°) of another aggressive, standing, visible enemy within `GUARD_LEAVE` 3.3 m for `SWITCH_TICKS` 6 ticks makes it the faced opponent and the melee target. A brief push or sweeping past an enemy does not switch.
- No on-screen marker for the engaged enemy (director): her facing shows it.

## D-237 — Light and heavy impacts feel further apart (2026-12-16)
- Assessment: light hits near-imperceptible, heavy hits directional and layered. Hit-stop already scales by move (D-127, D-218) and the shake already moves the whole composited picture.
- Light shake 3 → 1.5, kick shake 5 → 3.5. A heavy blow (finisher, counter, knockdown, kill) also pushes the picture 14 px (at 1080 high) the way the blow went as seen from the camera in use (across, and half as much up the screen for away), springing back over about 0.2 s, and layers the recorded heavy hit pitched low at −5 dB under the impact.
- Enemy reactions by weight (a light recoil against a whole-body stagger) need new zombie clips: left for the director.

## D-238 — Movement has weight: getting up to pace, skids and pivots (2026-12-16)
- Assessment: acceleration and deceleration, running stops and sharp pivots, without foot sliding.
- Modern controls, any body: walking reaches pace over `ACCEL_WALK` 5 ticks and running over `ACCEL_RUN` 10, from the pace she already has. Letting go of the stick at a run (above 1.3× walking pace) skids her on along her last heading, losing run pace over `STOP_TICKS` 8 ticks; at a walk she stops at once. Turning back sharper than `PIVOT_COS` (about 107°) at a run cuts her pace to `PIVOT_KEEP` 35 % before it builds again. Strikes, dodges and aiming stop her dead, as before. Tank controls are unchanged.
- The walk and run clips play at her share of the pace she is heading for (never under 35 %), so the stride keeps up with the ground while she gets going or skids.
- Dedicated running-stop and pivot clips, and a combat-ready idle near enemies, would read better: left for the director.

## D-239 — Cameras with combat priority (2026-12-16)
- Assessment: combat priority and a combat camera override. Hold and transition margin are D-224; an encounter can already hold the picture on one camera with the `camera` event action (D-152), which is the override; enemies already wait to swing until the camera shows them (D-225), which covers the visibility requirement for attacks.
- A camera can be marked `combat` ("Combat priority" under Cuts while fighting in the room editor). While she fights (an aggressive enemy within 3.3 m, D-224), a combat camera whose zone holds her is chosen over any other zone that holds her, and the cut to it goes at once, past the hold. Out of a fight the normal rules apply again; while her zone still holds her it keeps the picture.
- To use it, overlap a combat camera's zone with the ordinary camera's where fights happen. No room uses it yet.

## D-240 — Enemies close in from different sides (2026-12-16)
- Assessment: enemies surround the player from different angles and reposition instead of queueing.
- An enemy waiting for its turn to swipe (D-225) no longer stands on the straight line from where it is. It heads for a spot `WAIT_GAP` 1.3 m from her, pushed round her away from any other aggressive standing enemy closer round her than `FLANK_APART` 80°, plus its own lean of up to `FLANK_SHIFT` ±15°, re-picked from its seeded rng every 120–260 ticks so a crowd keeps shifting. A wall or a prop in the way tries places up to 60° further round either side; failing that it waits as before.
- Measured with three enemies and her held in place: from one side, the closest two average 42–45° apart (28–30° before); from the training spawn, 73–81° (68° before).

## D-241 — Enemies wise up to a long beating (2026-12-16)
- Assessment: enemies react to repeated attacks. A block or a dodge would need new zombie clips, so this works through what it already has: the stagger and its counter (D-157).
- Blows less than `BEAT_GAP` 60 ticks apart are one beating. The first `BEAT_FREE` 6 stagger in full, so every route in the chain table is untouched; each later one staggers `BEAT_DROP` 15 % less, down to `BEAT_LEAST` 40 %. The shorter stagger runs out between blows and the enemy hits back at once. A second without a blow and it is fresh again.
- Telegraphs: the swipe already gives a 30-tick wind-up with its whoosh and grunt (D-109, D-133); a clearer visual cue (an eye glint, a held anticipation pose) is an art decision left for the director.

## D-242 — A beating's free blows match the longest route (2026-12-16)
- Supersedes D-241's `BEAT_FREE` 6: three punches and three kicks land seven blows (the second kick lands two), so the seventh would have staggered less. `BEAT_FREE` is 7, which keeps D-241's promise that every route in the chain table staggers in full.

## D-243 — Focus after a perfect dodge (2026-12-16)
- Director: the perfect dodge should last about three seconds longer, slow everything with the enemies slowed more than you, and leave trailing afterimages on your character.
- The sim owns it, so it stays deterministic: a perfect dodge sets `focus_t` to `FOCUS_TICKS` 120 of her ticks. While it lasts the enemies step `FOCUS_ENEMY` 0.5 of a tick for each of hers (owed ticks add up, so one step in two); it ends early when no aggressive enemy is left, and at her death. Another perfect dodge restarts it.
- The view runs time at `FOCUS_SCALE` 0.6 while `focus_t` lasts (D-233's brief 0.35 moment still opens it). She is at 60 % and the enemies at 30 % of real time, for about 3.3 real seconds. An enemy's clips play at its pace, and its place on screen eases after the sim's, so stepping one tick in two still glides.
- Afterimages: every 3 of her ticks, if she has moved 18 cm or is striking, her skinned meshes are baked in the pose of the moment and left behind as a see-through deep-blue silhouette with a neon-blue edge (her neon blood colour, D-110), fading over 0.45 s of game time. Depth-tested, cast no shadow.
- All three numbers are on the Combat panel. Dev flag `--gr-focus` holds focus on for checking the look.

## D-244 — Two blows from DANGER to death (2026-12-16)
- Director: from DANGER to death was usually one zombie hit; it should be at least two. With 100 life, 20-point swipes and DANGER at 25 or less, the fifth blow put her at 20 and the sixth killed her.
- A blow can only kill her if it is her second (or later) blow taken while already in DANGER (`danger_hits`). Any other blow leaves her at least 1 life point, so a blow from above DANGER, however big, at worst puts her in DANGER, and the first blow there does not kill either. Healing out of DANGER resets the count. God mode is unchanged.
- With the zombie's 20: DANGER after five blows, dead after seven.

## D-245 — Focus tints the picture and makes her untouchable (2026-12-16)
- Director: during a perfect dodge's focus, tint the whole screen slightly blue; while she leaves afterimages she cannot be hurt.
- While `focus_t` lasts no blow reaches her (`take_hit` returns at once). Afterimages are drawn only in focus, so the two match.
- The composited room picture is multiplied by `FOCUS_TINT` (0.84, 0.92, 1.0), easing in and out over 0.2 real seconds. The HUD is not tinted.

## D-246 — The drop kick after a perfect dodge (2026-12-16)
- Director: after a perfect dodge, a perfectly timed kick button gives a strong kick, from the supplied Mixamo `drop kick.fbx`.
- The clip (frames 7–88, 30 fps) is baked at 1.5× into `fighter.glb` as `drop_kick`, 108 ticks, with its forward travel as root motion: 0.92 m out to the kick, then back as she lands; its sideways drift stays out, like every root clip. Re-baking left every other clip's root motion identical.
- The timing: kick pressed in the last `EVADE_BUFFER` 7 ticks of a perfect dodge, or within `DROP_LATE` 6 ticks after her feet settle, is the drop kick. Later it is the ordinary counter kick (D-233).
- The move: startup 40, active 12 (both feet out, frames 37–46), recovery 56, a dodge out after 40 more; hit-stop 16. Reach 0.95 m from where the leap has carried her, width 0.6, push 1.6 m, stagger 80, heavy, 3 life (counter stagger ×1.5 applies; its wind-up runs at double pace as a counter). It aims like any strike and steps in up to 0.6 m beyond the leap. It starts no chain. Her landing plays the floor thud (D-230) at tick 56.
- Timings are on the Combat panel with the other moves.

## D-247 — Fighting stance, sidesteps and the run stop (2026-12-16)
- Director supplied four Mixamo clips: combat idle, left and right sidestep, run stop. Baked into `fighter.glb` (every other clip's root motion unchanged).
- **Combat idle** (90-frame loop, 2× to ticks): plays instead of `idle0` while she stands squared up to an opponent (`guard_index` set), armoured and not injured.
- **Sidesteps** (26 frames each; each ends in the stance it starts from, so it loops): all their sideways travel is root motion (0.36 m left, 0.44 m right per step). Facing an opponent (the guard, D-220), walking, not running or injured, with the stick within `STRAFE_COS` 0.6 of straight sideways, she sidesteps: the sim loops the clip at the rate that averages `STRAFE_SPEED` 0.75 m/s and moves her by the clip's own travel each tick, so her planted foot stays put; the view follows the sim's place in the clip. Left and right follow the dodge's convention.
- **Run stop** (28 frames, 1× to 54 ticks): its 0.76 m of forward travel is root motion. Letting go of the stick above 1.3× walking pace, armoured and not injured, plays it along her last heading; it supersedes D-238's skid there (the skid stays for the limp, which has no stop clip). The stick takes her out of it after `STOP_LOCK` 10 ticks; a strike, a dodge, the gun or a blow end it at once.

## D-248 — Enemies go flying from the drop kick and the running kick's flip (2026-12-16)
- Director supplied the cyber zombie's `kick fall.fbx`: the enemy hit by the drop kick falls with it and is sent some distance back; then the same for the second (flip) hit of the running kick.
- Baked into `cyberzombie.glb` as `kick_fall` (2.07 s; its own travel 0.63 m back, against the death clip's 1.04 m). The view plays it from frame 18, where the blow lands; the body is on the floor by frame 45 (`KICK_FALL_TICKS` 54).
- `Zombie.kick_down`: the blow takes its life as usual, but it is thrown off its feet whatever life it has left. With life left it gets up later keeping that life (rising now refills life only after its life ran out). With none left it uses a getup if it has one, otherwise it stays down for good. `fell` remembers which clip it fell with, and the lying body's place (`KICK_BODY_AT`), the shift onto the stand clip (`KICK_RISE_SHIFT`) and the floor window for sweeps follow it: the kick clip lies 0.41 m (scaled) less far back than the death clip.
- On top of the clip it flies `KICK_FLY` 1.2 m back, eased out over the first ticks (the fall's settle). Less if a wall or a prop is in the way: the flight is shortened in 0.1 m steps until the whole fall fits, before the usual room-making for the fall.
- Knockdowns hold for `HIT_STOP_KO` as before, so the flip's hit-stop is now 14 rather than 12. The floor thud comes 0.9 s after the hit-stop rather than 1.8 s.

## D-249 — Comic panels can stay inked before the next (2026-12-16)
- Director: on the armour comic, panels 4 and 8 should turn from picture to ink as soon as the three before them (0.9 s), keeping the pause after the ink as it is.
- A panel's `seconds` is when its ink starts. The new optional `after` (seconds, 0 to 30; "Seconds inked" in the Library's panel fields) keeps it on screen, inked, before the next panel comes or the page turns. The game and the editor preview both add it to the panel's time.
- Panel 4: 0.9 s plus 1.7 s after; panel 8: 0.9 s plus 1.9 s after. Every later moment of the comic stays where it was.

## D-250 — The kick fall reacts at once (2026-12-16)
- Director: the zombie reacted with a small delay to the drop kick and the flip.
- In focus an enemy stepped one tick in two, so its hit-stop (14 ticks) counted down at half speed and held it about twice as long as her. An enemy's freeze now counts down on her ticks in focus too.
- The kick fall clip starts at frame 20, where the fling is already under way, instead of 18, the end of its standing pose (`KICK_FALL_TICKS` 50, the floor thud 0.83 s after the hit-stop).

## D-251 — Longer sidesteps (2026-12-16)
- Director replaced the two combat sidestep clips with longer steps. Re-baked (left 25 frames, right 26): a step now covers 0.51 m left and 0.67 m right (0.36 and 0.44 before); still each ends in the stance it starts from. Every other clip's root motion unchanged.
- The strafe keeps `STRAFE_SPEED` 0.75 m/s, so the steps play near their own pace (left at 1.18×, right at 0.93×) with fewer, longer strides; the feet stay planted because the sim moves her by each step's own travel (D-247).

## D-252 — Narrower sidesteps and fighting stance (2026-12-16)
- Director: the feet are very far apart when sidestepping. The game reproduced the clips faithfully: the longer sidesteps (D-251) spread the feet up to 0.94 m (left) and 1.07 m (right), from a 0.6 m combat stance.
- Director chose to narrow them in the bake. `make_anims.py` gains `"narrow"`: the share of each foot's sideways distance from the hips that is kept. Each leg turns at the hip to bring the ankle in, the foot keeps its own turn on the floor, and a sideways root clip's travel shrinks by the same share, so the planted foot stays planted.
- 0.55 on both sidesteps and the combat idle (so stepping and standing match): sideways spread now 0.18 m standing, at most 0.47 m (left) and 0.58 m (right) mid-step; a step travels 0.28 and 0.37 m. The stance's front-back stagger (0.5 m) is unchanged. Every other clip is untouched.
- With the shorter strides the strafe would have stepped at about twice the clips' pace, so `STRAFE_SPEED` goes from 0.75 to 0.55 m/s (steps at about 1.6× left and 1.25× right).

## D-253 — The sidestep narrowing reverted (2026-12-16)
- Director: revert the sidestep change. D-252 is undone: the sidesteps and combat idle are baked as the clips are again (D-251), the bake loses `"narrow"`, and `STRAFE_SPEED` is back to 0.75 m/s.

## D-254 — A longer run-up for the running kick (2026-12-16)
- Director: double the running needed for the running backflip kick. `RUN_KICK_AFTER` goes from 12 to 24 ticks (0.4 s of running before kick is the running kick); the Combat panel's run-up default and the GDD follow. Supersedes the 12-tick run-up.

## D-255 — Stepping back in the stance (2026-12-16)
- Director added a combat step back clip. Baked as `step_back` (25 frames, a 0.58 m step back, from and to the fighting stance).
- Facing an opponent, walking away from it without running, armoured and not injured, she steps back instead of the backward walk: the clip loops and its own travel moves her, like the sidesteps (D-247), at `BACKSTEP_SPEED` 0.6 m/s (the clip at about 0.8× its pace), still facing it. `strafe` 2 marks it. Running, injured, or with no opponent she keeps the backward walk (D-159).

## D-256 — A better texture for the unarmored body (2026-12-16)
- Director supplied `no armor 2.glb`: the same mesh as `no armor.glb` (vertices and UVs identical, checked) with a new 4096 px colour and normal texture (the metal-roughness map stays 2048).
- So the rig is not redone: the new textures are swapped into `kuno_bare_rigged.glb`, keeping its weights and the chest fix (D-122), and the body rebuilt with `build_enemy.py`. `tex_max` for this body goes from 2048 to 4096 so the new detail is kept: she is the one character the camera is always on (the game file goes from 7.6 to 19.9 MB). The old colour texture (`kuno_bare_Image_0.jpg`) is gone; it is now a png.

## D-257 — The neural training terminal and its combat programs (director, 2026-12-16)
- Director: a VR chair in the starting room near the desk; with the armor on, using it asks "This is a neural training terminal. I can use it to refine my combat skills." YES / NO, then shows three combat programs and Quit simulation; dying in training shows them again. The training room 20% bigger with a blue simulation look, the items in its corners, the zombies blue holograms of a new enemy type.
- **The chair:** the director's `vr chair.glb`, fitted by the new `scripts/tools/fit_prop.py` (scaled evenly to 1.37 m high, footprint centred, base on the floor: 0.78 × 1.6 m). Library mesh `vr_chair`, block 0.7 × 1.5 m. Placed behind the desk at (-0.3, -3.05), footrest toward camera a: first tried left of the desk, where it crowded camera a's foreground.
- **Events, as data:** two start-room events on the chair: with armor, `ask` TRAINING_ASK then the new action `programs`; without, a message that the armor comes first. The new action is in `room_sim.gd` and `editor/shared/events.ts`.
- **Programs are Library data:** a new section `programs`, in menu order, each `{name, room, spawn, enemies, items}` (room entries). Warm up: one hologram, no items. Combat: three, a handgun, a healing injector. The One: four, a handgun, two magazines, two injectors. Items in the corners, 0.7 m in from each wall. The editor gets a Training tab to edit them, and an enemy type's Look.
- **How a program runs:** choosing one sets her real self aside (`PROG_KEPT`: belt, gear, weapon in hand, rounds, magazines, life, DANGER blows; and where she stood) the first time, then gives her full life and nothing, and moves her to its room. Entering that room in a program wipes its state and fills it with the program's enemies and items instead of its own. Dying there: after `PROG_DEAD_TICKS` (120, before the SIGNAL LOST fade) the menu shows again, titled "Simulation failed"; a program starts afresh. Quit puts her back where she sat down with her real self, and the simulation room is wiped as she leaves. Quit at the terminal itself only closes the menu. Without a program the room is still the debug training room with its own enemies (D-215).
- **The menu:** `program_window.gd`, the game's neon panel, UP / DOWN and INTERACT, lines shown once the sim takes an answer (D-173).
- **Hologram enemies:** enemy type `vr_zombie` (the zombie's numbers) with the new `look: "hologram"`: `hologram.gdshader` (its texture as blue light, edge glow, scan lines, a rising band, flicker; see-through, no shadow, no contact shadow), sparks in blue instead of blood, no grunts at blows, and it fades out 1.6 s after it is beaten. `Zombie.organic` replaces the constant for that.
- **The room:** `training` floor, cameras, zones and lights scaled by 1.2 (9.6 × 7.2 m; the cut at x = 1.2), the `practice` spawn kept. `training_grid.mjs` paints deep blue panels with glowing cyan joints and ticks, cyan axes and centre ring; the rim light is blue. Supersedes D-216's colours and size.

## D-258 — Near-white simulation tiles (director, 2026-12-16)
- Director: the training room's tiles almost white, the lines' colour kept. `training_grid.mjs` paints the panels near white (no pixel clips to pure white) with the same glowing cyan joints, ticks, axes and ring; the room's base colours follow. Supersedes D-257's deep blue panels. The hologram zombies stay readable on it (checked in a program).
- The VR chair is a Meshy model, under the director's Meshy plan (CREDITS).
- Director placed the chair (marked on camera a's picture): against the wall at z = 2, a little left of the room's middle, at (-0.1, 1.15), back to the wall and footrest toward the desk (yaw 180). Supersedes D-257's place behind the desk.

## D-259 — The armored kunoichi's HD texture (director, 2026-12-16)
- Director supplied `kunoichi_textured_HD.glb`: a slightly different mesh (22,027 vertices against 21,670, new UVs) with an 8192 px colour map and 4096 px metal-roughness and normal maps. It replaces `source/characters/kunoichi_textured.glb`.
- A new mesh, so D-013's pipeline runs again: `transfer_rig.py` from `kunoichi_grey_rigged.fbx` (fitted with no gap), then `split_parts.py ... --cloth kunoichi_cloth.json --tex-max 4096` (the cloth chains found their pieces as before: Band0 100, Band1 57, Sash 404 vertices), then `make_anims.py` (root motion unchanged).
- `split_parts.py` gains `--tex-max`: the main character keeps her textures at 4096 px (director), so the 8192 colour map is halved. The old 2048 textures are gone; the parts now use `texture.png`, `Image_1.jpg` and `Image_2.jpg`.

## D-260 — Training programs come in waves (director, 2026-12-16)
- Director: after all the enemies in the room are killed, a 10 second countdown, then another wave; the clips and healing items picked up from the floor come back.
- In a program's room, once every enemy is dead `wave_t` counts `WAVE_TICKS` (600) down, shown at the top of the screen as "NEXT WAVE IN n" in the game's cyan. At 0 the program's enemies come back in full (`wave_n` + 1; their patrols seeded by the wave), and the items she took whose type is ammo or that heal lie where they were again. The gun, and anything else, stays taken. A beep marks the new wave.
- The countdown runs on while she fights or is hit; dying opens the menu (D-257), which stops it, and any program chosen starts again at wave 1.

## D-261 — Between waves: Reload or Exit simulation; no hit squares on holograms (director, 2026-12-16; amends D-260 and D-257)
- A wave beaten: after a one-second beat (`WAVE_ASK_TICKS`) the programs window asks "Wave cleared" with Reload simulation and Exit simulation. Reload starts D-260's ten-second countdown to the next wave; Exit brings her back as Quit simulation does. The sim's `wave_menu` picks the window's lines (`prog_options()`).
- Hitting a hologram no longer draws the street slice's hit sparks (white squares on screen); the hit sound and the hologram's own flicker are left. Machines still spark.

## D-262 — A blow strikes every enemy in its reach (director: "attacks seem to hit only one enemy when their range and hitbox should clearly be hitting several")
- `_strike_enemies` used to pick one victim (the aimed enemy, else the nearest) from those inside the blow's box (`STRIKE` reach and width). Now every enemy inside it takes the blow: damage, stun, knockdown and its own hit event each.
- The aimed or nearest one still leads: it stays `melee_target` and `guard_index`, so the string, the lock-on and the running kick's travel follow it as before.
- Her hit-stop is the longest any struck enemy calls for, and every struck enemy holds for it.
- The leg sweep likewise strikes every body on the floor within its reach, not the first found.

## D-263 — A room's shadow strength; the training room's at 0.45 (director: "the training room shadows are very harsh")
- On the near-white training floor (D-258) the character shadows of its two lights added up to near black, as did the contact shadows under the feet.
- A room can now set `shadow` (0 to 1, absent = 1) in its spec: the editor's room Inspector has a "Shadow strength" slider, `build_room.py` and the editor's room.json carry it only when it is not 1, so other rooms are unchanged. The game scales the shadow catcher's darkening (`strength` in `shadow_catcher.gdshader`) and the contact shadows (`ContactShadow.strength`) by it.
- The training room is set to 0.45: soft grey shadows that still ground the characters.

## D-264 — A zombie that starts lying down is placed with its whole body inside the room (director)
- A "Starts lying down" spawn (D-197) lies as its fall ends: its feet at the marker, its body up to `FALL_LEN` behind it. A marker near a wall left the body through the wall (the office's `zombie_laying`, 1.15 m from the wall facing away from it, lay about three quarters behind it).
- When such a zombie is made, the sim pushes its lying body (the same pill a fall uses, `Geom.push_pill`, D-050) inside the floor and out of the props, moving the marker as little as needed. The office's moves 1.15 m into the room. Standing spawns are untouched.

- Correction: the office marker was 0.45 m from the wall (z -2.55, wall at -3), not 1.15 m; 1.15 m is how far it was moved in.

## D-265 — Shots go along the gun; auto-aim takes bodies on the floor, her aim bends down to them (director)
**The miss (bug: "pointing my gun in the right direction, not tracking, and the bullets miss").** A shot with no lock was a line from her middle, as wide as a zombie's footprint (0.3 m each side). But the gun is 0.16 m to her side (`GUN_SIDE`, measured from the aiming pose), so a zombie that looked to be on the barrel's line could be missed. The line now runs from the gun, and takes a body up to `SHOT_SLACK` (0.12 m) wider than its footprint.

**Floor targets (director: auto-aim at enemies on the floor, no new animations, rotate the shoulders).**
- The lock can go on a body on the floor (`grounded()`: landed and not getting up, sleepers too). The gun still comes up on the nearest one on its feet; with none, on the nearest on the floor. The right stick moves the lock to bodies on the floor as well.
- Locked on one, she turns to the middle of its body (`aim_spot`), and a shot goes down into it unless one standing is on the line first. It counts as a blow on the floor, as the leg sweep's does (`take_ground_hit`: one off its ground life, and a sleeper wakes).
- Her pose (`game/view/aim_pitch.gd`, a SkeletonModifier3D over the gun clips): the arms swing down from the shoulders, the spine leans a little and the head looks down, to the angle from the gun (1.28 m) to the body (0.25 m), at most 65°, eased in. The gun pitches with it. The sim tells the view where with `aim_low()`.

## D-266 — Editor: drop a mesh onto the surface below (director)
- A 3D mesh's properties have "Drop onto the surface below". The 3D view measures the mesh's model as loaded (its size and turn included), casts a 5 × 5 grid of rays straight down over its footprint from its top, and sets its height so the model's lowest point rests on the highest surface found: the floor, a prop, or another mesh's model. With nothing under it, the floor.
- The view answers through `dropRef` (as `focusRef` does); before the model has loaded, the status bar says to try again.
- The editor's browser check floats the start room's armor case 0.9 m up and drops it back to the floor.

## D-267 — Editor: the turning gizmo keeps the angle it was let go at (bug)
- The gizmo's turn was read back as three.js's `rotation.y`. Past ±90° three.js writes the same turn as x and z at 180° and y at 180° minus the turn, so a release saved another angle (120° became 60°, 150° became 30°, -135° became -45°).
- The turn is now read from the way the object faces (its quaternion applied to +z), which is right all the way round.

## D-268 — Dynamic meshes: pushed by walking into them, sent sliding by blows (director)
- A placed 3D mesh can be flagged **Dynamic** in the editor, with a **Weight** slider (1 to 300 kg; absent = 20). The spec keeps `dynamic: true` and `weight`.
- **Its body:** its type's block (sized and quarter-turned as D-195), or a 0.4 m square when the type blocks none. It is in `room.obstacles` as any block, so enemies go round it.
- **Pushing:** each tick she moves into one, it goes ahead of her by as much as her body (her pill, D-050) would overlap it, and she slows to 1 / (1 + weight / 40 kg) of her pace: about 89 % for 5 kg, half for 40 kg, 12 % for 300 kg. Where it can't go (the floor's edge, a prop, another mesh, a standing enemy) it slides along what stops it, or stays and stops her.
- **Blows:** every blow in the same reach as D-262 sends each dynamic mesh in it off the way she faces, at 1.6 m/s for punches, 3.2 for kicks, 4.5 for heavy blows and counters, divided by 1 + weight / 20 kg. It slides, loses 5 m/s² to friction, and bounces back off whatever stops it with 35 % of its speed. A blow on a mesh alone holds 3 ticks of hit-stop and makes a hit sound.
- **Simple, deterministic physics** in the sim (D-005): it slides without turning. Where it was left is kept per room (`mesh_at`) and is in the state hash, with the speed.

## D-269 — She stops to think: X three times with nothing to use (director)
- The director's Mixamo clip `Thinking.fbx` (`source/anims/mixamo/kuno_thinking.fbx`, 4.2 s) is baked as `think` into both bodies: `make_anims.py` for the armored one, `build_enemy.py` (`kuno_bare/build.json`) for the one without armor. It plays once, not looped.
- In the sim, an X press with nothing in reach to use and no door under her counts (`think_n`); the next must come within `THINK_GAP` (40 ticks). On the third, `think_t` runs for the clip's length (`THINK_TICKS` 254) while she stands; any step, action, aim or blow ends it at once. Not while aiming, dodging or hurt.

## D-270 — Dynamic meshes collide as pills fitted to their models (director: "they should not clip with the walls; I suggest pill collisions"; amends D-268)
- **Why they clipped:** D-268 gave a dynamic mesh its type's block as its body, as a box turned by quarter turns only. The start room's bloody desk chair has a 0.5 m block (0.35 m at its size) but its model is 1.16 × 1.12 m (0.82 × 0.79 m), and it stands at 150°: most of it went into the walls before its body touched them.
- **Its body is the model's own footprint:** turning Dynamic on in the editor measures the model, unturned and at its own size, and keeps it on the mesh as `foot` [across, along]; "Fit its body to the model" measures again. Changing its type drops it. Without one: the type's block, else a 0.4 m square.
- **Against walls, props and other meshes it is a pill**, as bodies are (D-050, `Geom.push_pill`): along the longer side of the footprint, turned as the mesh really is, as round as the shorter side. A slide that would take it into a wall is pushed clear, or slides along one axis, or stops (and bounces, D-268). Against the player and enemies its body stays the box that holds the turned footprint.

## D-271 — Dynamic meshes turn, topple and roll (director: "can we make dynamic items topple and roll?"; chose game physics in the sim over Godot rigid bodies, to keep the sim deterministic)
- **They turn.** A blow off a mesh's middle sets it turning (`SPIN_K`, at most `SPIN_MAX`, slowing by `SPIN_FRICTION`), the more the further off and the smaller the mesh (its turn's resistance is a box's, (length² + width²) / 12). Pushing it off its middle turns it a little (`PUSH_TWIST`). A turn that would put its pill into a wall doesn't happen, and the turn bounces back.
- **They topple.** The editor now measures the model's height too (`rise`: its bottom and top over its origin) when Dynamic is turned on or "Fit its body to the model" is pressed. A blow fast enough to lift its middle over the edge of its base the way it is hit tips it over: speed ≥ `TIP_K` · √(g · (√(h² + b²) − h)), h its height and b its base that way. So the taller and lighter, the more easily; a heavy one stays standing. It falls over in `TIP_TICKS` (24) and then lies that way, its middle out where it fell, covering its height by its width; it keeps sliding a little (40 % of the blow). A mesh without `rise` doesn't topple.
- **The view rests it on its own shape:** it turns about the edge of its base until the next point of the model meets the floor, so a chair lies on its back and wheels rather than hovering at 90°. A fallen mesh drops its soft floor patch (D-123) and casts its own shadow; fixed things still cast none.
- **They roll.** A mesh marked Round (`round`) rolls across its length once it is on its side: it slows by `ROLL_FRICTION` (0.8 m/s²) that way and by the sliding friction along its length, and the model turns about its length as it goes.
- How each lies, its turn and its roll are kept for the room with its place (`mesh_at`), and they are in the state hash.

## D-272 — The termininja: a second enemy's model, with a sword on each forearm (director: "new enemy")
- **Sources** (`temp/termininja/`, copied in): the textured model (7,826 faces, re-exported by the director), its Mixamo-rigged copy (`termininja_1.fbx`, 41 bones), `sword.glb` and 18 clips, to `source/characters/termininja/` and `source/anims/mixamo/termininja/`. `transfer_rig.py` joins the rig onto the textured model with no gap (`termininja_rigged.glb`).
- **The swords** (new `scripts/tools/mount_weapon.py`): a copy of a weapon bound wholly to a bone, so it follows it in every clip. `swords.json` puts one on each forearm as in the director's front drawing: 0.43 of the sword model's size (0.81 m long), the mount over the forearm from the elbow, the blade past the hand, its edge down, 7 cm off the arm. Its output (`termininja_armed.glb`) is the body `build_enemy.py` takes.
- **Clips** (`build.json`, 20): idle (breathing idle), idle_alert, idle_2, walk (1.29 m/s in place), run (2.34 m/s in place), attack (the sword attack: a lunge of 2.86 m), swipe, punch, jump_attack (1.72 m), jump, jump_2, scream (roar), flex, turn_l45, turn_r45, turn_r90, dying.
- **Missing against the cyber zombie, borrowed for now:** a hit reaction (`hit`, the HeroAR zombie's), getting up off the floor (`stand`) and the fall from a kick (`kick_fall`), both the cyber zombie's. They play, but in the zombie's style; the director can replace them with Mixamo downloads on this rig. The zombie's crawls and bites belong to it and have no use here.
- The model is in the game's files but no room places it yet: how it fights (which clips, reach, timings, life) is the director's to decide.

## D-273 — The termininja fights: the zombie's rules, its own body and three moves (director: "go for it")
- **One enemy brain, two bodies.** `zombie.gd` keeps every rule (sight, roar, chase, flanking and turns to attack, stagger, beatings, kick falls, getting up, sweeps). A type's base now picks the body: `zombie` or `ninja` (new). The body gives its size, walk, roar, fall and moves.
- **Moves are data.** A move is a clip played at its own pace (`keys`: tick → s into the clip), blows on given ticks (`hits`: tick, reach, cone, share of the type's damage), a range to start from (`near`..`far`, facing her by `face`), its rest after (`cool`), how long it tracks her (`track`) and, for a charge, the clip's travel on the floor (`travel`), which the sim carries it along, no closer to her than `CHARGE_STOP` (0.7 m). The cyber zombie's swipe is now one such move, with its numbers unchanged (D-109, D-127, D-210). The perfect dodge (D-233) reads the next blow of whatever move is under way.
- **The termininja** (`termininja` in the Library: 14 life, 20 damage, never gets up, a 0.8 s hesitation at most): 0.93 of its model, a head taller than her. It stalks at 0.96 m/s (its walk at 0.8 pace) and roars once on seeing her. Its moves, measured from its clips:
  - **slash** (0–1.4 m): both blades up, the left one down 48 ticks in, 1.55 m reach, 25 life points; 110 ticks.
  - **charge** (1.8–2.9 m): a crouch for 14 ticks (the tell), then a 2.7 m dash with slashes on ticks 46 and 71, 1.3 m reach, 15 each; 90 ticks.
  - **leap** (2.2–2.95 m, one time in three in that range, otherwise the charge): a leap of 1.6 m that lands both blades on tick 94, 1.45 m reach, 30 life points; nothing reaches it in the air (0.55–1.6 s into the clip). The view keeps 45 % of the clip's rise, which would take it through most ceilings.
- **Clips.** `build_enemy.py` gained `"root"`: a clip's travel on the floor taken out frame by frame (not evenly, as `inplace` does), printed as the curve the sim follows; the charge and the leap use it. The ninja's own `dying` is its `death`: it lands 2.1 s in, its body 0.84 m back. It bleeds like the zombie (a cyborg with a body under the robes) and uses the zombie's roar and swing sounds until it has its own.
- **Borrowed clips** (hit, stand, kick_fall) are the zombie's: their numbers are the zombie's times its size and leg length (`NINJA_GEO`). A ninja set to start lying down lies as a kick leaves it, where the borrowed stand clip starts.

## D-274 — The termininja's sounds and black oil; three of them in training (director)
- **Sounds** (the director's, in `sfx/ninja/`): a laugh (one of two) when it first sees her, in place of the zombie's scream, and again 0.9 s after she falls to it; its blade's whoosh `WHOOSH_AHEAD` (8) ticks before each blow and the sword hit when one lands (sim events `enemy_whoosh` and `enemy_blow`; the zombie's wind-up swing and grunt are not played for it); its metal step at each foot plant of its walk; its malfunction when it is knocked down or killed, in place of the zombie's grunt (it doesn't grunt at blows). Her `hurt` event now says which body hit her (`by`).
- **Blood:** the termininja bleeds black oil (director): a third tint (`Blood.OIL`): near black, a faint blue-grey where it is thin, lit and wet like blood, no glow. Its splatters and its pool are oil.
- **Training:** the Combat panel gains **Termininjas** (`ninjas` in `temp/combat.json`, 0 or 1): the training room's enemies come as termininjas instead of their own type. The room keeps its zombies, so the combat tests keep their baseline. The director's settings were set to 3 enemies with it on.

## D-275 — A defeated termininja zaps and smoulders (director)
- **Zap:** the director's `zap.mp3` (cut to its 0.9 s) replaces the malfunction sound (D-274) when it is knocked down or killed.
- **Sparks and smoke:** once a termininja's body is down for good (its fall's ticks after the blow), the view puts two of the Library's particle presets on it: **sparks** at its chest (0.35 m along its body from the middle, 0.3 m up), at twice the preset's rate, a burst every 0.1–1.1 s with its light's flash; and **fire smoke** (the dark one) from its middle, at 0.35 of the rate and 0.55 of the size: a thin dark trail, not a fire. They build up when it has just fallen; when she comes into a room where one already lies, they are already going. View only: the sim is unchanged.
- The sparks are small and white-hot, added onto the picture: they barely show on the training room's near-white floor, and read on the rooms' dark floors.

## D-276 — The training room has four close cameras (director)
- **Why:** the director wanted the training cameras closer to the fighters. The two cameras (D-216, D-224) stood 11–12 m from their halves of the floor.
- **The layout:** the floor is split into quarters at x = 1.2 (the old cut) and z = 0. Cameras a and c look over the left half from the near side, the way a did; b and d look over the right half from the right side, the way b did. Each is fitted as close as it can be while its whole quarter, with a standing fighter at any corner, stays inside 92% of the frame: 6.1–7.6 m from its quarter's middle, about 40% closer than before. Field of view stays 45°.
- **Rejected:** a camera from each of the four sides. Neighbouring zones would face up to 150° apart (a harsh cut, the editor's warning in D-099), and the stick's directions would flip at the middle. Here every cut turns 0° or about 80°.
- **c stands over the floor:** to see the far-left quarter from the near side it hangs 6.2 m up above the near half. Only c's own quarter is ever shown through it, so nothing passes beneath it.
- **Painting:** `training_grid.mjs` now draws a dashed amber line on every zone edge that crosses the floor, not only the first camera's. The four paintings, depths and `env.png` are regenerated from the cameras, so the grid stays aligned (D-223).
- The cut hold and margin (D-224) are unchanged and apply to each cut. The `practice` spawn stays where it was, in a's quarter.

## D-277 — Second exploration and combat themes, and the title's theme (director)
- **Tracks:** the director's `exploration music 2.m4a`, `cmbat music 2.m4a` and `Intro.m4a`, converted like D-107 to `assets/music/exploration_2.ogg` (4:15), `combat_2.ogg` (2:52) and `intro.ogg` (4:14).
- **Exploration:** the two themes play one after the other. Each plays once (no loop) and, when it ends at full level, the other starts from its beginning. A fight still pauses the one playing, and it fades back in from where it stopped (D-107).
- **Combat:** each new fight takes the next combat theme, from its beginning at once (D-108), looping while the fight lasts.
- **Which one:** `RoomMain` keeps the turn in static variables, so it carries on through room changes. It is the view's choice: the sim is untouched.
- **Title:** `intro.ogg` loops on the title screen (D-209), fading in; when the rooms start, their theme fades it out.
- **Levels:** set from each file's average loudness, so the five play about equally loud: exploration -11.9 dB (D-107's level), exploration 2 -10, combat -8.9 (D-108), combat 2 -9.8, intro -10.
- **Audio:** `Audio.music()` takes a `loop` flag, and `Audio.music_ended(path)` tells when a track that doesn't loop has played through.

## D-278 — The pickup wait can be switched off (director)
- **Setting:** the settings menu has a PICKUP WAIT row, ON or OFF (left / right or X), under CONTROLS. ON (the default) keeps D-173's second before the pickup window, an offered item's window and the program window take an answer; OFF answers them on the first press.
- **How:** `Settings.pick_wait` (saved as `pick_wait` in `user://settings.cfg`) sets `RoomSim.pick_wait` to `PICK_WAIT` or 0 in `Settings.apply()`. The sim's rule and `pick_t` are unchanged. With the wait off the view shows YES / NO at once instead of a bar that never fills (`RoomMain._waited`).
- **Menu:** seven rows now; they sit 0.08 of the panel apart (was 0.094) to stay clear of the hints.

## D-279 — Tank controls are not offered for now (director)
- **Why:** fighting with tank controls (D-154) is not possible yet; the director will decide how to solve it.
- **Switch:** `Settings.TANK_OFFERED` (false). While it is off: the title goes from the logo straight to loading, without the modern / tank question (D-209); the settings menu's CONTROLS row is dimmed, shows MODERN without arrows, and the cursor skips it; a saved choice of tank in `user://settings.cfg` is ignored.
- `--gr-tank` still picks tank controls for a test run. The tank code is unchanged; setting the switch back to true brings both choices back.

## D-280 — The training programs' new rosters; Change difficulty between waves (director)
- **Rosters (Library `programs`):** Warm up: one hologram zombie, and a handgun (where Combat's lies). Combat: two hologram zombies and a hologram termininja, with its handgun and injector as before. The One: three hologram zombies and two hologram termininjas, with its five items as before.
- **`vr_ninja`:** a new enemy type, the termininja's numbers with the hologram look (D-257): blue light, no shadow, no oil (not organic), fading out once beaten. It keeps the termininja's laugh, blades and zap, as the hologram zombie keeps the zombie's sounds. A beaten hologram doesn't smoulder (D-275).
- **Between waves:** the Wave cleared window (D-261) is Reload simulation, **Change difficulty**, Exit simulation. Change difficulty opens the programs list on the program under way; another one starts at its first wave in the same training body (her real self still waits outside), and Quit simulation leaves as before.

## D-281 — A program can have its own fight music; The One fights to Boss 1 (director)
- A Library program may name `music`, a file in `assets/music`: while that program's enemies hunt her, it plays instead of the combat themes (D-277), from its beginning, looping. Between waves the exploration themes come back as before.
- The editor's Training tab has a **Fight music** choice (the combat themes, or a file in the music folder).
- The One plays `boss_1.ogg`, from the director's `Boss 1.m4a`, at -11.7 dB (the file averages -14.3 dB, about as loud as the other themes).

## D-282 — A zombie's blow lands as a punch, not a blade (director; corrects D-274)
- D-274's blade sounds (`ninja_sword_miss` as a blow comes, `ninja_sword_hit` as it lands) played for every enemy's blow, zombies' too. They now play for the termininja only. A zombie's blow that lands on her plays the heavy punch impact (`hit_heavy`, D-128) alone, as before D-274.


## D-283 — F7 reports an issue from inside the game (director)
- **What:** F7 takes a screenshot of that frame at once, pauses the game (the tree, and the sound: the Audio autoload is made pausable while the window is open) and opens the **Report an issue** window over it: the screenshot to mark with rectangles and arrows (three colours, Undo, Clear, right-click undoes), a box for what is wrong, Cancel and Send (Ctrl+Enter sends). Closing gives back the pause, the sound and the mouse as they were.
- **Where reports go:** a folder per report, `reports/<date>_<time>/`, next to the game: the project folder when it runs from source, the exe's folder in a build (`user://reports` if that can't be written). In it: `screenshot.png` as caught, `annotated.png` with the marks (when there are any), and `report.json`: the text, the marks in screenshot pixels, and where the game was (room, camera, position, life, tick, flags, window, fps, the commit when run from source). `reports/` is git-ignored.
- **How:** the `BugReport` autoload (`core/bug_report.gd`), on layer 120 over everything. It only reads the sims (D-005). Desktop builds only, debug and release, so testers' builds can report too; the browser build has nowhere to write next to the game.

## D-284 — An issue report takes the game's state with it (director; adds to D-283)
- **What:** the moment F7 is pressed, before the window opens, `BugReport` reads what the game is doing into `report.json` under `game`:
  - `build`: engine, debug or release, OS, CPU, GPU, renderer, launch flags, the commit (when run from source).
  - `settings`: the settings menu's values. `render`: window and screen size, fullscreen, fps, frame time, draw calls, objects, primitives, video and static memory, node count.
  - In the rooms: `room` (id, camera on screen with its spec, forced camera, tick, visits, music), `player` (position, facing, life, armour, the move, dodge, focus, hurt, aim, gear, belt, ammo, areas), `screen` (menus, panels, pickup, cinematic, program and wave, doors, warps), `enemies` (each one's type, look, position, life, intent, aggro, stun, swipe, floor, distance from her), `items` lying about, `meshes` (with their state and where they were pushed to), `events` (variables, fired events, timers, locks, mesh states, queued actions).
  - In the street slice: its stage, players and enemies. On the title: the mode only.
- **Files beside it:** `world.png`, the room's picture without the HUD, and `log.txt`, this session's Godot log, with its errors and warnings.
- Fields are read by name and the ones a sim lacks are left out, so the report keeps working as the sims change; it never writes to them (D-005).
- `reports/` gets a `.gdignore`, so Godot neither imports the pictures in a run from source nor packs them into a build.

## D-285 — An issue report is one zip (director; changes D-283, D-284)
- Send writes `reports/<date>_<time>.zip` instead of a folder: `report.json`, `screenshot.png`, `annotated.png` (when marked), `world.png` (in the rooms and the street) and `log.txt`. One file per report, easy to send on. `report.json`'s `files` lists what is in the zip.
- If the zip can't be written, the corner line says so (`BUG_FAILED`) and the error goes to the log.
- The window lets go of the screenshots and the state it took when it closes.

## D-286 — Unused pictures and textures removed (director: "clean up unused resources"; nothing that is shown changes)
- **How they were found:** Godot's own dependency list for every model (`ResourceLoader.get_dependencies`), the paths the code builds (room pictures, doors, sounds, music, cinematics, effects) and the Library and rooms' data. Every picture a model uses stays, the termininja's six included.
- **Removed (13 files, about 30 MB), each an earlier version of a picture still in use, under an old name:**
  - `kuno_bare_texture.png`, `_texture_normal.png`, `_texture_metallic-texture_roughness.png`: the unarmored body's 2048 px textures from before D-256's 4096 px ones.
  - `kunoichi/preview.png`: `split_parts.py`'s preview, which it writes again.
  - Door paintings from before doors were named by id (D-075): start's `door_to_hall.png` and `frame_to_hall.png` (now `door_door1`), hall's `door_to_lab.png` and `_frame` (now `door_to_start`), office's `hall_door_1.png`, `hall_door_1_frame.png`, `back_office_door_1.png`, `backu_office_door_1_frame.png` (now `door_to_hall`) and `office_door_1.json`, the fit of a door that now has its own look.
- **Why it matters beyond size:** `room_images()` loads every picture in a room's folder as you come in (D-148), so the old door paintings took memory and load time in the start room, the hall and the office.
- They are in the git history if wanted again.

## D-287 — The story spine and its names (director; refines D-003)
- **The director's plot** (a world ruined by a nanite plague, a lab under it, three acts and two endings) was refined with Claude's suggestions, all accepted: who you are, relay nodes as save rooms, old bodies left where they died, corruption that builds with deaths, the ninjas as the Patron's failed vessels, the strike team and the soldiers as one corporation, the beacon as the Patron's lure, a data core found in Act I for the true ending, the training terminal as the first clue, and a third ending. The GDD's Story section holds the result.
- **You:** Noor, a human whose mind was erased and put in a Tenant body. Relaying stays story and lives in an authored map, as D-021 kept it, not a roguelite.
- **Names** (Claude's picks, chosen by the director; Noor is the director's pick from the alternatives): Greywire (the plague), Greys (the infected), the Lazaret (the lab), Project Tenant (the body), Halden Vey, the Patron (the architect), Hollows (the ninjas), the First Hollow (the boss), Orison and its sweepers (the corporation and its soldiers), Pickers (the scavengers), Lowtide (the city), the Mast with the Choir at its top (the tower). SIGNAL LOST and relay nodes keep their names. All need a name check before release, as the title does.
- **Scope (director):** more enemy models and more acts than the three are welcome later; drones and lab robots are left for then.
- **Code keeps its ids:** `zombie`, `termininja`, `kunoichi` and the rest stay as they are. Text the player sees uses the story's names: the hologram ninja is now "Training hologram (Hollow)". The editor's Combat panel, a dev tool, still says Termininjas.
- Story work is still meant to follow the engine, editor and mechanics; nothing of the relay, corruption or the acts is built yet.

## D-288 — The relay: relay nodes save, old bodies stay, deaths count (story D-287; built for the levels pass)
- **Death no longer restarts the game.** `DEAD_TICKS` after her fall the sim relays her (`_relay`): her body stays where it fell (`corpses`, per room, drawn by `corpse_view.gd` as her fall left it); the healing items (type `single_use`) and spare magazines she carried lie beside it as dropped items (a stack keeps its count; a magazine its rounds); keys, weapons, armor and the rounds in the gun come with her. She wakes at full life at the last relay node, the events "Player wakes in a new body" (`relay`) go off, and `relays` goes up.
- **Relay nodes are events:** the action **Sync with a relay node (save)** (`sync {spawn}`) makes that spawn of the room where a new body wakes, and saves the game. It does nothing in a training program. Until the first sync she wakes where the game began.
- **Corruption is a count:** the condition **Bodies the player has lost** (`relays`) lets rooms and the Library show what corruption does (notes, voices, messages) as events. A screen effect for it is left for the director (no placeholder effects in the rooms).
- **Saving:** `RoomSim.save_state()` / `load_state()` keep `KEPT` (as the dev reload does) plus the relay point, the count, the old bodies, the dead and the visits. `core/save_game.gd` writes `user://save.json` on a sync; dev, screenshot, test and headless runs never read or write it (D-009). The title shows **Continue / New game** when there is a save.
- A dropped item may now carry a `count`, given back whole when it is picked up.

## D-289 — The Tenant body and the Greywire look; the enemy roster for the levels
- **Tenant** (`base: "tenant"`): an enemy with her own armored body and clips, a failed relay Greywire got into (the story's **Relapses**). The view plays her clips for the rules' names (combat idle, the injured walk, her hit reaction, her fall, a twitch on first seeing her); it fights with a slowed punch (1.05 m, 32 ticks to the blow) and a kick (0.6–1.3 m, one time in two-ish). It has no clip to get up from her fall, so a Tenant type gets no getups unless it sets them. It grunts in her voice pitched down and bleeds her neon blue.
- **Greywire look** (`look: "greywire"`, any body): `greywire.gdshader` drains the body's own texture to a cold grey, crawls dark wire veins over it and lights a few of them from inside, flickering. It casts its shadow like any body. The editor's Library offers both (Base: Tenant; Look: Greywire).
- **Roster** (Library, stats only, no new models): Grey (the cyber zombie, renamed in the Library), Grey guard, Grey runner, Grey brute (Greywire look), Relapse and Elder relapse (Tenant, Greywire), Hollow (the termininja), Hollow stalker, Hollow elite, the First Hollow (boss), and placeholders on the zombie's body for the human enemies until their models exist: Picker, Picker bruiser, Orison sweeper, Sweeper captain.

## D-290 — The levels: three acts drafted as rooms from a kit; ToDo for every placeholder
- **The plan is `docs/LEVELS.md`:** Act I the Lazaret (22 rooms, four of them the existing painted ones), Act II Lowtide, Act III the Mast; about an hour each. Each act has hubs, item, code and switch locks whose clues are split over two rooms, two relay nodes, shortcuts opened from the far side, enemies that return as the act moves on, and story beats in rooms built for them. Acts join with the event action `move` (the Lazaret's lift to `lt_subway`, the bridge to `mt_lobby`).
- **Rooms are generated, then owned by the editor.** `scripts/tools/levels/act*.py` describe the rooms with the kit (`kit.py`). `draft_levels.py` writes the specs, a `BACKDROP.md` per room (the room, then each camera: where it stands, what it sees in the director's words, and the props in its view, nearest first, computed from the camera), the map positions, and a ToDo file per room. A drafted room edited in the editor is never overwritten (its hash in `.draft`). Painted rooms are only given new doors, spawns, meshes and events. Cameras come from the room's shape (one per 7 m along its long side) unless a room places its own. `check_specs.ts` runs the editor's own checks over every room.
- **Nothing in code is about one room:** every puzzle is events and Library entries. New Library items (fuse, data core, cards and keys, valve handle, bolt cutters) and meshes (relay node, lever with an up/down state, fuse box, valve, data case, the Patron's core) have Forma placeholder models (`source/forma/`). Item kinds without their own model yet borrow one.
- **Placeholders are tracked in `ToDo/`**, one file per piece: backdrops and door paintings per room, models, enemies (stats now, models and behaviour wanted), music (Suno prompts), sfx (events already name the files; a missing file is skipped), comics and effects. `ToDo/README.md` is the director's review list.
- The room tests now check that every spawn is in a camera's zone, that what a room places is in the Library with a model, and that each room runs for a second.

## D-291 — Drafted rooms: more cameras, a fight camera, motivated light, particles and loose things with physics (director: "add room lights, particles and cameras as the editor allows"; "make rooms alive by adding 3d models with physics enabled")
- **Cameras:**
  - Two or more per room past 4.5 m, one per 5.5 m of its long side. Each looks across its stretch at most 40° off the room's axis, so neighbours face at most about 80° apart and no cut is harsh (D-099).
  - Big rooms with a fight get a combat camera (D-239): high over the south wall, 72° wide. Its zone keeps 1 m from the walls, so walking to a door cuts back to the room's own camera.
- **Light:** every room keeps its motivated lights. The kit adds ceiling lights in the room's tone where there are few (one per 14 m²), and a soft glow before every glowing prop.
- **Particles:**
  - They are placed only where the room's description has them: sparks, steam, smoke, a fire, a gas leak. A fire brings its own warm light.
  - Some start off and are switched by events as the story moves.
  - Emitters use the existing presets (rate, size, off, cold), so nothing new needs approving under the no-placeholder-effects rule.
- **Physics props:**
  - 12 loose things (`PHYSICS` in `kit.py`): office and plastic chairs, a stool, a crate, a box, a trash can, a barrel, a cone, a bucket, a gas canister, an IV stand and a medical cart.
  - Each is a Library mesh with a Forma placeholder model, placed as a dynamic mesh with its weight, footprint, height and roundness, so it is pushed, kicked, toppled and rolled (D-268 to D-271).
  - The painted rooms are left as the director made them.
- `check_specs.ts` now also checks spawns standing in furniture, spawns that no camera's zone covers, loose things in doorways, on spawns or inside furniture, and where an event's `move` goes. It reports harsh cuts as warnings, since the painted rooms have some by the director's choice. It found and fixed seven Act I doors whose spawns stood in furniture.

## D-292 — What lies on furniture is reached from the furniture's edge; cameras placed to see their zone; the map without overlaps (the director's reports of 2026-12-18)
- **Reach** (report: "item can't be picked up, out of reach"; director: "expand the activation area"):
  - An item, or a usable mesh, resting on a blocking prop (a table, a counter, a shelf, its top within 25 cm of the thing) counts its reach from that prop's nearest edge, not from where it lies.
  - Anything on a surface can be taken from beside it, however deep the surface. Things on the floor are unchanged (`PICK_RANGE` 0.85 m).
- **Cameras** (report: "camera angle hides most of the room"):
  - The kit tries several spots for each camera (the corners and wall middles of its stretch, two insets from the wall, and straight down each aisle). It keeps the one that shows most of its zone: points 0.5 m apart at chest height where you can stand, in the 16:9 picture with no prop between. It prefers hanging high.
  - A camera never hangs inside furniture, and hangs below any slab, vault or mass of hanging cable.
  - Rooms of tall rows (the archive, the server floor) get one camera per aisle looking straight along it (`Room.aisles`). Neighbours face the same way, so every cut is soft.
  - BACKDROP.md now writes each camera's "From ... looking ...:" from where it really hangs.
  - `check_specs.ts` fails a drafted camera that shows under 55% of its zone (the director's painted rooms only warn).
- **The map** (report: "map rooms overlap"):
  - The drafted rooms are laid out afresh from their doors each time. A room that would overlap one already placed (a loop of doors, or floors stacked above each other) moves on, away through its door, until it is clear.
  - `check_specs.ts` fails any overlap on the map.

## D-293 — Placeholder matte paintings for the drafted rooms, from ComfyUI (director: "generate the matte backgrounds with Comfy; these will be replaced with better versions later; in the order the player reaches the rooms")
- **How:** `scripts/tools/matte_comfy.py` sends each camera's greybox render to the local ComfyUI's Qwen Image 2.1 image edit. The prompt asks for a photorealistic matte painting with the same camera, walls, doorways and furniture, plus the room's text and the camera's text from BACKDROP.md. The result becomes the camera's painting, `cam_<id>_paint.png` (D-031).
  - The depth and occlusion still come from the greybox (D-031), and the edit keeps the outlines close.
  - The prompt asks for no furniture on bare floor and no seats, since chairs are live 3D models. Where a room's text itself names fixed seats (the cafeteria's bolted stools), some are painted anyway; walking through them is a placeholder fault.
  - A painting darker than a mean brightness of 0.2 is lifted with a gamma curve, so the floor stays readable.
- **Order:** rooms run cheapest first from the start room. A room costs 1 and a locked door 10 more, and act joins count as doors, so the order follows roughly how the player reaches them.
- **Bookkeeping:** `assets/source/rooms/<room>/matte.json` records the model, seed, prompt and the render's MD5 for each camera painted.
  - A camera whose painting is not recorded there is the director's, and the script never touches it.
  - `--stale` redoes paintings whose greybox render has changed since.
- **Licence:** Qwen Image 2.1 is non-commercial. These are placeholders until better paintings replace them; CREDITS says so.
- **Not yet:** the backdrop variants (`powered`, `drained`, `lit`, `cooled`) and the door transition paintings.

## D-294: enemy voices vary in speed and pitch apart (2026-12-18)
The director: the growls and laughs should vary a little each time so the zombies don't all sound the same. Before, each was played with a small random `pitch_scale`, which changes pitch and speed together (by 3 to 5 %). Now the zombie's scream and grunts, the termininja's laugh and the Tenant's grunts as an enemy go through `_voice()` in `room_main.gd`: speed and pitch are each the sound's base times a random 0.92 to 1.08, picked apart. The Audio autoload has four voice buses (`Voice0`..`Voice3`), each with an `AudioEffectPitchShift` and sending into `Sfx`: the player's `pitch_scale` sets the speed, and the bus's shift corrects the pitch to the one wanted. With all four busy, a fifth voice plays with its pitch following its speed. Your character's own grunts and the other sounds are unchanged.

## D-295: snapping on the world map can be switched on and off (2026-12-18)
The director asked for a setting on the editor's world map to switch grid and object snapping on and off. Its header has the room editor's two buttons (D-066), each kept between visits (`gr.mapSnapGrid`, `gr.mapSnapObjects` in the browser's storage, both on at first):
- **Grid:** rooms move in 0.5 m steps, corners and walls in 10 cm (D-060). Off, they move in 1 cm steps.
- **Objects:** a dragged room's doors catch on the doors they link to (both axes at once), or else its corners on the lines through other rooms' corners. A dragged corner catches the same way, on other rooms' corners and the room's own. A dragged wall catches where its line passes through a corner beside it. The catch reaches 0.3 m, or a handle's size on screen when zoomed out. A pink dashed line shows what it caught on. An axis that caught nothing falls back to the grid.
The logic is pure, in `editor/shared/map_snapping.ts`, with a test.

## D-296: several rooms selected and moved together on the world map (2026-12-18)
The director wants to select several rooms on the world map and move them together.
- **Selecting:** Shift- or Ctrl-click adds a room to the selection or takes it out. Shift-drag on empty map draws a box that selects every room whose whole floor lies inside it, added to what was already selected. Ctrl+A selects all and Esc clears.
- **Moving:** dragging any selected room moves them all by the same amount, so their relative places stay exact. Snapping (D-295) treats the group as one: its corners catch on rooms outside it, and its doors catch on the doors they link to outside it. The grid steps the grabbed room.
- **Panel:** with several selected, the panel lists them. Reshaping, turning, renaming and deleting stay one room at a time.

## D-297: every act laid out as a place that could be built (2026-12-18)
The director: rooms on the map were physically impossible. Doors that link didn't meet, a room could only be reached through another, and links crossed over rooms. Each room's doors sat on walls picked while drafting it alone, and the old layout only pushed rooms apart.
- **A floor plan per act** (`scripts/tools/levels/plan.py`): each drafted room's map place (its north-west corner), its turn (0/90/180/270) and, where needed, a new size. Changed sizes: research lab 14 x 10 (was 10 x 8), elevator hall 10 x 10 (was 10 x 6), choir antechamber 12 x 12 (was 10 x 10). Rooms that link share a stretch of wall (at least 1.3 m). The painted rooms keep their places.
- **Doors follow the plan** (`apply_plan` in `draft_levels.py`, `Room.redoor` in the kit): each door goes to the middle of the shared wall, with its spawn and door leaf. It keeps its id, so events, locks and puzzles that name it still work. A painted room's door stays where it is, and the other room lines up with it.
- **Passages** only where the plan draws one: a corridor room of its own (`fit.make_passage`), with cameras along it, lights, BACKDROP.md and ToDo like any drafted room. Both rooms keep their doors, which now lead into it. Act I has one: `lz_pass_hall_stairwell`, the service tunnel from the hall's east door round the office to the stairwell (about 45 m). Acts II and III need none.
- **Doorways kept clear** (`Room.clear_doors`): furniture standing on a spawn or door, and loose things or set pieces within 1.2 m of a door or 1 m of a spawn, move the least distance to a free place.
- **Checks:** `draft_levels.py` stops if a plan has rooms overlapping, a link whose rooms don't touch, or a passage through a room. `check_specs.ts` now turns rooms as the map does, and tests overlap by the floors' outlines, not their boxes.
- `scripts/tools/levels/fit.py` also holds an automatic fitter (rotate, move, add passages). It is used only for an act without a plan. Tried on these acts, it needed 9 to 12 passages for Act I and found no layout for Act III, so the plans are drawn by hand.
- **Not yet:** the camera descriptions in BACKDROP.md were written before the plans and still say where doors were ("the door to the corridor on the left"). Where a door moved, a sentence may be wrong. Tracked in ToDo.

## D-298: each act has its own map in the editor (2026-12-18)
`world.json` rooms carry `act` ("I", "II", "III"); the drafting script sets it for every act room. A room of no act that an act room leads to joins that act (the office), and training has none. The editor's world map has a dropdown (All acts, each act, No act). It shows that act's rooms framed to fit, and remembers the choice. A door into another act's room shows as an amber ring. Snapping, box select and Ctrl+A use only the rooms shown. The room panel (one or several rooms) picks a room's act, or a new one, and a new room joins the act on show.

## D-299: acts laid out as buildings, from floor plans the director approves (2026-12-18)
Supersedes D-297. The director rejected the per-room plans: the rooms of a facility must add up to a building, with outer walls, and gaps between rooms are not allowed.
- **Floor plans first.** Each act is drawn as floor plans before rooms are furnished: `scripts/tools/levels/map_act1.py` writes `docs/maps/act1.svg`. Every space is labelled by what it is.
- **Spaces you can't enter** fill the building out. They are sealed, collapsed or plant spaces. Their doors are props with a line saying why (director: a locked door is a prop with a message).
- **Rooms on two floors.** A room through two floors (stairwell, tank hall, lift shaft) lives on its home floor and is drawn as a zone on the other.
- **The level generator** (`levels/layout.py`) builds an act from its plan:
  - each room gets its plan size and place; its furnishings spread or close in, and things by a wall stay by it;
  - a door goes in where two spaces share a wall, and a shut-door prop where one side can't be entered;
  - the director's painted rooms keep their own doors.
  Act I is laid out this way: B4 and B3 of one 40 × 45.5 m block. The plan's labels, kinds and floors go in `world.json`, and its other spaces become `world.zones`.
- **The editor's world map is drawn like the plans.** Spaces are filled by kind, with hatching for those you can't enter. Each shows its name with the id under it. Door marks are green when open and amber when locked. A white outer wall is drawn where no other space shares an edge. A door between rooms that don't meet shows a red dashed line, and a door to another floor shows a ring with that floor's name. The act dropdown also lists each floor, and the room panel sets a room's name, kind and floor.
- `check_specs.ts` checks overlaps only between rooms on the same floor.
- **Not yet:** in rooms that changed size or had doors moved, the camera descriptions in BACKDROP.md and some furniture still follow the old layout. Furnishing each room for the plan is the next step, after the director approves it.

## D-300: a door can play a video, and the transition lasts as long as it (2026-12-18)
A door's look has a new type, `video`. Going through that side plays `door_<id>.ogv` full screen with its own sound, and the room changes behind it. Stairs are doors like any other: the side going up plays a climb video, the other side a descent.
- **Length:** the editor stores the video's length (`look.length`, in seconds, from ffprobe). The simulation's door sequence then lasts the fade out, the whole video and the usual black tail (`RoomSim.door_ticks`), so a door can also be the cinematic on the way into a room.
- **Upload:** the editor's server turns any video ffmpeg reads (MP4, MOV, WebM…) into Ogg Theora with Vorbis sound, the only video Godot plays.

## D-301: each enemy has a sight range, a field of view and a hearing range (2026-12-18)
The director: a zombie shouldn't notice you all the way across a long corridor, and shouldn't react if you come into the room behind it. Until now an enemy noticed you along any clear line, at any distance, in any direction.
- **Until it notices you**, an enemy sees you only within its `sight` (m) and inside its field of view (`view`, degrees across, round the way it faces), with nothing tall between. It also hears you whichever way it faces: running within `hear` m, walking within half of that. Standing still makes no sound. Hearing still needs a clear line, so it doesn't carry through tall props.
- **Once it notices you, or is hit**, nothing changes: it is aggroed for good and hunts you by line of sight alone (D-049).
- **A body lying asleep** (D-197) has no facing, so `wake_sees` uses the range alone.
- **Defaults by base** (`AWARE` in `game/rooms/zombie.gd`, `ENEMY_AWARE` in `editor/shared/library.ts`; an editor test checks that they match):

  | Base | Sight | View | Hear |
  |---|---|---|---|
  | zombie | 7 m | 110° | 3 m |
  | ninja | 12 m | 150° | 5 m |
  | tenant | 9 m | 130° | 4 m |

  A type in the Library can set its own `sight`, `view` and `hear`. The Library panel shows them, with the base's value as the default. No type sets its own yet.
- **Not yet:** a gunshot, a scream or a fight doesn't alert other enemies; each one notices you only for itself.

## D-302: debug keys F4 (no damage) and F6 (infinite ammo) (2026-12-18)
The director asked for two debug keys. Like F5 (D-137), they work only in debug builds of the rooms, so testers' release builds don't have them.
- **F4** switches no damage on and off. It is the same switch as `--gr-god`: a blow still staggers you but takes no life, and the events' `hurt` action takes none either.
- **F6** switches infinite ammo on and off. The gun in hand stays full: a shot uses no round, and an empty gun is filled the moment it is raised, so it never needs a reload. It works with any gun the `handgun` slot holds.
- Each key shows its state top right ("NO DAMAGE (F4)", "INFINITE AMMO (F6)"). Both outlast F5 and a training restart, but not quitting the game.

## D-303: a bullet that lands throws a spurt of blood out of the wound (2026-12-18)
The director wants to see blood come out where a bullet hits, enemies on the floor included: thin particles like electric sparks, but red and with less travel.
- **Where:** the sim's shot `hit` event carries `impact` [x, y, z]. For a standing enemy it is where the bullet's line meets the body's near side, 0.18 m from its middle, at chest height: 1.05 m on the cyber zombie, in proportion on the other bodies. For a body on the floor it is 0.1 m short of the spot the aim went down to, at the aim's height there (0.25 m). The view puts all of a shot's hit effects there, the existing spray and sparks too.
- **The spurt** (`blood.gd`, `bullet`): about 26 thin streaks out of the wound and up, toward you, and for a standing enemy about 10 more out of the far side, as if through. They are streaks along their flight, like sparks. They are short-lived (about 0.24 s) and slowed hard, so each travels under 0.4 m, where the sparks preset flies metres. They thin as they go and fade at the end.
- **Whose blood:** each tint has its own streak colours: dark red, the termininja's black oil, or a Tenant's neon blue. They are unlit, so the thin streaks still read in a dark room. A machine still sparks, and a training hologram shows nothing (D-261).

## D-304: an enemy getting up can be hit from the first tick of it (2026-12-18)
Supersedes D-165's window. The director: enemies should have no invulnerability while they stand up. Until now a blow or a shot could land only in the last half of getting up (`RISE_OPEN`, 110 of its 221 ticks).
- `open()` is now true from the first tick of getting up (`floor_t <= RISE`). While it lies there, landed and not yet rising, the leg sweep (D-138) and a shot aimed down at it (D-265) still reach it, so there is no gap between the two. The fall itself, before the body has landed, still can't be hit.
- As before (D-165), a blow on a rising enemy puts it on its feet at once, with full life less the blow, staggered.
- **No jump:** the stand clip's root moves from where the fall left the body to where it stands over its first 30 ticks (D-040). Caught in those ticks, it takes the rest of that move at once (`_finish_rise`), so it stands where the rise would have put it. The view eases from the stand clip into the hit reaction over 0.2 s, not 0.04 s.

## D-305: every interactable must be reachable, and a door's zone belongs to the door (2026-12-18)
The director found two things they couldn't interact with. In the morgue, the drawers stand in two rows, and the upper one in each column could never be opened. In the cafeteria, the noticeboard beside the kitchen door usually took the press meant for the door. The game picks what the interact button acts on by distance on the floor alone, ignoring height (D-292), so two things stacked over each other, or one crowded by another, can't be told apart.
- **The game:** standing in a door's zone, the interact button always goes to the door. Things beside a door are used from beside it.
- **The rule** (`unreachableUsables` in `editor/shared/schema.ts`): every prop or mesh an event answers to with the interact button needs at least one place on the floor where it takes the press. That place is in its reach (0.85 m, as the game measures it), out of door zones and furniture, and nearer than every other interactable by at least 5 cm. Reach is measured as the game does: a prop by its size, unturned; a mesh by its Library block; a thing on furniture from the furniture's edge.
  - The editor's Inspector shows a warning on a prop or mesh that fails, naming what takes the press instead.
  - `check_specs.ts` fails the room.
  - Items are left out, since picking one up removes it.
- **The morgue:** only the lower row of drawers answers the button now; the upper drawers are scenery. Sgt Pell's effects and the fuse moved from drawer 7, which was right above drawer 3, to drawer 2. The clipboard's log and LEVELS.md say so. The change is in `act1.py` and in the drafted spec (its `.draft` hash updated).
- **Noticed, not changed:** the morgue's sealed cold-store door stands behind the drawer bank on the west wall, a leftover of the D-299 layout.

## D-306: the dev room reload is F10, not F5 (2026-12-18)
The director moved D-137's room reload from F5 to F10. It works as before, in debug builds of the rooms, and for the training encounter (D-215). The editor's Combat panel and the guides say F10.

## D-307: before a camera is painted, the game shows its lit greybox render (2026-12-18)
The director: running the game on greyboxes, the rooms should look like their lit exports, not the flat live greybox. A camera without a painting now shows its exported render, `cam_<id>.png` with `cam_<id>_depth.png`, as its backdrop, as a painting would show (`RoomData.pictured`). Those renders come from the editor's export or `build_room.py`, and almost every drafted room has them. The live greybox (D-065) is still drawn for a camera with no render.
- **Out of date:** a render shows the room as it was when it was exported. After changing a room's layout or cameras, export it again.
- **Imports:** the room test now also checks these renders import lossless. It found `mt_offices/cam_a.png` set to be compressed once Godot saw it used in 3D, and that is fixed.
- Reflections (D-101) still need a painting.

## D-308: the in-game map marks the doors, coloured by their state (2026-12-18)
The director: the map should show discovered doors, red when locked shut, yellow when locked for now, blue when open.
- **Discovered:** the doors of every room you have been in, each drawn as a stretch of its wall as wide as the doorway.
- **States** (`RoomSim.door_state`):
  - **Open (blue):** the door isn't locked.
  - **Locked (yellow):** it is locked, and some event in any room or the Library unlocks it: a key, a keypad, a lever.
  - **Sealed (red):** it is locked and nothing ever unlocks it. The sealed ways through that are only props (`shut_*`, D-299) are sealed too.
- The big map has a legend: Open, Locked, Sealed. The map is redrawn each time the menu opens, so a door you unlock turns blue.

## D-309: debug key F5 opens every door of the room (2026-12-18)
The director asked for a key that opens all the doors in the current room, with every requirement met: items, codes and earlier interactions. F5, in debug builds of the rooms, unlocks every door of the room for good. Going through them skips their events too: no keypad, no key check, no message, no cinematic. It shows "DOORS OPEN (F5)" top right for two seconds. F10 still reloads the room (D-306).

## D-310: a saved room re-renders its unpainted cameras when their layout changed, and warns about painted ones (2026-12-18)
The director: a lit greybox render (D-307) goes out of date when the layout changes, so saving a room should render it again; where a camera is already painted, the editor should warn that the layout changed.
- **What counts as the layout** (`cameraLayout` in `editor/shared/schema.ts`): what the camera's picture shows, which is the floor, the wall height and colours, the props without models, the lights, the glass areas and the camera's own position, aim and lens. Events, spawns, zones and items don't count.
- **The record:** `assets/rooms/<id>/renders.json` gives, for each camera, the layout its render shows. A camera without a record is taken to show the room as it was before the save. Exporting a camera's greybox from the editor records it as the room as saved.
- **On save** (`editor/server/src/renders.ts`):
  - A camera without a painting (`cam_<id>_paint.png`) whose layout changed, or that has no render, is rendered again by Blender in the background: `build_room.py --renders-only --cams=a,b`. That writes only those cameras' `cam_<id>.png` and depth image (about 12 seconds a camera). `room.json` and the PSDs are left alone.
  - Renders run one at a time per room. A save during a render queues another render.
  - The editor's status line says which cameras are rendering and when they are done, and the pictures refresh.
  - Blender is `$BLENDER`, else the newest under `C:/Program Files/Blender Foundation`, else `blender` on the PATH.
- **A painted camera** is never re-rendered: its painting was made over its render, and its depth must match the painting. If its layout changed, the save message names it, and the camera's Inspector shows an amber warning until its greybox is exported and recorded again.
- `build_room.py`'s Godot import files now skip a folder with no `project.godot` above it. Before, it searched up the tree forever.

## D-311: the in-game map shows one floor at a time (2026-12-18)
The director: the map drew the floors on top of each other. The floors of a building, and the buildings of the acts, share map space. The map now shows only the visited rooms on your current act and floor, as `world.json` gives them (`act`, `level`). The big map names the floor in its top right corner.

## D-312: a failed save when leaving a view opens the unsaved-changes dialog (2026-12-18)
The director: the editor's Map, Library and Combat buttons only worked sometimes. With auto-save on, leaving a view with unsaved changes saves it first (D-062). When that save was refused, the click did nothing, and the reason was only shown in the view's status line. Now the unsaved-changes dialog opens and says the save failed, with Stay or Discard.

## D-313: a camera behind a wall sees the room through it (2026-12-18)
The director: `lz_maintenance` camera a's greybox was almost white, while the editor showed the camera framing the room. The camera stood 0.45 m behind a wall, past the floor's edge. The editor's view draws walls only from inside the room, so it saw straight through that wall. Blender and the editor's Export drew the wall solid, and the render showed its outside face filling the frame.
- **The rule, now everywhere:** a wall is left out of a camera's picture when the camera stands on its far side of the floor edge. That holds for the render, the depth, the glass mask and the depth behind glass, in Blender (`build_room.py`: each wall knows its edge, and `camera()` hides the ones it stands behind) and in the editor's Export (`cutWalls` in `scene.ts`). The game's own greybox and shadow catcher already drew walls one-sided. So a camera can be set behind a wall for a wider shot, as in the classic fixed-camera games.
- The depth ray tree keeps a cut wall's name, so the PSD layer ids don't move.
- The browser test still expected the Combat panel's old "Press F5" message from before D-306: fixed. Four other browser checks (the map's hall-office link and three Library checks) were already failing at the last commit; they are left as found.

## D-314: room lights are point lights, so nothing's shadow or light follows you (2026-12-18)
The director: the shadows of enemies standing still changed as your character walked, in every room. D-123 fixed this for fixed items only. The cause was D-034: each room light was a directional light re-aimed every frame from the light's place to you, with its strength set by your distance from it. So every other body's light, shadow and contact shadow followed you. In the office, a zombie under the green lamp turned green whenever you came near that lamp, and its shadow swung away from you.
- **Point lights:** each room light is now an `OmniLight3D` at its place, with cube shadows (blur 1, the D-180 biases) and the same layers and casters as before. Its falloff (Godot's window at the light's range, decay `OMNI_DECAY` 0.7, energy × `ROOM_LIGHT` × (0.5 + 0.053 × range)) fits the old (1 − d/range)^1.5 within about 5 to 10%. The world view's shadow atlas is 4096.
- **The shadow catcher:** for a point light, Godot's `ATTENUATION` combines distance falloff and shadow, so `1 − ATTENUATION` would darken every spot far from the light. Each light has a double with opposite energy and no shadow, seen only by the catcher. Its term cancels the falloff, leaving falloff × shadow, so a shadow is darker near its light and nothing else darkens. The shader takes the sign of the light's brightness for that.
- **Contact shadows** lean away from the lights as seen from each body part (`ContactShadow.lean_at`), not from where you are.
- **Checked:** in the office, with you at two places, the standing zombie is lit the same in both. Before, it was green in one and grey in the other. Shadows on versus `--gr-off=shadows` show your cast shadow about as strong as before.

## D-315: gunshots have a muzzle flash (2026-12-18)
The director asked for muzzle flashes on gunshots, with a film still of a pistol's flame as the reference. D-141 had left them out until one could match the art (D-136). `game/view/muzzle_flash.gd`, view only:
- **The flash:** for 55 ms (about three frames), a plume of burning gas out of the barrel, about 0.6 m long (0.75 to 1.25 times that per shot). It is two sprites at right angles about the line of the shot, so it reads from any camera, with a star of fire at the muzzle facing the camera. Additive and unlit, white-hot at the core, through yellow to orange at its ragged edge. It fades out quickly.
- **The sprites:** `assets/textures/fx/muzzle_side.png` and `muzzle_front.png`, 2 x 2 variants each, made from fractal noise by `scripts/tools/gen_muzzle.py` like the particle sprites. Each shot picks variants, a length and a roll at random, so no two look alike.
- **The light:** a warm point light (energy 9, range 4.5 m) for the same moment, lighting the characters and the things that stand still. It doesn't touch the shadow catcher, where a light without its shadow would darken the room (D-314).
- **After it:** a few white-hot sparks of burning powder thrown on ahead, and a thin wisp of smoke that drifts on and rises for about 1.3 s.
- **Direction:** along the shot (your facing), not the gun model's line. The view kicks the gun up on the same frame.
- `--gr-off=particles` leaves it out.

## D-316: the menu names the room, not its id (2026-12-18)
The director: the minimap should show room names, not their ids. The menu's header ("… // TERMINAL LINK_v4.2") and the minimap's title ("TACTICAL MINIMAP // …") now show the room's name from `world.json`, through `tr()` like other names from the data. A room without a name shows its id made readable: the act's prefix dropped and underscores turned into spaces, so `lt_noodle_bar` shows NOODLE BAR. That covers the training room and every room of Acts II and III, none of which has a name yet. A name set on the editor's world map takes over.

## D-317: a camera's preview shows its floor zone (2026-12-18)
The director: the 3D view's preview of what the selected camera sees (D-185) should draw the camera's blue floor zone. The preview still leaves out the other helpers, markers and zones. Only the selected camera's own zone shows in it, as the blue fill and outline of the 3D view (`zoneOverlay` in `scene.ts`), so you can see from the camera where its shot takes over.

## D-318: relay chairs: rest, heal, and wake there without being told (2026-12-18)
The director: a room with a relay node should have a chair like the VR chair in the starting room. Using it heals you and saves the point where you wake, but the game doesn't say so. The first time you die and wake there, you only have a feeling you've been here before. Supersedes D-288's sync on the node itself.
- **The chair:** a new Library mesh type, `relay_chair` (the VR chair's model, for now), stands beside the node in all six relay rooms. It is 1.25 m along the wall, beside the `relay` spawn, placed where it is clear of props, meshes, doors and spawns. The drafting kit's `relay_node()` places one too (`chair`, `chair_out`).
- **Using it** is one Library event, "Relay chair: rest", for every chair: full life, **Sync** with the room's `relay` spawn (which saves), and the line "You lie back. The node's hum fills your head, and the pain drains out of you." Nothing mentions saving or waking.
- **The node** only hums when used ("A cradle of cables round a glowing core…"). Its description no longer says it saves. `RELAY_ASK` and `RELAY_SYNCED` are no longer used.
- **The first new body:** D-288's first corruption line ("Welcome back") is replaced by "I have a feeling I've been here before." The later corruption lines stay.
- **Events can name a mesh by its type:** an interact or hit event whose id is a Library mesh type answers every mesh of that type, as item kinds already did. The event editor offers the types after the room's mesh ids.
- **Still to decide:** the death screen still shows SIGNAL LOST before you wake. Lying back has no animation yet.

## D-319: the first rooms follow the Lazaret's naming (2026-12-18)
The director: the four rooms they made and named first are renamed to the `lz_` pattern of the rest of Act I's floor.
- `start` is now `lz_tank_room`, `hall` is now `lz_hall`, `office` is now `lz_office`, and `lab_storage` is now `lz_decontamination` (its map name, "Decontamination corridor").
- The rename moves the room folders and their PSD sources. It also updates each image's `.import`, the `world.json` keys, and the doors and events in other rooms (`lz_corridor`, `lz_service`). This is the editor's own rename (`Store.renameRoom`). The two drafted rooms' `.draft` hashes follow their new `spec.json`.
- The hall's old-style door paintings (`hall_door_1*`, found by `<room>_door_<n>`) are now `lz_hall_door_1*`. The office's two orphaned `.import` files (no pictures) are gone.
- In code, the fallback room is now `lz_hall` (`RoomData.start_room`, `RoomSim._init`). Also renamed: the level scripts (`act1.py`, `map_act1.py`, `plan.py`), `matte_comfy.py`'s fallback, the tests and their frozen fixtures (`tests/fixtures/rooms/lz_hall.json`, `lz_office.json`), `CLAUDE.md`'s example and `CREDITS.md`.
- **Not renamed:** the `start` spawn, which still marks where a new game begins (D-065). Door and spawn ids such as `to_start`, `from_hall` and `to_office` stay; renaming them would mean repainting the door paintings named after them. `training` stays too: it is the disconnected debug room, not part of the floor.
- The earlier decisions keep the old names.

## D-320: the relay tank, in 3D, in the tank room and every relay room (2026-12-18)
The director painted the tank out of the tank room's backgrounds and gave two models, the tank open and closed, to stand in for it and to reuse in each relay room. The closed one needed glass. The relay chairs (D-318) stand near the tanks.
- **The models:** `scripts/tools/build_tank.py` builds `assets/models/props/relay_tank.glb` and `relay_tank_open.glb` from the director's files, kept in `assets/source/props/`.
  - The closed tank goes from 1.3 million triangles to 90,000.
  - Both are scaled by the same factor to 2.45 m, the old greybox pod's height, so a body fits inside. Both stand on the floor, centred on the tank's axis, with the front toward +Z.
  - The closed tank's front opening is found by casting rays out from its axis: it spans 106° and from 0.30 m to 1.74 m up. It gets a curved pane of pale blue glass (object `glass`), just inside the frame, with the armor case's faint streaks (D-121).
- **The Library:** a mesh type `relay_tank` with the states `closed` and `open`. Its `open` look is a second type, `relay_tank_open`, the open model. Both block a 1.2 m square.
- **The tank room:** the greybox pod (`pod_base`, `pod_glass`, `pod_cap`, `pod_ring`, `pod_pipe`) is gone. The `relay_tank` stands where the pod stood (-3.6, -4.2), open, because you have just climbed out. The three cameras' depth, glass and renders were rebuilt without the pod. The paintings are the director's.
- **The relay rooms:** each has a closed tank with its back to a wall (or a rack), the relay chair beside it, and the `relay` spawn 1.15 m in front of it, facing out: a new body steps out of the tank. Each spot was searched for, then checked in the game. The rules:
  - It is clear of props, meshes, doors and the ways in from them, and of the node's front.
  - It is in full view of the camera you wake into, at least 3.2 m from that camera, and the node doesn't hide it.
  - In the noodle bar, the server cafe and the server floor no spot met every rule, so those three were placed by hand. The noodle bar's tank stands at the edge of its view: that small room has no other wall free.
- The drafting kit's `relay_node()` now takes `tank=(x, z, yaw)` and `chair=(x, z[, yaw])`. The act scripts carry the new spots.
- **Not done yet:**
  - The open tank's door panel is the model's own opaque grey, not glass.
  - Waking doesn't open the tank, and the death screen still shows SIGNAL LOST (D-318).

## D-321: the relay tank opens when you wake and closes when you rest; the open door is the closed door (2026-12-18)
The director: yes to the tank opening when you wake in it and closing when you rest in the chair. The open tank's door should be the same door with the same glass, in another position.
- **Two Library events:**
  - "Relay tank: a new body steps out of it": on waking (`relay`), the room's `relay_tank` turns to `open`.
  - The relay chair's event: resting also turns it back to `closed`, with a new body inside.
  - Every relay room's tank has the id `relay_tank`, so the two events serve them all. The tank room's tank (`tank`) stays open.
- **The open tank's door** (`build_tank.py`):
  - The closed tank's own door is lifted out of its model: frame, rivets, handle and hinge knuckles, the pieces wholly in the opening's sector at the frame's radius.
  - The door and a copy of its glass are swung about the door's hinge (-118.5°) to where the director's open model hangs its door.
  - That model's own door, with its opaque grey panel, is removed. The open model now carries the closed one's textures for the door too (20 MB).
- **The tank room:** `box1` (a glass slab) and `box2` stood in, in the depth, for the painted tank's open door and its handle (D-031 era). The painted tank is gone, so they are gone too. The cameras' depth and glass were rebuilt without them.
- **Still to do:** the open door has no block of its own: the tank blocks a 1.2 m square, and the swung door stands outside it.

## D-322: the open relay tank's door blocks the floor (2026-12-18)
A report (F7, "clipping") had you walk through the open tank's door in the tank room. A mesh type blocked only one rectangle centred on it, and the swung door stands outside the tank's 1.2 m square.
- **A Library mesh type can block more floor:** `blocks`, up to 8 outlines of [x, z] points in metres at yaw 0, besides its `block`. The sim turns them with the mesh's yaw and scale.
  - They count for the type the mesh shows just now. A state whose look is another type with `blocks` uses that type's, so the closed tank's front stays free and the open one's door blocks.
  - The editor's Library keeps the field.
- **`relay_tank_open`** blocks its door: a 0.93 × 0.29 m strip, front-left, measured from the built model.
- **The swing in the relay rooms:** in three rooms the open door would have reached something.
  - `lz_server`: the relay chair moves 0.35 m along the wall.
  - The server cafe: the relay chair moves 0.3 m along the wall.
  - The roof garden: the tank, chair and spawn move 0.45 m south, clear of the nest.
  - Every relay room's door swing is now clear of walls, props, meshes, doors and spawns.
- A test checks the report's spot, and that a closed tank's swing is free until it opens.

## D-323: fixed props take the room's light from its paintings; the relay tank loses its blue (2026-12-18)
The director: the 3D relay tank should look like the pre-rendered tanks beside it; the problem was a blue tint. Two causes: the model's steel texture is blue-grey (77, 87, 90 on average), and it was lit only by the grey studio sky and the room lights, one of them blue, right over the tank. The painted tanks are warm grey steel.
- **The room on their metal:** fixed props (a mesh type with a `block`) get a second pass, `game/view/shaders/prop_env.gdshader`, using the room's environment map built from its paintings (`env.png`, D-160).
  - It adds the map along the mirror direction, tinted by the metal's colour and weaker where the metal is rough.
  - It also adds the map round the surface's normal as diffuse light on the non-metal parts.
  - Glass and other see-through materials are left as they are.
  - Mirror strength is 2.2, diffuse 1.0.
- **A tint per mesh type:** a Library mesh type can have `tint` [r, g, b], multiplying its model's colour (white by default), and the editor's Library keeps it. `relay_tank` and `relay_tank_open` have (1.12, 1.03, 0.88).
- **Measured** in the tank room, camera b:

  | Part | Before | After | Painted tank |
  |---|---|---|---|
  | Cap | (48, 55, 57) | (69, 70, 59) | (72, 69, 56) |

- **Not changed:** the room's lights, including the blue one, so your character is lit as before. In the greybox relay rooms the tank takes their teal light.

## D-324: the relay tank is the painted tanks' size (2026-12-18)
The director: the 3D tank should be the same size as the broken painted tank beside it, keeping the same share of its last ring under the floor.
- **Measured** through camera b of the tank room. The painted tank stands where its greybox stand-in is.
  - Its cap is about 8.5 % wider than the 3D tank's.
  - Its top is about 4 % higher.
  - Both tanks are scaled by 1.06 (`SIZE` in `build_tank.py`, on export), splitting the difference: 2.6 m to the top of the pipe.
- **Under the floor:** the director had lowered the tank room's tank by 8.4 cm, to match the cinematic. It now stands at -8.9 cm, the same 3.4 % of its height.
- **Floor:** the block is 1.27 m (was 1.2), and the open door's outline (D-322) is 6 % larger. Every relay room's door swing is still clear.

## D-325: AlterEgo, an enemy with your body and your moves (2026-12-18)
The director: a new enemy with the hero's model and moveset, its reds (bandana, sash, bodysuit lines, eyes) turned blue, named AlterEgo.
- **Body (`base: "alter_ego"`):** your armored body from `models/characters/kunoichi_blue/`.
  - The parts share the kunoichi's meshes, normal and metal maps (by relative paths). Only the colour texture is its own.
  - In that texture, saturated crimson (within 22° of hue 355, saturation over 0.42) is turned to blue (hue 215); skin and lips are untouched.
  - It keeps your materials and your latex's reflection; the Tenant's damped metal is not applied.
  - It walks your own walk at your pace (1.23 m/s) in your combat stance, reels with your hurt clip and falls with your fall. It never gets up unless its type says so, as the Tenant.
- **Moves:** your clips with your timings from `ATTACKS`, as enemy moves (`ALTER_*` in `zombie.gd`).
  - **Openers:** your jab (startup 14 ticks against your 5) and first kick (30 against 13), wound up longer so there is a tell. Your running kick comes from 2.3 to 3.5 m, its leap closing the gap.
  - **Strings, a new move field:** `then` lists [move, chance], tried in order when a move ends. The first that comes up and whose reach holds you follows at once, at your own pace.
    - jab → cross (0.8) → hook (0.6) or kick (0.5)
    - kick → double kick (0.55) → jumping kick (0.5) or hook (0.4)
  - **Blow shares:** jab 0.6, cross 0.7, hook and kick 1.0, the double kick 0.6 twice, the jumping kick 1.5, the running kick 0.4 rising and 1.5 at the finish.
- **Dodge:** when you begin a blow within 1.6 m and facing it, between its own moves, it springs back with your dodge three times in ten. It travels 0.75 of the clip, as yours does, then rests 24 ticks.
- **Sound and blood:** your swing and your effort grunt a shade lower, silent on seeing you, and it bleeds your neon blue.
- **Library:** `alter_ego`: 16 life, 14 damage, hesitates at most 0.5 s, eager 0.5. Sight 10 m, field of view 140°, hears 5 m. The editor offers the base.
- A test checks its numbers and its strings' targets, and in six fights that it opens with your moves, goes on down your strings, lands blows and dodges.

## D-326: a glitched fourth training program with two AlterEgos (2026-12-18)
The director: a new VR training difficulty whose name is a string of glitched characters, with 2 AlterEgos, 2 healing items, 1 gun and 2 magazines.
- **`glitch`** in the Library's programs, after The One. Its name `PROGRAM_GLITCH` is `∆Ł̃¥Œ̈R̊ ẞ̌ĢØ¦`: "ALTER EGO" garbled.
  - It is built only from glyphs and combining marks the UI font (Oxanium) has, so it shows as written.
- **Enemies:** two AlterEgos (D-325), side by side 2.4 m ahead. They come in their own blue bodies, not the hologram look the other programs use, so they read as you.
- **Items:** the handgun, two magazines and two healing injectors, in the corners as The One's.
- **Music:** the boss music, as The One. The director did not ask for it; it can be removed in the editor's Training tab.
- The tests check it comes after The One and brings what it should.

## D-327: the relay chair plays the upload, at the video's pace (2026-12-19)
The director: `neural_chair_upload.mp4` plays every time you save in the chair. The screen dims to 90 % black, and "You lie back…" waits for X. Then the first half of the video plays as three quick comic cuts (legs, waist, eyes), and the second half plays whole in 90 % of the screen's height. It ends on a comic effect, using the frame 2 s before the video's end, with UPLOAD COMPLETE fully legible in white with a black border. The audio runs without a break, and the page keeps the video's pace.
- **Clips** (`scripts/tools/cut_upload.py`): `upload_legs`, `upload_waist` (800 x 400) and `upload_eyes` (640 x 640) are each a third of the first 5.875 s.
  - The eyes cut holds still on the head, and the video's own push-in is its zoom (director).
  - `upload_full.ogv` is the second half, and `upload_ink.png` is the frame at 9.75 s.
  - The clips are silent. The whole soundtrack is `sfx/upload.ogg`.
- **Comic page options:**
  - `line`: a translation key said over the dimmed room. X closes it, then the page and its `sound` begin. In the sim it is `cine_line`, and `cine_t` waits at 0.
  - `back`: how dark the room behind is.
  - A panel's `at`: seconds from the start, so the cuts come at 0, 1.958, 3.917 and 5.875 s whatever came before. The page before fades as an `at` panel comes. The page lasts 11.75 s, the video's length.
  - `ink_still`: the picture that turns to ink in place of a video's last frame.
  - `ink_over`: a picture laid over the panel as it inks, never inked itself. `scripts/tools/upload_text.py` draws `upload_ink_text.png`: UPLOAD COMPLETE in Oxanium, white with a 9 px black border, over the video's own glowing words.
- The chair's event heals, syncs and closes the tank, then plays `chair_upload`. Its line is `RELAY_CHAIR_REST`, now the cinematic's `line` (the after-event is gone).
- Tests check the line waits for X, the panels' times, the clips and the soundtrack.

## D-328: AlterEgo reacts, falls and gets up as you do, and sometimes shadow-steps (2026-12-19)
The director: hit, AlterEgos took a stance with both arms out; they should take your pose. Their eyes should glow blue. They sometimes stood up instantly after falling, with no animation. They should now and then use the shadow-trail evade. For consistency, your afterimages are red and AlterEgo's blue.
- **Hit:** your `react_high` at its own pace, not the zombie's hit clip at 1.9.
- **Eyes:** `kunoichi_blue/textures/eyes_glow.png`, an emission mask of the irises, is on every part (`emissiveTexture`, strength 4).
- **Knocked down** (a drop kick with life left): it plays your `knock`, then your `down` held, then your `getup` from its start at 0.6 of its pace. The zombie's fall, lie and rise timings are per enemy now (`down_t`, `rise_t`, `rise_blend`, `kick_fall_t`). AlterEgo's are 26 ticks to the floor, 80 down and 38 getting up, with no root shift.
  - Before, it took the zombie's 221-tick rise but played the 0.38 s getup clip from 1.2 s in, past its end, so it stood at once.
- **Shadow step:** one dodge in five (`ALTER_SHADOW_CHANCE`) is your side dodge, left or right at random. It springs 1.57 m sideways, nothing reaches it meanwhile, and it leaves afterimages every 0.05 s.
- **Afterimage colours:** `Afterimage.of` takes a tint. Yours (focus, D-243) are red now and AlterEgo's blue.
- Tests check the knockdown timings and that the shadow step carries it over a metre to a side.

## D-329: AlterEgo wears the director's own retexture (2026-12-19)
The director supplied `temp/alterego/alterego.glb`, a retexture of the hero, to use for AlterEgo.
- Its mesh is the hero's: the same 22,027 vertices and the same UVs. Only its colour texture is taken, so the skeleton, animations and parts stay as they were (D-325).
- **Texture:** the 8192 px colour texture, scaled to 2048 (the enemy cap), replaces the scripted recolour in `kunoichi_blue/textures/texture.png` (18.4 MB to 5.9 MB). It has white suit panels and a blue sash and bandana.
- **Kept:** the normal and roughness maps stay the hero's shared ones, and the glowing-eye mask still fits (D-328).
- The 68 MB source glb stays in `temp/`, untracked.

## D-330: AlterEgo falls with your full fall, and rises along it played back (2026-12-19)
The director: knocked down, AlterEgos flew all the way to the floor in one rigid pose.
- **Cause:** D-328 gave it your `knock`, `down` and `getup` clips. These are the street slice's quick clips (D-001 to D-020): `down` has two keyframes, and `knock` and `getup` last under half a second each.
- **Fall:** a drop kick now plays your `fall`, the 2.2 s clip of your death fall, from its start. The body is down 70 ticks in. It lies 130 ticks in all, the fall included.
- **Rise:** your `fall` played backwards at 1.6 times its pace, from where it lies to 0.25 s into the clip (74 ticks). The clip carries the body, so there is no root shift.
- **Missing:** a real getup animation for your body. The played-back fall stands in until one is made.

## D-331: a blow as hard as the running flip kick floors you (2026-12-19)
The director: you should also fall to the floor when hit by a backflip-level attack.
- **Which blows:** any enemy blow with a share of 1.5 or more (`FLOOR_SHARE`): AlterEgo's running-kick finish and jumping kick, and the termininja's leap.
- **Fall:** your `fall` clip at 1.3 times its pace (102 ticks), then 12 ticks lying, then the fall played back at twice its pace up to 0.25 s into it (59 ticks). That is 173 ticks, about 2.9 s, in all.
  - The sim moves you along the clip's root travel, forward and back. The view follows the sim's place in the clip (`RoomSim.floor_clip`).
- **While down:** the buttons and the stick do nothing, and no blow lands, so a heavy blow cannot be followed up on the floor.
- **Life:** the blow takes its damage as any other. A blow that empties your life is still the death fall.
- The tests check that an ordinary blow only staggers you, that a 1.5 blow floors you, and that nothing lands while you are down. They also check you are up again after about `FLOOR_TICKS`, your presses ignored meanwhile.

## D-332: your hook can leave you short; the enemy's counter comes through your blows (2026-12-19)
The director: you could spam punch and enemies never got a chance to respond. After the third punch you should be at negative frames, giving enemies a gap to attack, but not every time.
- **Cause:** the hook (`punch3`) staggered for 44 ticks, and your next jab landed about 25 ticks later. The counter (D-157) never fired, and when it did, your jab cut off its wind-up.
- **Short stagger:** half the time (`GAP_CHANCE` 0.5, the enemy's seeded rng), the hook staggers only 16 ticks (`GAP_STUN`), which ends before your recovery does. The enemy is then `braced`, and its counter goes off the moment it is free.
- **Braced counter:** your blows during that swing still take life, but don't stagger it or cut it off, so the swing comes through unless you dodge. A blow that empties its life still drops it.
  - Against the zombie's swipe you are free about 18 ticks before it lands.
- **Unchanged:** the other half of the time the hook staggers as before, so a string can go on. The kicks are unchanged.
- The tests check that the short stagger comes some of the time but not all, and that a jab hurts the braced counter but doesn't stop it.

## D-333: UberEgo, a red-and-gold AlterEgo; the glitched program brings one (2026-12-19)
The director supplied `temp/alterego/uberego.glb`, a red and gold retexture of the hero. UberEgo has twice AlterEgo's life, black shadows, 1.25 times AlterEgo's pace, and dodges more. The glitched program now brings 2 AlterEgos and 1 UberEgo.
- **Body:** `models/characters/kunoichi_uber`. It uses kunoichi_blue's six parts (the hero's meshes; the glb's UVs match) with its own colour texture, scaled from 8192 to 2048. Its glowing-eye mask is the same as AlterEgo's, gold, to match its gold eyes.
- **New Library fields for an enemy on her body** (the game and the editor take them):
  - `body`: a model folder.
  - `shadow`: the shadow step's afterimage colour.
  - `tempo`: the pace it lives at, everything included: walk, moves, dodges, hit-stop. It steps `tempo` times a tick on average, as focus owes steps (D-243). Enemies at 1 step as before.
  - `evade`: the chance it dodges your first blow (AlterEgo's 0.3 unless set).
- **`uber_ego`:** base `alter_ego`, 32 life (AlterEgo 16), 14 damage, tempo 1.25, evade 0.6, shadow black, body `kunoichi_uber`. Its blood, sounds and moves are AlterEgo's.
- **Glitch program:** AlterEgo, UberEgo and AlterEgo across the room, UberEgo in the middle a little further back. The items are as before.
- Tests check UberEgo's numbers, its body, that a move runs 1.25 times as far in the same ticks, and the program's line-up.

## D-334: AlterEgo's flip kick comes after a run-in, closer, with a cooldown (2026-12-19)
The director: AlterEgos and UberEgos spammed the backflip from very far whenever they were at long range, flying into you. The backflip should be closer, with a startup animation and a cooldown.
- **Run-in (`ALTER_RUN_IN`):** from 2.2 to 3.2 m it runs straight at you with your run, for 24 ticks at your run speed (3.55 m/s, 1.42 m). This matches the run-up you need before your own flip kick (`RUN_KICK_AFTER`), and it is its tell. Then it always goes on into the flip.
- **Flip (`ALTER_RUN_KICK`):** no longer a move of its own from range. It comes only after the run-in, and carries it 0.55 as far as the clip does (at most about 1.9 m, before 3.4), never closer than `CHARGE_STOP`.
- **Cooldown:** a move's `again` is the ticks before it may start again. The run-in's is 300 (5 s), and an UberEgo's tempo makes it 4 s.
- The tests check that the flip is never an opener, that the run-in comes first and the flip at least 20 ticks later, and the cooldown between run-ins. AlterEgo's dodge is now checked directly (a jab begun close as it stands, over 20 seeds), since the fight's rhythm changed.

## D-335: one flip at a time, none as the round starts; AlterEgo's sounds vary (2026-12-19)
The director: all three enemies flipped at once as the round started. Also give the AlterEgo and UberEgo sounds the same speed and pitch variety as the other enemies (D-294).
- **Cause:** the lead-in before the flip had no blow, so `winding()` didn't count it, and it never held the turn (D-225).
- **Turn:** a lead-in move (no blows, a `then`) now holds the turn, so only `max_attackers` flips wind up at once.
- **Opening rest:** an AlterEgo's first flip can't start until 90 ticks into a fight (`ALTER_CROUCH_FIRST`).
- **Sounds:** AlterEgo's swing now goes through `_voice` too, its speed and pitch each varied up to 8 %, as its grunts already were.
  - A new Library field `voice` scales an enemy's sounds' speed and pitch. UberEgo's is 0.86, so it sounds lower than AlterEgo.
  - The lead-in is silent, as dodges are.

## D-336: the flip's startup is a held crouch, 0.1 to 0.3 s (2026-12-19)
The director: the backflip's startup should stop in its first frames, as the character starts to crouch, for 0.1 to 0.3 s, giving the player a window to react.
- **Crouch:** the run-in (D-334) is gone. `ALTER_CROUCH_1..3` play the flip clip into its crouch (the hips lowest 0.083 s in, 5 ticks), then hold it 6, 12 or 18 ticks, picked at random. The flip `ALTER_RUN_KICK` then goes on from that frame, its keys and blows 5 ticks earlier.
- **Range:** the crouch starts from 1.6 to 2.6 m, facing you. The 5 s cooldown (`again` 300) and the opening rest stay.
- Tests check the flip comes 10 to 23 ticks after the crouch starts, and never two winding up together.

## D-337: the flip floors you only when both its blows land (2026-12-19)
The director: the hero fell from only one hit of the backflip; she should fall only when both hits connect.
- An enemy counts its move's blows that land (`landed_n`). A blow of share 1.5 or more floors you (D-331) only if every earlier blow of the same move landed too; otherwise it is an ordinary stagger. A one-blow heavy move, such as the termininja's leap or AlterEgo's jumping kick, floors as before.
- Tests check the flip's second blow alone only staggers, and after the first it floors.

## D-338: the reload's magazine uses a bone her rig has (2026-12-19)
The director reported `ERROR: Index p_bone = -1 is out of bounds (bone_size = 51)`.
- **Cause:** during a reload the view put the magazine in her left palm at `LeftHandMiddle1`. Her 51-bone rig's fingers are index and thumb only, so the lookup gave -1 on every reload.
- **Fix:** the palm is taken from `LeftHandIndex1`.
- **Test:** every bone `actor_view.gd` asks her rig for by name must be in `kunoichi/torso.gltf`.

## D-339: up from the save chair you face away from it (2026-12-19)
The director: after using the save spot, the character should face away from the chair.
- **New action `turn_away`** (game and editor): the player turns her back to what the event is about.
- The relay chair's event uses it before the upload cinematic, so you turn while the screen is dimmed.
- A test checks you face directly away from the chair.

## D-340: one style reference painting per Act I room, for the director to paint the cameras from (2026-12-19)
The director asked for high-quality backdrops for every Act I room, consistent between cameras. Three ways were tried on `lz_medbay` in the local ComfyUI:
- **SDXL (RealVisXL) with depth and edge ControlNets** from the camera's depth image, then a FLUX.2 klein pass: the outlines matched the greybox closely (0.75 of its edges), but the look was weaker.
- **FLUX.2 klein image edit** from the greybox: it copied objects from the style reference into the room.
- **Qwen Image 2.1 image edit** from the greybox, with the director's `lz_office` painting as the style reference: the best look, but the camera and furniture drift.
The director chose the Qwen look and will paint each camera's backdrop from it with another tool. So each room gets one reference, not backdrops:
- `scripts/tools/room_reference.py` picks the camera that sees the most floor (from its depth image, 0.25 m cells) and repaints its lit greybox (D-307) with Qwen, prompted from the room's BACKDROP.md: the room, the camera's text and what it shows.
- **Tone (director):** "more cyberpunk and less Silent Hill. This is a scientific facility; whatever caused the current situation happened hours ago, not weeks ago." The first take, styled on the `lz_office` painting, was too dirty. Now there is no style picture: the prompt asks for a clean, high-tech facility (composite panels, brushed steel, resin floors, LED strips, status screens, cyan and magenta accents) abandoned in a hurry hours ago, and forbids rust, peeling paint, mould, heavy grime and debris. Each room keeps its own described light. The room texts' few long-decay phrases ("trays of rotten food", "abandoned for weeks") are softened in the prompt (`FRESH`); BACKDROP.md is unchanged. The director approved the tone on the kitchen and the cafeteria.
- **Bodies:** at cfg 1, Qwen's distilled setting, the negative prompt has no effect, and words like "body drawers" and "Tenant vats" invite bodies. So the prompt asks for empty floors, tables and beds, and `--fix="..." ROOM` edits a reference with an instruction ("remove X, change nothing else"), which is recorded in `reference.json`. It took the sheet-covered body off the morgue's table and the slumped figure off the tank hall's floor. The forms inside the tank hall's vats are the Tenant bodies the room is about, and they stay.
- The result is `assets/source/rooms/<room>/reference.png`, with its camera, seed and prompt in `reference.json`. It is source material, not a backdrop: the game never loads it, and no `cam_<id>_paint.png` was written.
- The four rooms the director painted (`lz_tank_room`, `lz_hall`, `lz_office`, `lz_decontamination`) have none.
- **Licence:** Qwen Image 2.1 is non-commercial. The references are working material for the director, never shipped.

## D-341: loose things have rigid bodies: weight, shape and material (2026-12-19; supersedes the motion of D-268, D-270 and D-271)
The director: dynamic things slid with no feel of weight, toppled or orbited in unrealistic ways when hit, and once toppled only slid. They should react by their weight (set in the editor), size, position, surroundings and the strength of the blow. The director chose: enemies, bullets, other loose things and your run and dodge all move them; a moving thing staggers enemies without harm; things tumble and hop but always rest on the floor; the editor sets a material and a shape.
- **Why the old motion felt wrong:** D-268 moved a point on the floor at a speed that friction wore off, D-271 added a turn about the vertical and a scripted 24-tick fall onto one side. Nothing joined them: the turn kept going about the thing's middle whatever it touched, a toppled thing could not turn over again, and weight only scaled speed.
- **A rigid body in the sim** (`game/rooms/dyn_body.gd`): position, turn, speed and spin in 3D, with the mass and the inertia of its shape. Gravity, the floor, friction and bounce act at the points that touch, so sliding, turning, tipping, tumbling, rocking and rolling all come from the same rules. It is our own code, pure and deterministic (D-005): two steps of its own per 60 Hz tick, six passes over its floor points, no engine physics and no randomness. A thing at rest sleeps and costs nothing; an awake one costs about 0.15 ms a tick.
- **Shape** (`shape`: box, cylinder or ball; absent = box; D-271's `round` still reads as a cylinder): its size is the model's (`foot`, `rise`). A cylinder's length runs along the axis whose other two sizes are most alike, so a barrel stands and a pipe lies. A box touches the floor with its corners, a cylinder with the lowest points of its rims, a ball with one point.
- **Material** (`material`: metal, plastic, wood, cardboard, rubber; absent = middling): its grip (0.4 to 0.9), its bounce (0.05 to 0.6), how fast its rolling wears off, and the pitch of its knocks.
- **Weight** (`weight`, as before) is its mass. A blow that would give something weightless 2.5 m/s (punch), 5 (kick) or 7 (heavy, counter) gives it that over 1 + weight / 15 kg, as a push at the point the blow lands: on the blow's line, at the blow's height (punch 1.15 m, kick 0.7 m, heavy 1.0 m) kept near the thing's middle, with a little of it upward. So off its middle it turns, above its middle it tips, and tall light things go over while squat or heavy ones slide or only rock.
- **What it meets:** the room's walls and props with its corners (then its inner pill, D-270, for what the corners miss), other loose things pill to pill with their weights, and the floor. It never rests on top of anything. Balanced on an edge with nothing to lean on, it is tipped the way its weight pulls.
- **What moves it besides your blows:**
  - Walking into it pushes it at your pace, slowed as before (1 / (1 + weight / 40 kg)); faster than 2 m/s (a run, a dodge) you ram it: it leaves 1.3 times faster and is met at 0.9 m, so a tall one goes over.
  - A bullet gives it 6 kg·m/s where it lands. One at least 0.85 m tall on the bullet's line stops the bullet short of an enemy; a lower one is hit only when the shot hits nothing else.
  - An enemy's blow knocks what is in its reach. An enemy walking into a thing pushes with at most 5 kg·m/s a tick (about 300 N: it cannot shift a heavy crate); one thrown back or charging hits it with its 70 kg; one that falls knocks away what it falls on.
- **What it does to bodies:** it bounces off you and standing enemies. Meeting an enemy at 0.8 m/s or more with 20 kg·m/s or more, it staggers it for 24 ticks and pushes it 0.25 m, with no damage. Meeting you so, it shoves you 4 to 20 cm.
- **Kept and shown:** `mesh_at` keeps its middle and its turn; an older save's entry stands the thing where it was. The view places the model from the body each frame; it gets its soft floor patch while upright and casts its own shadow otherwise.
- **Sounds:** a knock on the floor, a wall or another thing from 1.2 m/s, louder the faster, lower the heavier, pitched by material. They use the existing impact pools; recorded sounds per material are still to come.
- **Editor:** a dynamic mesh has Weight, Shape and Material. Turning Dynamic on, or "Fit its body to the model", measures the model and guesses the shape: an outline that is a circle from above or from a side makes a cylinder, from all three a ball. `kit.py` gives each drafted loose thing its shape and material; rooms already drafted keep `round` and no material until they are edited.
- **Known limits:** the body is the model's bounding shape, so a chair on its side rests on its box, not on its legs; things never stack; a thing placed above the floor keeps that height as its floor.
- **Tests:** tipping by height and weight, turning off the middle, rolling, knocking on, grip by material, bullets, the stagger, enemy blows, staying inside the room at any turn, the kept pose, an older save's entry, and the same blows giving the same end to the last digit. The editor's tests check that its shapes and materials are the game's.

## D-342: antialiasing is a setting (2026-12-19)
The director asked for antialiasing settings. Until now the room view had a fixed 4× MSAA (D-014). The settings menu now has an ANTIALIASING row, under the clothes reflection, with seven modes: Off, FXAA, SMAA, MSAA 2×, MSAA 4×, MSAA 8×, and MSAA 4× + SMAA.
- **Default:** MSAA 4×, the look as made. The choice is kept in `user://settings.cfg` by name (`aa = "msaa4"`), so the menu can be reordered later.
- **What each does:** MSAA smooths the edges of the 3D models: characters, enemies, items and the live room parts. FXAA and SMAA pass over the whole picture after it is drawn. They also catch the shimmer on shiny armour, but soften the painted backdrop a little; the change is small (a mean difference of 0.6 levels out of 255 in the hall).
- **Where:** the room view, the street slice, and the full-screen door scene take the setting. The reflection views (D-105) take its MSAA up to 2× and no screen-space pass, because it would smear their clear edges over the room. The small inset views (the pickup window, the terminal's portrait, the blueprint) keep 4× MSAA: they are cheap. `--gr-pixel` still turns antialiasing off.
- **Live:** a change in the menu reaches the room's views at once (`Settings.graphics_changed`), behind the dimmed menu.
- **TAA is not offered.** With fixed cameras over a painted, still backdrop, it would blur moving characters against the backdrop and gives little over MSAA + SMAA.
- `--gr-aa=<mode>` (off, fxaa, smaa, msaa2, msaa4, msaa8, msaa4_smaa) picks one for a dev or screenshot run, which never reads the file (D-009).

## D-343: a loose box lies on its model's own outline (2026-12-19; refines D-341)
The director kicked the bloodied desk chair in the tank room and it came to rest upside down on the tip of its backrest, the rest of it in the air. Its body was the box around the model (D-341), so it lay on the box's top.
- **The outline:** a body of shape `box` now touches the floor, walls and props with points of its model: the ones that reach furthest in each of 124 directions, about 12 to 65 a model. Fallen over, a chair lies on its back and its arms, or on its side on its base and its backrest.
- **Where it comes from:** `game/rooms/model_shape.gd` reads the points from the model's file the first time a room needs them and keeps them. The same file gives the same points, so the simulation stays deterministic (D-005). Nothing is stored in the room's spec, and no room needs to be edited.
- **Size and middle:** with an outline, the body's size and middle are the outline's, so a model whose origin is off its middle still turns about its middle. `foot` and `rise` are used when the model can't be read, and for cylinders and balls, which keep their exact round shapes.
- **Unchanged:** its weight is spread as a box of that size, and its core against other bodies and characters is still the pill inside it.

## D-345: a loose box's weight is where its model's is (2026-12-19; refines D-343)
The director asked for better than "all the weight is even" without a new editor control or a heavier simulation.
- **Its middle:** a body of shape `box` turns about the middle of its model's surface (each face by its area), not the middle of the box around it. Models are shells, and so are most loose things, so more surface is more weight. Measured: the IV stand's is 0.64 m up its 1.85 m, the bucket's a third of the way up, the tank room chair's a little low and towards its back, a crate's dead centre.
- **Nothing to set:** `game/rooms/model_shape.gd` works it out with the outline, once a model. No spec field, no editor control.
- **Its size** for its weight's spread and for its core against bodies and characters is what reaches furthest from that middle, so it is a little generous on the lighter side.
- **Not done:** a per-item override (a point dragged in the editor). The surface is wrong for a thing that is solid in one part and hollow in another; add the override if one turns up.

## D-346: the D-pad holds item shortcuts, not walking (2026-12-19)
The director asked for the D-pad to be used for inventory items instead of movement: up, left and right set in the inventory screen, and down kept for something later.
- **Input:** the D-pad is four buttons of its own (`Buttons.QUICK_U/D/L/R`). It no longer sets the direction bits, so only the left stick walks. On the keyboard, 1, 2, 3 and 4 are left, up, right and down.
- **Menus keep the D-pad.** Every menu and window reads it as directions (`Buttons.menu_dirs`, `PlayerInput.menu_mask`): the title, the settings menu, the pickup window, the keypad, the programs, cinematics, and the terminal's notes and map tabs. The inventory tab is the exception: there the stick and the keyboard's arrows move the cursor, and the D-pad sets shortcuts.
- **Setting one:** in the inventory, D-pad up, left or right puts the item under the cursor on that direction. Pressing it on a direction the item is already on takes it off. An item sits on one direction at most. Down sets nothing. A cell whose item is on a shortcut shows a small D-pad badge with that arm filled. "SET SHORTCUT" with the D-pad glyph sits at the right of the belt's heading.
- **Using one in the room:** a weapon in its slot goes in hand, or away if it is in hand (a raised gun is lowered). A healing item is used, as from the inventory, unless life is full. Anything else does what the events "the player uses the item" say, or "can't be used here". The room does not wait. It works when the terminal could open (no move under way), not while staggered or floored.
- **Kept:** a shortcut is an item kind, so it stays set when the item runs out, shows dimmed with x0, and works again when one is picked up. The shortcuts are saved and kept for F10 (`quick` in `KEPT`).
- **HUD:** a new plate at the bottom left (`game/view/quick_panel.gd`), in the weapon panel's style (D-155): the same holographic plate, at the same half size and distance from the corner. It holds a cross of four cells, each item a blueprint drawing; belt items show their count, and the weapon in hand fills its cell faintly. Down's cell stays empty. A cell lights up when pressed, and a line over the plate says what happened ("Automatic Handgun put away.", "No BLOOD/EX Injector left."). The plate shows while any shortcut is set, and for a moment after an empty one is pressed. It hides with the terminal open, in a cinematic, and after death.
- **Dev:** `--press=quick_u` and so on press them.

## D-347: the glitched program waits for The One (2026-12-19)
The director: show the glitched VR training only to players who have beaten The One.
- **Data, not code (D-152):** a Library program may name another in `after`. It is offered only once that program has been beaten. The glitched program has `after: "the_one"`. The editor's program panel has an "Offered" choice: from the start, or after another program is beaten.
- **Beaten** means its first wave cleared: every enemy of the wave down, as the "wave clear" banner shows. The sim notes it in `beaten`, which is kept in the save with the progress that lasts (`SAVED`), not reset by F10. A new game starts with nothing beaten.
- The menu shows the offered programs in the Library's order, so after The One is beaten the glitched program appears right after it. Change difficulty between waves shows the same list.
- **Dev:** `--gr-beaten=the_one` starts with those programs already beaten, to test the glitched program at once.

## D-348: AlterEgo flips often, not every time it can; no stun lock (2026-12-19)
The director: Ego enemies still flip every time they can, which should be something they do often but not constantly. And you got stun-locked between three enemies and a wall, without a chance to dash away.
- **Flip chance:** when an AlterEgo or UberEgo could crouch for its flip (D-336: 1.6 to 2.6 m, its turn, past its rest), it does so 4 times in 10 (`ALTER_FLIP_CHANCE`). Otherwise it comes in close for its jab and kick strings. The flip is then not considered again for 45 to 120 ticks (`ALTER_FLIP_PASS`). Over 100 seeds, 46 open with the flip and 54 come in. Once close, it flips again only when you back off into its range, and then by the same chance. A counter (`hit_back`) is unchanged.
- **Chain cap:** at most 3 blows (`HURT_CHAIN`) chain into one stagger, each restarting it as before. Any further blow before the stagger ends lands on nothing: no damage, no stagger, and the enemy hears a miss.
- **Guard:** for 30 ticks (`HURT_GUARD`, 0.5 s) after a stagger ends, or after getting up from the floor (D-331), no blow lands. Your own attack or a shot ends it at once, so it is for getting away, not for free hits. Dodges keep it.
- **Dodge kept through the stagger:** a dodge pressed at any point in a stagger is kept to its end (before, only in its last 10 ticks) and goes on the first free tick.
- A single enemy's own string still lands in full: its blows come inside the stagger, under the cap. The guard and the cap are there for several enemies taking turns.
- **Not done:** the guard has no look of its own. A brief flicker could show it, if wanted.
- Tests: three blows chain and a fourth lands on nothing; the guard after a stagger and after getting up; blows land again after it; a dodge pressed early in a stagger goes as it ends; your attack ends the guard; over 30 seeds the flip comes sometimes, and a close approach otherwise. The test for two blows from DANGER now clears the stagger between its blows, which are meant as separate hits.

## D-349: L2 blocks; a bar breaks it (2026-12-19)
The director: add L2 to block. The pose is a static, fists-up position (the fighting idle has it). A hit pushes the character back a bit, and damage is reduced by 75%. What can be blocked is limited, like a stun bar in a fighting game: 3 to 4 hits break the block (hit animation), and so do 2 strong impacts.
- **Input:** a new button, `Buttons.BLOCK`: L2 (the left trigger, read as an axis past the dead zone) or F on the keyboard. The button hints know it (L2, LT, F).
- **Holding it:** you block when you are free to: armoured, not in a move, dodge, stagger or fall, not aiming or reloading. You stand your ground; the stick turns you on the spot (0.12 rad a tick) and never walks you. Nothing else is pressed while you block. A dodge with a direction breaks off the block and goes.
- **Pose:** `combat_idle`, the fight stance with the fists by the face, blended in over 0.08 s and then held still. A blocked blow jolts the body a little. (Held at speed 0 from its first frame, the blend never ran, because a blend runs at the player's speed.)
- **A blocked blow** (from up to 90 degrees either side of ahead; one from behind lands as usual): 25% of its damage (`BLOCK_CUT`), never the last life point, and it doesn't count toward the two blows from DANGER (D-244). It shoves you back 0.18 m and holds 4 ticks of hit-stop on both. You don't stagger. It plays a dull, low knock and a small shake.
- **The bar** (`BLOCK_BAR` 4): each blocked blow adds `max(1, 1 + 2 × (share − 1))`. An ordinary blow (share 1 or less) adds 1, so the 4th breaks it. The zombie's 1.2 swipe adds 1.4, so the 3rd breaks it. A blow heavy enough to floor you (share 1.5) adds 2, so the 2nd breaks it. The bar drains a point every 45 ticks, starting 60 ticks after the last blocked blow.
- **Breaking:** the blow that fills the bar still takes only 25%, but staggers you as any other blow (the hit reaction, the D-348 chain and guard after it). A floor-level blow that breaks the block staggers rather than floors. The bar empties, with a sharper crack over the hit sound.
- **Not done:** the bar has no display. Its sound and the stagger tell you, for now.
- Tests: holding still with the stick held; a quarter of the damage and the shove, no stagger; a blow from behind lands; three ordinary blows held and the fourth breaks and staggers; two heavy blows break it without a fall; the bar drains; never the last point; a dodge breaks off.

## D-350: the block bar stays hidden (2026-12-19)
The director: no bar. D-349's block bar gets no display, now or later. You learn its state from the knock of each blocked blow and the crack and stagger when it breaks. This supersedes the "for now" in D-349.

## D-351: a new pad layout, and the player can change it (2026-12-19)
The director first asked for evade on R2, then for this: L1 blocks, R1 evades, L2 aims, R2 runs. And a settings option to change the buttons. It shows a picture of the current layout and a list of the actions with their buttons. Press X (Cross) on one, then the new button. If that button was already used by another action, the two swap.
- **Own bits.** Evade (the dodge, D-159) was the menus' CANCEL bit, and aim was L1's tab bit (TAB_L). Each now has its own bit: `Buttons.EVADE` and `Buttons.AIM`. Circle no longer dodges and the tab bit no longer aims. L1 / R1 still switch a menu's tabs, whatever else they do. The menus read their own bits, and the rooms ignore those bits.
- **Defaults:** Cross interacts/confirms, Square punches, Triangle kicks (reloads while aiming), Circle goes back in menus, R2 runs, L2 aims, L1 blocks (D-349 had L2), R1 evades. These eight are the player's to move (`PlayerInput.pad`, `BINDABLE`). The D-pad (shortcuts, D-346), Options (inventory), Share/Back (settings) and the sticks are fixed, so a menu can always be left.
- **Choosable controls:** face buttons, shoulders, triggers, stick clicks, the extra button and the back paddles. Not the D-pad, START, BACK, the guide or the touchpad. A trigger counts once past the dead zone, and only after it has been seen at rest. A pad that reports a trigger fully pulled before it is touched (seen on the director's DualSense, axis 5) then can't hold a button down.
- **Binding:** `bind(action, control)` swaps, so every action keeps one button and no button does two. The layout is saved in `user://settings.cfg` (`pad`). A saved layout that is incomplete, or has a button twice or an unchoosable one, falls back to the defaults. Dev and test runs use the defaults, and `--press` holds logical buttons, unaffected by the layout.
- **The page:** Settings > BUTTONS (`game/view/buttons_page.gd`). On the left, the pad drawn in the terminal's lines, with each button's glyph where it sits and a label beside it saying what it does now. The fixed ones say SHORTCUTS / SETTINGS / INVENTORY, the sticks MOVE / NEXT TARGET, and an unused button shows a dash. On the right, the list of actions with their glyphs, and RESET TO DEFAULTS. The selected action lights its button in the drawing. Cross on an action waits for the new button, with the old glyph pulsing. BACK (Esc / the pad's Back) keeps the old one. The line under it says what was set or swapped. With no pad connected it says so and doesn't wait. The glyphs follow the pad in use (PlayStation shapes, Xbox letters).
- **Hints:** button hints and `{action}` texts name the button an action is on now (`ButtonHints.name_of`). The handgun's description says `{aim}`.
- **Keyboard:** unchanged and fixed for now (Q aims, F blocks, Backspace/B evades, Shift runs); only the pad is remapped.
- Tests: the defaults; a swap; a move to a free button; no button twice; a saved layout back; broken layouts refused; the aim bit aims and the tab bit doesn't; circle doesn't dodge.

## D-352: the BUTTONS page is called CONTROLS (2026-12-19)
The director: rename buttons to controls. D-351's settings row and page are now CONTROLS. The dimmed modern/tank row (D-154, D-279), which was CONTROLS, is now MOVEMENT, so two rows don't share a name. Only the shown names change: the keys (`SET_BUTTONS`, `SET_CONTROLS`, `BTN_TITLE`) and `buttons_page.gd` keep theirs.

## D-353: a found item goes on a free shortcut by itself (2026-12-19)
The director: when you pick up an item that can go in the shortcuts and a slot is free, assign it automatically, in L U R order.
- **Which items:** the types that do something from a shortcut (D-346): weapons (`ranged`, `melee`) and single-use items (the injector). A key would only fill a slot, since doors take keys on their own, so keys are left off (`RoomSim.QUICK_AUTO`).
- **When:** in `_give`, so a pickup and an event's give both count. It applies only to an item kind she didn't carry before, which actually went into her inventory. One she already had is left as it is, so a shortcut the player cleared isn't filled again by the next one found. One already on a shortcut stays there, as an injector used up and then found again.
- **Where:** the first free of left, up, right. With none free, nothing changes. Down stays kept for later.
- **Shown:** the shortcut plate says "<item> set to (←)" at that direction, as when set by hand. There is no beep, since the pickup has its own sound.
- Tests: the first goes left and says so; another of it changes nothing; a key goes nowhere; the next goes up; a cleared one is not put back; the first free is taken; with none free nothing changes.

## D-354: the testers' zip is named with its build time (2026-12-19)
The director: add a timestamp to the zip filenames. `scripts\build_pc.ps1` now writes `builds\GhostRelay-windows-<yyyyMMdd-HHmm>.zip` (local time) instead of overwriting `builds\GhostRelay-windows.zip` (D-170). Earlier zips stay, so builds can be told apart and kept; `builds\` is not in git, and old ones are deleted by hand.

## D-355: tank controls are removed (2026-12-19)
The director: tank controls are a no go in this type of combat; remove them completely. Supersedes D-154's tank controls, D-161's and D-162's turning on the spot, D-209's question on the title and D-279.
- **Gone:** `RoomSim.tank` and its turning and walking, `Settings.tank` and `TANK_OFFERED`, the title's "How do you want to move?" step, the settings menu's MOVEMENT row, `--gr-tank`, their strings and tests.
- **The turn-on-the-spot clips** go too: `turn_left/right(_hurt)` leave `fighter.glb`, `bare.glb` and `bare_root.json` are deleted with their four source clips. `make_anims.py` keeps its "turn" option, unused.
- **Kept:** `walk_back` and `walk_back_hurt`, which backing away from an opponent still plays (D-159).
- The title is now the logo, then loading. The settings menu has eight rows.
- Tests that used tank input to strike or dodge "the way she faces" now use the stick in the camera's directions.

## D-356: across a camera cut the old directions hold until the stick is let go (2026-12-19)
The director: the direction handling at camera cuts had been patched until it was worse. Asked which rule to use, they chose the simplest. Supersedes D-074 and D-099.
- **The rule:** a push of the stick takes the directions of the camera on screen and keeps them for as long as the stick stays pushed, however it is turned and across any number of cuts. Only letting go ends it; the next push takes the camera then on screen.
- **Gone:** the 60 degree flick that handed over mid-hold (`HOLD_DEG`, `HOLD_TICKS`, the recent angles) and the 12 degrees a tick turn into the new directions (`ease`, `EASE_COS`, `EASE_SIN`). Both changed what the stick meant while it was held, which was the unpredictable part.
- **The catch, accepted (as in D-099):** under a camera facing nearly the other way, steering is mirrored on screen until the stick is let go.
- Unchanged: the cut cooldown (D-084), the combat hold and margin (D-224), combat cameras (D-239), the editor's harsh-cut warning.
- `--gr-input` shows the camera whose directions the stick follows, and "squared up" while you face an opponent (D-357).

## D-357: you square up to an opponent only in an exchange (2026-12-19)
The director named the automatic facing of near enemies as one of the things that felt wrong, and chose this. Supersedes D-220's automatic facing; D-236's switching and D-247's sidesteps now apply only while squared up.
- **Free by default:** you face where you walk and walk at your pace, also next to an enemy. Strikes still aim themselves (D-051, D-217).
- **An exchange** starts when you land a blow, take or block one, parry, kip up into enemies, or evade with a hunting enemy within 2.5 m. For `ENGAGE_TICKS` 90 after the last of those (counted while you are free to move) you are squared up as before: you face the opponent, the stick sidesteps and backs off, the fighting stance plays, and the hold reaches 3.3 m.
- **Running ends it at once.**
- **Evades** with a hunting enemy within 2.5 m are still judged from that enemy, so a long-held direction sidesteps it (D-220's reason), unless you are running.
- The Combat panel has it as "Squared up after an exchange"; 0 never squares up.

## D-358: the counter goes for the enemy you dodged (2026-12-19)
The director: after a perfect dodge the kick sometimes tracks a different enemy and feels janky. Cause: a strike with the stick held dropped the remembered opponent and aimed where the stick pointed, and after a dodge the stick is usually still held in the dodge's direction.
- The sim remembers whose blow you slipped (`slip_index`, `slip_tick`), also on a parry.
- A counter or drop kick turns you to that enemy and aims at it, while it is on its feet. The direction held since before the dodge is ignored. A new push of the stick after the dodge began aims the strike as usual, so another enemy can still be chosen on purpose.

## D-359: the gun's lock moves on when its target dies (2026-12-19)
The director: when you shoot an enemy dead, move the lock to an enemy near the killed one. Supersedes D-172's "no new lock by itself".
- When the locked enemy is dead, the lock goes to the enemy in your sight nearest to it, one on its feet before one on the floor, at any distance. With none, there is no lock and you aim on as you faced.
- A target that is only knocked down keeps the lock, as before (D-265).

## D-360: the parry (2026-12-19)
The director asked for a perfect block, and chose: stagger and counter, no slow motion, so it stays distinct from the perfect evade.
- **Input:** BLOCK pressed no more than `PARRY_WINDOW` 10 ticks before a blow from in front lands. The press is kept 6 ticks until you are free to block. A new window opens `PARRY_COOL` 30 ticks after the last at the soonest, so tapping the button does not parry everything.
- **Effect:** no damage, nothing on the block's bar, 8 ticks of hit-stop, the attacker staggers 70 ticks and is shoved 0.5 m, unhurt. Your next strike within the counter window is a counter (D-233) at that enemy (D-358). A heavy blow that would floor you is parried the same.
- **A strike pressed with the fists up** now lowers them and goes at once (before, nothing was pressed while blocking), so parry into counter needs no release.
- Sound: two of the hit sounds pitched up, and a small shake. A sound of its own is the director's to supply.
- The Combat panel has the window; 0 switches the parry off.

## D-361: the run stop is short and can be left at once (2026-12-19)
The director named the run stop as feeling heavy, and chose this. Changes D-247's run stop.
- The clip plays at 1.8 times its pace (`STOP_RATE`): 30 ticks instead of 54, carrying you 0.46 m instead of 0.76 (`STOP_SCALE` 0.6).
- The stick takes you out of it from the first tick (`STOP_LOCK` is gone), as do a strike, an evade, the gun, and now the block.

## D-362: the kip up (2026-12-19)
The director supplied Mixamo's "Kip Up": from the floor to your feet with a kick, as in martial arts films, by tapping kick when you fall; minor damage to all enemies in range, all round, and they stagger back. Asked how the input should work, they chose one press any time during the fall.
- **Input:** kick pressed while you fall or lie (D-331), also during the blow's hit-stop, is kept. From tick `KIP_FROM` 54 of the fall, when your body is on the floor, you kip up. Pressed once you are already rising, it does nothing.
- **The clip:** `kip_up`, the mocap at 1.8 times its pace, 68 ticks. At tick 32 the legs whip round: every enemy on its feet within 1.6 m, any direction, with a clear line, takes 1 life, staggers 50 ticks and is shoved 1 m, with 6 ticks of hit-stop. It counts as an exchange (D-357).
- **Safe:** nothing lands on you during it, and you are guarded for a moment after, as after a fall (D-348). From tick 54 a button or the stick ends it.
- With it you are up about a second sooner than the 2.9 s of lying and rising.

## D-363: the roll forward (2026-12-19)
The director asked whether evading while running is a good idea, and supplied Mixamo's "Quick Roll To Run" for it. Supersedes "there is no forward dodge" (D-159, D-220).
- Evade with the stick the way you face, or ahead of the opponent you are dodging, is the roll, where the stick points: clip `roll` at 1.6 times its pace, 53 ticks. Half of its 5.4 m of travel goes to the game (`ROLL_SCALE`): 2.7 m, about your running pace.
- It works from standing, a walk or a run. While you run, evades are judged from your own heading, not from a near enemy.
- You come out of it at a run's pace: with the stick held you go straight on (running if RUN is held), and the run-up for the running kick is kept. With the stick let go, the run stop plays.
- No invulnerability beyond the perfect dodge's rule (D-233), which applies to it too.

## D-364: with the gun up and a target, the stick walks you any way (2026-12-19)
The director named aiming movement as feeling wrong, and chose free movement while locked on.
- Locked on a target, the stick walks you in its direction, still facing the target: forward at the gun walk's pace, back at the backward walk's, sideways at 0.75 m/s (`aim_move` 2 and -2).
- With no target nothing changes (director): the stick turns you, and held the way you face it walks you forward.
- **Sideways has no clip.** The view builds `gun_left` and `gun_right` when the moves load: the sidestep's hips and legs under the aiming pose's body, arms and head, in step with your travel. A real clip from the director can replace it.

## D-365: the hand sits higher on the gun; a close-up tool (2026-12-19)
The director asked to refine the hands on the gun: the right hand round the grip, the trigger finger, the left support hand.
- **The gun** is 1.6 cm lower in the right hand (`GUN_AT` up -0.052), so the hand is high on the grip, under the slide.
- **The left hand's fingers** curl further (82, 88, 55 degrees), wrapping the front of the grip over the right hand's fingers.
- **Not done, the trigger finger:** the rig has one finger chain a hand (Index1 to Index3) that all four fingers follow, plus the thumb. The index cannot lie on the trigger while the others hold the grip until the model's fingers are rigged apart.
- **Not done, the left hand's place:** it stays where the aiming clip puts it. Moving it onto the grip needs arm IK.
- `tools/closeup.gd` renders your character from hand distance (right, left, top, under, front, back) or whole (wide), after holding given buttons for a number of ticks; `--floor` knocks you down first. It was used for these and for checking the kip up and the gun sidestep.

## D-366: an evade is judged from an enemy near or swinging at you (2026-12-19)
The director, on trying D-357: evading an incoming attack is extremely difficult. Approaching an enemy, not squared up, a sideways push turns you, so a sideways evade almost never comes out. Either lock on when close, or make the evade work while turning.
- **Cause:** once the stick had been held more than 14 ticks you had turned to it, so the evade was the roll forward (D-363), unless the enemy was already hunting you, within 2.5 m, and you were not running.
- **The evade works while turning (the director's second option, which keeps D-357's free movement):** an evade is judged from the nearest enemy on its feet in sight within `EVADE_RANGE` 4 m, hunting or not. At a run it is still judged from your own heading, so the roll forward stays, except when an enemy is in the wind-up of a blow turned your way within 4 m: then it is judged from that one, run or not.
- **A swing at you is an exchange:** an enemy within 4 m starting a blow your way squares you up to it (unless you run), so the stick sidesteps while the blow comes.
- Toward the enemy within 35 degrees is still the roll, the way the stick points.
- Tests: a sidestep after a long hold with an enemy 3 m off; the roll with none near; squared up by a swing; not at a run, but the evade at a run goes sideways.

## D-367: a parry slows time and throws sparks (2026-12-19)
The director: there is no indication of a perfect block; slow the game for 0.5 s and use spark particles where the impact happened. Supersedes "no slow motion" in D-360.
- **Time** slows to 30 % for half a second (`SLOW_PARRY`), as on the fight's last blow. No focus: that stays the perfect evade's.
- **Sparks:** `MuzzleFlash.clash`, where the blow meets your guard (0.4 of the way to the attacker, at forearm height): 48 thin white-hot streaks thrown up and out to both sides and back at the attacker, falling and cooling to orange, with a moment of warm light on the characters. The same look as the gunshot's burning powder (D-315), no placeholder squares.
- The sim's `parry` event carries the attacker's position for it.

## D-368: both hands are set against the gun (2026-12-19)
The director: the gun hold still does not look right, with a picture of a correct two-handed grip. D-365's small moves were not enough: the hands were wherever the aiming clip left them, and the gun sat ahead of them. Supersedes D-365's placement and its "needs arm IK".
- **`GunGrip` now places the hands from the gun** (its frame is passed in each frame: yaw, the aim's pitch, the recoil). The right hand is turned to the grip: palm on its right side, fingers round its front under the trigger guard, 16 degrees inward and 14 down. The left wrist is brought to 6 cm left of the right one, the left arm bent to reach it (shoulder and elbow, the elbow down and out), and the left hand turned 24 degrees inward and 38 down, so its fingers wrap over the right hand's.
- **The gun** is placed from the right wrist in its own frame (`GUN_AT`), 7 cm below and 7.5 cm ahead: the hand is high on the grip, under the slide's rear.
- **Fingers:** the right hand's curl further (62, 92, 80 degrees) so the tips hug the grip; both thumbs lie forward along the frame.
- **The same in every clip:** standing, walking, backing, the sidestep and aiming down hold it alike, since nothing depends on the clip's hand pose any more. `AimPitch` now runs before it.
- **Still not done, the trigger finger:** the model has one finger chain a hand, so the index curls with the others, on the trigger. Indexed straight along the frame needs the fingers rigged apart in the model.
- Set on `tools/closeup.gd` renders at hand distance and at the game's.

## D-369: training cameras can stand outside a corner (2026-12-19)
The director moved the training room's cameras (a raised and turned to the room's centre, b and d lowered, d outside the corner of the +x and -z walls) and asked for the backdrops again.
- **`training_grid.mjs`** assumed each camera stood beyond one side. A wall the camera stands beyond is now cut away for any ray (a hit behind the eye counts as no hit), the end wall stops at the corners, and the floor past a second open side gets the same lip, hazard ticks and dark apron as the first. A ray that meets nothing is the dark void at the far depth, and depth is capped at `depth_far`.
- Cameras a to c paint exactly as before the change. All four paintings and depths, and `env.png`, are regenerated, and the grid lines up under the fighters in each camera.

## D-369: the hand changes are reverted (2026-12-19)
The director: revert all the hand changes. D-365's and D-368's changes to the hands on the gun are undone: `game/view/gun_grip.gd` and the gun's placement in `game/view/actor_view.gd` are as they were before D-365 (the hands as the aiming clip has them, rolled and curled; the gun at `GRIP` of the way to the first knuckle plus `GUN_AT` (0, -0.036, 0.024); `AimPitch` after the grip). `tools/closeup.gd` stays as a tool.

## D-370: Independent glove fingers (2026-12-19)

The director requested a Blender rig fix after D-369. When splitting kunoichi_rigged.glb, finger_rig.py adds three deform bones each for Pointer, Middle, Ring and Pinky on both hands. The old Index chain stays as the palm reference for the pistol and magazine. The original thumb chains remain. The blue and uber variants share the regenerated buffers and must match the new joint order.

GunGrip orients both wrists in the aim frame before ReloadReach and AimPitch. The pointer curls separately on recoil and the support fingers relax during reload. Wrist positions still come from the clips. This affects the armored model only and leaves combat timing unchanged.

## D-371: The pistol pose follows both arms (2026-12-19)

The director marked the almost straight arm and sharply bent wrist in the side view. Supersedes D-370's wrist placement. AimPitch runs first, then GunGrip sets the wrists and fingers in the pitched pistol frame. ReloadReach solves both arms with elbow bend, limiting the right shoulder-to-wrist reach to 397 mm and pulling back on recoil. The gun and spare magazine use fixed wrist attachments. The support hand follows the pistol, releases to the waist, guides the spare into the well on RELOAD_SEAT, then returns to the grip. The spare is scaled and turned to fit the well. Simulation and combat timing are unchanged.

## D-372: Finger contact and magazine insertion (2026-12-19)

Keep the D-371 arm reach and right wrist. The support fingers wrap over the gripping fingers with a shallower curl, then take a separate pose around the narrower magazine. During insertion, ReloadReach.magazine_offset moves the spare relative to the opening hand so the fingers stay below the well. Both the prop and the arm solver use that offset. RELOAD_SEAT still controls the end of insertion.

## D-373: A second ranged slot and separate slug reserve (2026-12-19)

The director requested the supplied shotgun and slugs. The previously unused utility card now holds the shotgun. Older saves start with that slot empty. The Library's optional `ammo_family` value `slug` selects this slot on a ranged weapon and loose slugs on ammunition. Existing items default to handgun magazines. The starting room desk holds both pickups, appended after the handgun to preserve saved pickup indexes.

Initial tuning for playtesting is six loaded, six per pickup, 8 damage to the first body hit and 48 ticks per shot. Special tops up the tube. Each 36-tick cycle transfers one slug at tick 28, so an interruption preserves seated rounds. Attack cancels when a round is available. Saves, shortcuts, training and death keep the two ammo supplies separate.

## D-374: Shotgun stance and shell handling (2026-12-19)

Bake the director's Lite Rifle Pack aiming pose separately with `make_anims.py` and `--only=shotgun_aim` to `assets/models/anims/shotgun.glb`. The pack supplies runs. At the existing aimed movement speeds, use the four slower leg tracks under the rifle pose. The right shoulder anchors the stock. Arm and wrist modifiers handle kick, the support hand's cycling gesture and loading from the waist. The supplied model has a fixed fore-end. The shot temporarily uses the handgun recording pitched down while the director sources sounds.

## D-375: Separate VR shortcuts and dim unequipped weapons (2026-12-19)

The director reported that campaign weapons stayed on the D-pad in VR. Each program now starts with empty shortcuts alongside its empty inventory. Pickups and manual assignments carry through waves of that program. Starting another program clears them. Leaving VR restores the exact campaign layout.

The equipped weapon stays bright. Other carried weapons show at 45% opacity and unavailable items at 22%. Available consumables stay bright. The blueprint shader carries the HUD opacity through to its outline and glow.

## D-376: Weapon slot names and order (2026-12-19)

The director requested Sidearm, Long Range and Melee from left to right. The terminal reads labels and contents in the same slot order. The handgun uses Sidearm and the shotgun uses Long Range. Existing save keys and D-pad assignments stay unchanged.

## D-377: Shotgun audio and VR pickups (2026-12-19)

The director supplied three shotgun recordings and requested the weapon in VR. The blast replaces the temporary pitched handgun sound in D-374. The two-part pump starts 14 ticks after firing with the shotgun equipped. Each seated shell plays one loading click. Empty-fire and casing impacts still use the shared recordings.

All four VR programs place a loaded shotgun and one six-slug pickup behind the practice spawn. Each program lists them in the Library. Existing wave rules replenish spare ammunition and keep collected weapons and shortcuts.

## D-378: Moving shotgun fore-end (2026-12-19)

Supersedes D-374's fixed fore-end. Blender separates the painted slide from the director's original mesh and fills in the barrel and magazine tube beneath it. The game loads one GLB. The ForeEnd node and support wrist share a 66 mm stroke driven by the existing 48-tick firing cycle. It reaches the rear at tick 20, returns by tick 32 and stays forward during a dry fire. Pickup and inventory views use the assembled resting pose.

## D-379: Comic shadow strokes and panel outlines (2026-12-19)

The cinematic ink pass keeps D-228's solid blacks and pale paper. Tapered diagonal strokes shade the transition out of black. A higher edge threshold on bright surfaces suppresses stray marks on floors and walls. A thin dark outline fades in inside the paper border with the ink. Panel crops, video framing, timing and overlay text stay as authored. The editor preview remains an approximation.

## D-380: Point-blank slugs throw enemies off their feet (2026-12-19)

The director requested an exaggerated flight on every point-blank shotgun hit, including survivors. Initial tuning uses 1.8 m between the player and the standing enemy struck. Reuse the kick knockdown and its recovery rules, with 3.4 m of extra travel and a 0.72 m arc over the fall clip. Sweep the path against floor and obstacle edges, allowing room for the fallen body. The last tick cues the impact sound and camera shake. Ground shots keep their existing rules.

## D-381: Continuous comic panel edges (2026-12-19)

The director flagged broken lines in the tank panel. The frame now draws its paper edge and inner rule together with antialiased coverage. The ink pass uses a directional brightness gradient to retain weaker edges along contours while suppressing isolated light-surface noise.

## D-382: Character outlines in cinematic ink (2026-12-19)

Keep the existing live shader workflow. Where exposure washes out the boundary between the character and the tank, use the original warm-to-cool colour change to reinforce the cooler side of the silhouette. This preserves the source pose and keeps the lighter interior clear.

## D-383: Tank room desk chair (2026-12-19)

The desk chair should slide when walked into and can topple on a running impact. Set this instance to 40 kg with the lower grip of the metal preset. Increasing weight alone still let a sustained diagonal push tip it over.

## D-384: Act I room layout and sightlines (2026-12-19)

The director asked for clearer routes and camera coverage throughout the Lazaret. Keep the four painted rooms registered to their original cameras and depth maps. Adjust their cut boundaries and place live storage props in the blind corners of the hall and tank room. The other rooms use revised fixed shots with matching lit renders, depth, glass where needed and environment maps. The B3 east fight shot covers the security encounter locally. Dorm exploration covers the whole floor independently of combat.

Keep the door graph, locks and puzzles intact. Move obstructing furniture off entrances, give the player space to pass between beds and tables, and put the lift doors and key switch at the working threshold. The saved editor specs and each room's BACKDROP.md describe these layouts. Check sightlines against rendered depth as well as the frame, since an in-frame player can still be hidden by foreground geometry.

## D-385: Backdrop painting golden rule (2026-12-19)

The director requires exact 1920 × 1080 registration to the greybox and depth, with consistent materials and lighting across every camera in a room. Follow [the painting guide](BACKDROP_PAINTING.md) even where an older brief conflicts. Flag ambiguous shapes and keep all characters and bodies out of the paint.

## D-386: Cafeteria backdrop trial (2026-12-19)

Generate shared surface textures and render the three cafeteria views from one Blender scene using the saved room geometry and camera settings. The solid table silhouettes take priority over the open legs in the style reference. Keep the existing depth maps. The director has yet to review this pass.

## D-387: Table legs in fixed views (2026-12-19)

The director clarified D-385 and D-386. Tables can show legs and space beneath them provided the original footprint remains impassable and no camera can see through to playable space behind them. The cafeteria uses recessed panels with corner returns to close diagonal sightlines. Keep collision and the original depth maps unchanged.

## D-388: Room references establish the setting (2026-12-19)

The director allows original art direction within each room. Consult `assets/source/rooms/<room>/reference.png` for context. Keep the greybox and depth constraints in D-385 and D-387. The cafeteria uses cold panel lighting, automated meal service and a warm pool of light over the noticeboard.

## D-389: Hall service entrance (2026-12-19)

Camera b sees only the base of the service door. Camera e covers the approach and return spawn on the east side of the bend. Paint the door flush with the wall at the existing trigger. Retain the historical door ID `to_lz_stairwell` for the lock event and service-side unlock.

## D-390: Tank intro from one continuous take (2026-12-19)

The director supplied `tank_intro_v1.mp4` as the new opening. Keep the three portrait panels of D-227 and use D-327 timing. Split at frame 168 (the push toward her face) and frame 316 (the wide shot of the drain), counting from zero at 24 fps. The last close-up stays inked beside the drain. Keep the two-second final hold. A single Vorbis track plays through the cuts. Closing or replacing a cinematic stops its track, including on skip.

## D-391: Hold the wide tank shot before the zoom (2026-12-19)

The director requested the first cut just before the camera moves. Panel two now starts at frame 158 (6.583 s), replacing frame 168 in D-390. Panel three still starts at frame 316. The soundtrack and final hold are unchanged.

## D-392: Keep aim and hit detection together during recovery (2026-12-19)

A held lock tracks the fallen body until the first tick of getting up. At that point shots use the standing hit area (D-304), so lock-on now follows the enemy’s position and lets the existing pitch smoothing raise the gun. Keep the same target. Other systems still treat the enemy as lying until the animation finishes.

## D-393: Match inspection models to room state (2026-12-19)

Ask and read windows apply the final pose of the mesh state's animation when displaying a model. This keeps inspection consistent with re-entering the room. The biobank case uses a red seal, a cyan unlocked band with retracted glass, and an unlit empty socket after collection. The case and inventory cartridge share one Blender source. Interaction timing and collision stay unchanged.

## D-394: Show each installed generator fuse (2026-12-19)

The generator room sets the cabinet to `one` and `two` after the first two insertions. Each installed cartridge lights its amber indicator. The existing `live` state turns all three green when the third fuse restores power. Room entry also restores partial progress from the existing fuse count for older saves. Keep the cabinet, wiring, cartridges and indicators out of both backdrop variants.

## D-395: Render the remaining Lazaret cameras from shared surfaces (2026-12-19)

Use the room references for tone, with original texture sheets in `assets/source/lazaret`. The offline Blender pass in `scripts/tools/lazaret.py` stages 67 views and four powered variants for 23 rooms. Match the editor exports with flat walls and 24-sided cylinders. Keep the six previously painted rooms, runtime cameras, depth, glass and behind-glass maps intact. Observation B looks through the back of the window, so the reverse painting shows the booth and the game handles glass over live objects.

The low volumes named `bodies` in the checkpoint and `guard` in the tank hall have provisional dark covers pending art direction. No figures are baked in.

## D-396: Use walkable space to guide matte painting (2026-12-19)

The director allows dimensional details beyond the greybox silhouette wherever they preserve the same occlusion for live actors. This supersedes the blanket restriction to flat details. Use the floor, permanent obstacles, body clearance and every camera's depth to guide placement. Check the entire sightline between the old and new surfaces, then test in game. The medbay, cafeteria and kitchen use this pass. The original gameplay depth, glass, pickups, cameras and collision remain authoritative.

## D-397: Shared red stool (2026-12-19)

Use the packed Blender source in `assets/source/props/stool.blend` for the shared stool. The Forma file is the old placeholder. The new mesh includes the underside for knockdowns and retains the floor pivot, 38 cm diameter and 66 cm height. Existing room placements, mass and collision stay unchanged.

## D-398: Repaint the four opening rooms and stage the tank lab (2026-12-19)

Use the walkability pass from D-396 in the tank room, decontamination corridor, hall and office. Keep the original camera transforms, doors and cinematic start. Move the lab's equipment to a separate bench by the armor case and face the monitoring station toward the tank row. Keep the phone on the east worktop and give the neural chair its own bay. Use the intro as the visual reference for the tank corner and carry its plaster, tile, cables and worn metal around the lab.

The three tanks started as identical units. Use the live Relay tank shell for both failures. The damaged model reuses the closed tank geometry and textures, with cracked and breached glass states. Never paint replacement tanks into the background. The damaged units have independent IDs and take no part in relay events.

## D-399: Defer the campaign shotgun unlock (2026-12-19)

The director wants the shotgun available in the lab for testing. Move it out of the starting room for campaign progression and unlock it later. The unlock location and timing are undecided. Keep the lab weapon and slugs as loose test pickups so moving them will require no repaint. VR equipment remains independent.

## D-400: Room transitions and audio (2026-12-20)

Remember surviving awakened ambushers across visits and saves. The decontamination trigger can run again for older saves. Stop event sounds on room exit. Pause and resume combat music, advancing the playlist on completion. Keep it playing through doorway fades and allow 0.35 seconds of active time for the destination encounter to start.

## D-401: Aimed reload and targeting (2026-12-20)

One reload press requests one slug while aiming. Count taps during an insertion up to the reserve and tube limits. On a kill, automatically switch only to visible targets in the forward half-plane, preferring standing targets. Loose furniture can take an impulse without shielding an enemy.

## D-402: Steering through a camera cut (2026-12-20)

Amends D-356. A held input keeps its old camera until release or a change greater than 45 degrees in fewer than 30 simulation ticks. Use a sliding window after the cut and measure the shortest turn from the raw input angle.

## D-403: Readable room hardware and camera placement (2026-12-20)

Use solid sealed doors for offices, the lab, showers and records, and a latched insulated door clear of the numbered morgue drawers. Keep industrial shutters for service and security openings. The checkpoint console unlocks the lift lobby door. Its separate security shutter stays down. Match interaction text to the installed hardware. Keep Observation B inside the booth so only A uses the window mask. B3 East ends at the collapse beyond the barricade. Retire cameras F and G and keep the encounter on the accessible side. The rebuilt IV stand retains its shared half-metre collision footprint.

## D-404: Combat hearing (2026-12-20)

Combat sounds alert active enemies in the same room through cover. Use two, three and four times each enemy's running hearing range for melee, handgun and shotgun respectively. Seed a short pursuit route around cover when possible. Keep normal sight checks for attacks and sight events. Scripted sleepers retain their wake conditions.

## D-405: Tank hall containment (2026-12-20)

Render the six cylinders and their liquid in Godot on the editor's plinths. V / 02 holds the Relapse. The first interaction, hit on its plinth or Orison card pickup starts a single timed breakout. The room events own the camera cut, control, timer and enemy activation. Use the existing Relapse rig for the suspended figure and leap, with procedural fractures, shards, droplets and a spill. The combat spawn remains off until the landing. Preserve the broken tank across visits. Replace the floor wake message with the visible action.

## D-406: Relapse reactions and cyber zombie gait (2026-12-20)

The Relapse uses the same hit, fall and rise timings as the other enemies on the hero rig. Cyber zombies keep their walk's foot contacts and use a phase-matched blend of the run on the upper body, with less lateral hip motion. Playback and movement share a base multiplier of 2.9, previously 2.28, scaled by variant speed. Keep the two original source clips intact.

## D-407: Facility props and door hardware (2026-12-20)

Replace the loose stock props and controls in place, keeping their library IDs and floor pivots. The sealed waste unit has four labelled faces so it reads even after a kick. Save the Blender sources alongside the other original prop models. The four bolted shortcuts carry live hardware on both faces. The handle is on the release side, and bolt position follows the existing door lock state.

## D-408: Floor changes and the broken stairwell (2026-12-20)

The generator restores the B3 lift. The west stairs remain broken below an elevated exit. The Pharmacy and Maintenance shortcut uses a fixed ladder and hatch. Dress both ends from the existing thresholds in the Blender scenery pass. On the map, mark cross-level doors with a ladder symbol using the destination level in world.json and retain the current lock colour.

## D-409: Debug key taps (2026-12-20)

Handle F4, F5, F6 and F10 on non-repeating key presses in debug builds. Frame polling missed taps when both events arrived during a single frame.

## D-410: Relapse kick contact (2026-12-20)

The Tenant kick commits at tick 18 and connects at tick 28, when the animated toe reaches 1.10 m at 0.25 seconds. Tick 38 was already in recovery. The perfect dodge and whoosh use the same hit tick. Preserve move length, damage and reach.

## D-411: Clear rooms on return (2026-12-20)

On re-entry after all authored enemies have died, roll once at 20 percent for one unnamed visitor drawn from ordinary zombie variants in that room. Use the room, visit count and simulation tick as the seed. Reserve the original kill records for authored enemies. Keep a surviving visitor across visits and saves. Exclude relay rooms, programs, training, pending encounters and rooms with scheduled returns. Require an authored position clear of walls, props and door zones at least three metres from the player.

## D-412: Read previews and floor layout (2026-12-20)

A read action may specify a preview ID in the editor. It can name a Library model or picture, a PNG stem in assets/scenes, or a document style. Paper is the fallback for a saved static clue. Use the translated quoted passages for the document artwork. The evacuation lift checks for the sealed biobank core and reports its last scan, without assuming memories before the tank.

Keep the west server exit visible by grouping the relay equipment along the east wall. Render the four centre dorm bunks and two movable armory targets live. Keep the dorm patrol lane and the armory pickup surfaces clear.

## D-413: Sound effect attribution

The director confirms that supplied sound effects without another specified source come from ElevenLabs. Credit those effects accordingly. Preserve explicit sources for music, video soundtracks and other assets.

## D-414: Lazaret progression and scenery

The shotgun and first slugs are on the armory bench. Leave the starting lab handgun in place. VR equipment remains independent. Author prop detailing and overhead services in room specs. The painter can build depth outside actor silhouettes where traversal permits it. Review clearance against walkable space before replacing the registered camera paintings.

## D-415: Editor ownership of encounters and travel

Author the passage and bolt per direction, including the inverse direction for a lift or ladder. Use fitted layers for swinging hatches. Keep the containment subject, enemy, state, timer, vessel markers and cleared-room return settings in the editor. New authored mechanics need editor support and a round-trip check. Rendering remains an offline step.

## D-416: Noor's appearance

Use the director's masked suit as the playable default. Store the revised albedo and material values in the rigged source and shared part exports. Preserve the skinning, finger rig, cloth and animation clips. A Change armored outfit event can select a compatible six-part body when a later costume is ready. No story change point has been chosen.

## D-417: Paired door hardware

A swinging door has one latch edge. Reverse the apparent handle side on the return trip, expose the hinge barrels on the pull face only and animate the push face away from the viewer. Author each face in the editor and check the reverse pairing before baking.

## D-418: Render size and registered paintings

Keep 1080p as the default internal height. Offer 720, 900, 1080, 1440 and 2160 at 16:9 independently of the window. Cap mirror buffers at 1080p. Render new colour plates at native 2560 × 1440. Use the existing 1920 × 1080 depth and glass guides with the identical projection. Existing HD plates remain valid.

## D-419: Armor locker choice

The opening locker offers both suits on unlock and on return after cancelling. Both give the same armor. Suit II uses the original animation skeleton with two ribbon chains and one sash chain. Play the existing masked suit film only for Suit I. Author the alternate folder on the armor offer and the outfit restriction on the cinematic. Keep the masked suit's baked edge highlights subdued so lighting can supply the gloss.

## D-420: Functional interiors and generative backgrounds

Design for daily use first. Check chair access, legroom, equipment reach, service paths and both sides of doors before staging horror. Use generative AI for all new and revised final paintings. Target realistic PS3–PS4 fidelity. Blender can supply guide renders, props, depth and masks. Preserve playable occlusion and use safe space for dimensional detail. The high booth over Research is static artwork with one director-approved slumped scientist behind the glass.

## D-421: Painting registration

Pair matching points in the editor and preview the corrected painting over the camera guide before upload. Include scenic detailing, services and visible hatch hardware in the layout signature so the editor can flag stale paintings. Preserve authored depth and glass registration.

## D-422: One-sided hardware

The bolt is visible only on the release side. The opposite plate describes the blocked interaction and has no visible bolt. Check handedness across linked doors when editing a transition.

## D-423: Containment

Suspend the subject upright with relaxed arms until disturbed. Blend into the breach pose and aim the burst toward the authored landing position. The editor can create ordinary editable release events and show the landing direction.

## D-424: Suit II mask

Bind the rigid mask to the left thigh at its strap. Keep cloth motion on the separate sash and ribbon chains.

## D-425: Individual enemy health

Set an optional hp_scale on a spawn to multiply its Library health. The Tank Hall Relapse gets twice normal health on every release path. The default is 1 and the editor omits it when saving. Damage and get-up counts remain independent.

## D-426: Act I painting registration

Use generative AI for all 87 Act I paintings, including the four power variants. Deliver 2560×1440 plates and record any resampling. Backdrops → Align applies the median landmark displacement to the entire frame. Local pin warps bent the Office furniture and wall seams. Regenerate incompatible perspectives. Keep the existing depth and glass guides in normalized camera coordinates.

## D-427: Connected doors

Consult the reverse view before painting each door and compare both faces afterward. Match leaf construction, glazing and hardware. Reverse handle positions, show exposed hinges on the appropriate face and show a bolt only on the release side. Destination labels and ambient lighting can differ.

## D-428: Suit I armor

Restore three quarters of the baked armor highlights removed during the graphite pass. Preserve the retouched face and mask, suit seams and red accents.

## D-429: Editor navigation during saves

Keep workspace buttons interactive during auto-save. Coalesce pending clicks into the last requested destination and navigate only when the save succeeds.

## D-430: Project inputs live outside temp

Treat temp as an inbox and scratch output area. Preserve incoming originals and copy required files into versioned paths before integrating them. The editor and debug training share assets/training/combat.json. The shotgun build uses assets/source/items/shotgun.glb and assets/source/anims/shotgun_aim.fbx. Source assets stay out of game exports. Keep the unconfirmed licenses visible in the credits.

## D-431: Act I environment and lighting

Validate occlusion against the camera's room geometry. Refresh the Lift Lobby B cylinder and the outer walls of Server A and Exit Shaft A. Keep the existing artwork. Floor reflections can use depthFloor in the editor. A painted mask overrides it per camera. Use subtle short reflections on polished floors, including live props. The first four room lights cast shadows. Other authored fixtures provide local fill. Upright props follow the room's shadow strength and light direction.

## D-432: Combat around furniture

A target visible over low cover can still require a detour. Reuse the noise pursuit search and cache intermediate steps. Waiting enemies choose open flanking positions clear of each other and furniture. A swipe commits its facing at the start of its forward swing. Recheck sight on impact and attack eligibility before chaining. Preserve damage and contact ticks.

## D-433: Intel Mac testing

Build a local macOS x86_64 release archive with scripts/build_mac.ps1. Select the Intel slice of the installed universal template before Godot assembles and ad-hoc signs the app. Preserve the ZIP's executable permissions. Native launch and performance require an Intel Mac test.

## D-434: Shared tank breakouts

Tank Hall pairs V / 02 and V / 05. Inspecting or hitting either vessel or picking up the Orison card starts one timer and one sound. Cut wide at 0.75 seconds, ahead of the break. Each subject has a separate landing point and retains 20 HP. Show the reveal after the pair dies. The editor stores additional vessel and inactive enemy pairs in containment.linked and generates multi-target triggers and spawns.

## D-435: Checkpoint vent

The raised vent on the south approach blocks walking across its whole footprint. Use the existing block flag on the legacy bodies prop. The fire and smoke remain live.

## D-436: Alter Ego appearance per spawn

Checkpoint's first_hollow_meet uses kunoichi_white. The enemy spawn Appearance selector stores an optional body override for the Alter Ego base. Leaving it unset keeps the library default. Combat stats, animation, spawn ID and save identity stay unchanged.

The white variant shares the six-part rig. Give the head its own 2048 sheet, packing facial islands at source density and remapping the eye emission mask alongside the colour, normals and metallic/roughness. Use a metallic factor of 0.54 under room lighting. For another bake, run `node scripts/tools/bake_alter_ego.cjs <source-directory>` from the project root with FFmpeg on PATH and the corrected original-UV base_color.png, metallic_roughness.png and normal.jpg. The game ships the baked assets only.

## D-437: Painted reflections on Alter Ego armor

Use the room panorama from D-160 for the original and white Alter Ego suits. A separate material pass samples the panorama in world reflection space and emphasizes ceiling and floor light. Metallic, roughness and albedo maps limit coverage. The existing shine setting controls the effect. Rooms without an environment map keep the base shading. Uber Ego, Greywire and holograms retain their previous treatments.

## D-438: Field suit arm binding and shared gloves

Separate the fused sleeve and rib seams before skinning costume 2. Transfer shoulder weights from the original Noor bind pose and blend along the angled elbows and wrists. The field suit's fused fingers cannot follow the handgun trigger animation independently, so use costume 1's articulated gloves under the field bracers. Keep the existing animation tracks and weapon offsets for both suits. Rebuild with the commands in scripts/tools/noor_suit.py. The optional --share-textures flag on split_parts.py reuses matching texture files only after a byte comparison.

## D-439: Shotgun support arm

Both suits use a dedicated grip across the pump. The left arm solver carries the forearm from the upper arm bind pose and adds 36 degrees of roll toward the palm-up grip. This avoids the roughly 120 degrees of inherited twist that pinched the elbow. Release the roll and finger pose together while fetching and seating a shell. The field suit also has shorter triangles and a rounded weight transition at both elbows. Keep pump travel and the handgun pose independent of the shotgun grip.

## D-440: Uber Ego gold reflections

Extend D-437 to Uber Ego with a gold finish on the shared panorama shader. Use the existing albedo's yellow tones together with metallic and roughness values to select polished gold. Tint the reflected light to keep the plates warm in cool rooms. Preserve the latex pass below the neck, eye emission, shine setting and fallback when no room panorama is present. Greywire and holograms keep their own materials.

## D-441: Checkpoint camera reveal and solo duel

The editor trigger `spawn_in_view` checks a named spawn at torso height on room entry and camera cuts, including dormant enemies. It tests the camera frame independently of AI perception and wall occlusion. Use a clear sightline in the reveal shot.

In the checkpoint the south approach stays quiet until the first camera that frames the white Alter Ego. The reusable Fade to black action freezes play for 24 ticks and holds the outgoing angle so the empty spawn never flashes on a cut. The one-time reveal event fades out, starts the boss theme, plays the skippable encounter video and activates the opponent when playback ends or is skipped. Returning during a live duel restores the theme. Leaving or defeating her releases the music override. The two guards are removed.

## D-442: Checkpoint health and cinematic frame pacing

Give the checkpoint Alter Ego a 2x spawn health multiplier (32 HP at the current library balance). Other encounters retain their own tuning. Request dormant Alter Ego outfit parts in the background on room entry and retain them with the room resources so activating the enemy after the movie avoids synchronous asset reads. Suspend the room and mirror viewports while a cinematic fully covers them. Restore the active views as soon as the room can show through.

## D-443: Alter Ego reveal as a comic

Use the existing editor comic format for D-441. Run `python scripts/tools/cut_alter_ego.py` from the repository root to rebuild the four silent clips and continuous sound from the tracked 24 fps master. The first page cuts at frames 0, 45 and 94 for the kneeling figure, waking eyes and iris command. Keep the brief return to both eyes in the third panel. Frame 178 opens the full-page rise, followed by a 1.5 second ink hold. The reveal event owns the fade and boss music independently of the page audio.

## D-444: Finish the iris ink before the page turn

Amend D-443. End the iris clip after frame 149 on EXTERMINATE. Use the remaining 28 frames before the rise for the 0.8 second ink transition and a short fully inked hold, replacing the cut back to both eyes. Keep the master audio, page turn at frame 178 and combat handoff unchanged.

## D-445: Relapse awakening in Tank Hall

The occupied tanks face each other across the aisle. Frame only one Relapse in a spacious vat for the awakening, then reveal both in the live wide shot. The editable comic cuts the 24 fps master at frames 44 and 91 for the eyes and the punch. Rebuild with `python scripts/tools/cut_relapse_wake.py`.

Inspection, a shot into either vessel or picking up the Orison card starts the same event. Arm the release timer before the blocking fade and comic so the live glass stays intact at time zero throughout. Start the boss theme with the page. After playback or skip, play the live 2.4 second break and release both enemies together. Restore room music on exit or victory, and the theme if returning to a live fight.

## D-446: Noor wakes in the drone helmet

The opening shows the black full-head drone helmet lift away from Noor and hang from the hose on the upper right, matching the closed tank reference. Cut to her eyes opening, then return to the tank as she braces against the glass. The shot ends with the glass closed before the handoff to the playable room.

Rebuild the three panels and shared audio from `assets/source/scenes/tank_intro_v2.mp4` with `python scripts/tools/cut_tank_intro.py`. The editable intro in the cinematic library cuts at frames 124 and 214 of the 24 fps master and holds the inked page for two seconds. Keep the D-390 master for comparison.

## D-447: Orison staff as zombie appearances

The room inspector exposes Clinical staff and Decontamination worker under Appearance for any zombie base. Keep the existing kind, spawn ID and encounter rules. Both models use the cyberzombie bind skeleton and all 15 clips, including matching track paths for the shared pursuit walk. Fingers follow the hands. Each material surface keeps its own texture, including the clinical badge.

The cleaned and skinned GLBs under assets/source/characters are the masters. Run `python scripts/tools/build_staff.py` with FFmpeg on PATH, then run the normal Godot import. The build scales the main maps to 2048 pixels and preserves the 1024-pixel badge atlas, mesh, weights and animation data. Keep the imported textures beside each runtime GLB.

## D-447: VR Alter Ego reflections

In the training room, the chrome Alter Egos reflect the panorama of the starting room selected in the editor. Gold armor, latex and props keep the local panorama. Leaving training restores local reflections for all finishes.

## D-448: Staff distribution and deflected Ego flips

Act I has 11 original, 10 clinical and 11 decontamination zombie appearances across its 32 authored zombie-base spawns. The 19 standard walkers split 7, 6 and 6 respectively. A cleared room visitor inherits the selected post’s appearance and keeps it across visits. Appearance stays editable per spawn.

A perfect block against either contact of an Alter Ego or Uber Ego running flip replaces the remaining attack with a harmless recovery on the same animation clock. Keep the parry pause, counter window and collision-aware half-metre push. Suppress further forward travel and contact. The parry causes no damage or hit reaction. A subsequent counter remains a separate attack.

## D-448: Weight when pushing loose props

Apply resistance to the part of a step that actually pushes into a prop, leaving sideways travel free. Walking transfers little residual speed. Running, melee, falling enemies and very light props struck by bullets also transfer less momentum. Existing editor weights in kilograms still control the response.

## D-449: Room names on the inventory floor plan

Use translated world names for visited rooms on the displayed floor. Prefer horizontal labels, rotate them for corridors and key small rooms by number. Keep the compact minimap clear.

## D-450: Both Ego armor finishes use the training reflection override

Supersedes D-447 on VR reflections. In training, silver chrome on the white Alter Ego and gold chrome on the red Uber Ego both sample the selected starting room panorama. Reduce reflected color saturation on silver to keep warm light distinct from gold plating. Latex and props retain their local map. Both armor finishes return to the current room panorama outside training.

## D-451: Both hero suits share the VR scenery override

Extends D-450 to the playable hero’s two armored outfits. Their black latex uses the same panorama as Ego armor, including the starting room in VR and the local room in the campaign. Keep the latex mask and shine setting. Separate the hero material cache entries so other actors wearing the same mesh can still reflect local scenery.

## D-452: Progression items leave all five belt slots available

Items of the editor's Key type cost zero belt units. Keep their saved stacks, order and cursor navigation alongside consumables so older saves work directly. Display separate belt and key counts and page the row with left and right when necessary. A player at full health can take the Lift Key or data core without first taking damage to use a dose.

## D-453: Sight blockers follow prop rotation

Rotate the footprint of each existing tall, floor-level sight blocker around its center using the room builder's yaw convention. This keeps targeting, shots and enemy vision aligned with angled scenery. The east entrance in Lift Lobby must block a ray across the closed door and leave the approach inside the room clear.

## D-454: Capoeira and selectable solo training

Warm up uses the Library program flag `choose_enemy`. On single-enemy programs, left and right cycle Library types at the authored spawn. The original opponent is the default. The choice lives in the current simulation, carries through waves and leaves campaign encounters and other difficulties alone.

Rebuild from the project root with `blender --background --factory-startup --python scripts/tools/build_enemy.py -- assets/source/characters/capoeira/build.json`, then import in Godot. The rigged death FBX supplies the skinned mesh. The GLB contributes its material after UV triangle validation. The 39 Mixamo pack clips and six supplementary FBXs cover stances, pursuit, attacks, evasions, hits and recovery. Strike timings in `game/rooms/capoeira.gd` use the 30 fps clips, with contact just ahead of peak extension. The ordinary forward fall ends a fight. Recoverable knockdowns use the backward fall and stand pair.

## D-455: Checkpoint shotgun response

Enable the editor's per-spawn slug_step option on the solo checkpoint Alter Ego. Keep 32 HP, the existing reveal and normal pistol timing. After a ranged slug it can recover in 12 ticks, roll up to 3.4 m along a clear approach with the shadow effect, then jab if still facing the player in range. The step recharges over 150 ticks. Point-blank knockdowns still work. A hit during a rise after a nonlethal knockdown preserves lost health, consistent with an uninterrupted rise.

## D-456: Earlier magazine on West B3

Move the third Armory magazine to the west wall of West B3 on the walk south from North B3, before the Research door. Keep two in the Armory, nine across Act 1, and all existing slug pickups. Version 2 saves use the new item order. On loading version 1, pickup_moves_v2.json transfers the old pickup flag and shifts the later Armory indices once.

## D-457: VR rematches refresh enemy models

The room view keeps a shallow snapshot of the ordered enemy instances it displays. A replacement at the same index, including a one-on-one Warm up rematch, gets a fresh model, material and animation state. Unchanged instances keep their views between frames.

## D-458: Ego right side kick contact

Alter Ego and Uber Ego share the faster kick1 and kick1_link timings. Durations are rounded to the nearest simulation tick at 1.15 times playback speed. Right toe reach on both rigs passes one metre near clip frame 14 at 60 fps. Contact now falls at local tick 21 for the opener and 9 in a string. Facing locks before contact. Uber Ego keeps its additional tempo multiplier.

## D-459: Floor browsing and pending puzzles

The terminal map browses visited levels of the current act using the directional controls. Only visited rooms get floor plans. Lettered exits on the full map lead to named unvisited rooms. Door colours and ladder symbols retain their existing meanings. The player arrow and minimap stay on the physical floor. A room's amber exclamation mark clears when its selected flag, key and local door conditions are all satisfied. These conditions read existing progress each time the map opens and need no extra save state.

## D-460: Room acoustics

All 29 Lazaret rooms have a foot surface and one positioned, looping ambience source. Like painted reflections, map_goals, foot_surface and ambience are presentation settings in the editor room spec. RoomAudio uses the player's position and the camera's right axis, smoothing stereo changes across cuts. Cutscenes and door transitions duck the loop. Room changes stop the room-local voices. Contact layers use the existing material, speed and mass without changing prop dynamics. Rebuild the original sound layers with python scripts/tools/room_sounds.py and keep the WAV import settings.

## D-461: The Lazaret evacuation route

Place the Lift Lobby crate clear of the map and put Security on B3 in the map text. Ines signs the Medbay note so her birthday can be found in the cafeteria. Decontamination stays optional. Declining the cycle leaves the controls usable, and running it sets the existing flag without changing the open return door. Keep both event indices stable for existing saves.

## D-462: Signal lost and recovery

The Library's signal_lost event fires after the fall reaches black at tick 210, before the relay. The original death event still reports the lethal hit. The skippable 3.75 second H3 close-up plays as one shot. Neural programs and isolated combat training bypass it. A partly recovered stack stays in the room and in saved drops with its remaining quantity. Keep the starting tank as the B4 node for this test build. The three fuse sites are reachable from it in three or four doors and retain fuse progress. Revisit this if testers report excessive backtracking or a need to quit before B3.

## D-463: Act 1 camera audit and room dressing

Put the two Pharmacy doses on top of the shelves so their glints are visible. The dispatch board, trauma pack and specimen carrier are reusable Library meshes placed by room data. They are scenery without interaction glints or blocking footprints. Their source is scripts/tools/evacuation_props.py. Keep existing mesh indices stable when adding scenery because saves reference dynamic objects by index.

## D-464: Room entry and tester verification

On desktop start loading the destination's pictures and models in small batches when a door transition begins. Hold them until the destination owns the assets, then release the old room. Build live greybox geometry only for a camera that needs it. Replay tests/play_lazaret.gd separately from the shorter progression tests. It uses recorded controller masks at the default pickup delay, with no simulation overrides. Refresh tests/lazaret.inputs when an intentional timing or layout change affects the route. Tester archives include docs/ACT1_TESTER.txt alongside the game. Exclude local reports from the game packs.

## D-465: Act 1 wall details and visual checks

Review door pairs using the shipped room paintings, including the combat angles. A staged comparison can lag behind the game. Compare both powered and unpowered plates for the lift and generator. Keep local light colors and the existing exposure where they explain the machinery's state.

The generated service signs, instrumentation, staff schedule and recessed cabinets are part of the paintings. Anchor each inset to the same wall coordinates in all views and mask against nearer depth. Keep the floor, interactable equipment, glass and character silhouettes clear. Source sheets live in assets/source/rooms/lazaret_inserts.png and lazaret_service.png. The resulting 2560 by 1440 images use the existing Backdrops workflow.

## D-466: Ground recovery and Greywire

Keep the fall animation and halve the wait between landing and getting up. One grounded sweep or shot starts the rise immediately on a survivor. Count at most two follow-ups from landing until upright, including kicks and shots during the stand clip. The knockdown itself is free. Hits during recovery damage the enemy without resetting the clip or skipping its movement. This supersedes the extensions in D-138 and D-140 and the instant stand in D-304. In the Library, ground_hp of 1 enables a fatal first grounded hit. Larger legacy values allow the enemy to rise. Greywire retains each surface's texture and tint under its dark veins and animated emission.

## D-467: Recorded footsteps and furniture

Run python scripts/tools/contact_foley.py with NumPy to rebuild the 20 mono WAVs from tracked ElevenLabs takes. Four closely matched boot takes per surface replace the ringing layer. Limit pitch variation to two percent for Noor and mechanical steps and three percent around the existing heavier zombie tread. Library mesh impact_sound selects office_chair or plastic_chair, independently of physical material. An unset preset keeps material impacts.

## D-468: Loose prop clearance and reaching doors

Keep the full posture clearance against walls and fixed props. Use a 23 cm radius around the feet against the projected convex outline of loose objects, both while pushing and when they move toward the player. A kick can rock a heavy barrel back to its starting point, so the movement test measures maximum displacement. An exact door zone takes priority. Outside it, allow reaching up to 60 cm ahead into an authored door zone when a fixed wall or prop does not intervene and no nearby object took the interaction. Existing lock and event rules apply.

## D-469: Desktop door streaming and native UHD

Keep the opening cast and furniture resident on desktop. Request destination paintings, prop scenes, enemy outfits and emitter textures during the door sequence. Hold strong references through instantiation, keep dormant enemy scenes for the visit and prepare reflection planes one camera per frame. Suspend room and mirror draws during the fully covered interval. The painted door uses at most a 1080p intermediate target and releases it after the shot. Web retains its startup preload.

Native 2160p starts with SMAA and remembers its own AA selection. Existing off and screen-space preferences carry over. Lower resolutions retain their shared preference. The gameplay viewport remains at the selected resolution.

## D-470: Morgue drawer C03

The first interaction fades into a skippable single shot. Both playback paths switch to the open C03 painting set and release one clinical worker through the existing room actions. The drawer3 flag also restores the open state on entry for earlier saves. Changing a painting within one room refreshes the camera while preserving room objects and combat marks.

## D-471: Grounded hit feedback

A sweep or downward shot shifts the prone body up to 6 cm away from contact, limited by floor boundaries and obstacles. Apply half at impact so the hit reads during hit-stop, then ease out the rest using the existing fall motion. This also applies to fatal hits without a reaction clip. Recovery timing and the two-hit allowance stay unchanged.

## D-472: C03 facial likeness and end of rise (extends D-470)

The Mortuary staff body uses the clinical skeleton, scrubs and animations. Its eye socket and UVs use the existing C03 film as a reference. Rebuild with `node scripts/tools/bake_mortuary.cjs` and reimport the GLB. The editor's Wake action accepts an optional `rise_skip` percentage from 0 to 99 for standard zombies. It advances the initial simulation timer and animation together. C03 skips 90 percent on both natural and skipped playback. Later knockdowns use the whole recovery.

## D-473: Room entry paintings

At a door or warp handoff, apply leading backdrop actions from a fresh enter_room queue while the screen is black. This selects the powered Stairwell painting before the first destination frame. Preserve action order and keep dialogue and other actions deferred until the transition ends.

## D-474: B3 research lab framing

Eight fixed cameras cover the existing floor. Side views split near the first bench row. A close north view covers Tank Hall and the coolant levers. The south approach keeps the fight camera ID and a tighter aisle shot takes combat priority between the benches. Use the existing editor zones and combat flag. The door triggers, lever positions, patrols and collision remain unchanged.

## D-475: Enemy reactions

Tune the first alert pause, random hesitation and chance of attacking without hesitation per enemy in the Library. Sight and nearby combat share the alert pause. VR counterparts use the same timing as their campaign equivalents. Faster decisions preserve the existing attack tells, damage frames, recovery and perfect evade windows.

## D-476: Terminal shortcuts and carrying limits (revises D-452)

Back/Share or M toggles the map in play. Start opens Inventory. Settings is a fourth tab and Esc remains a shortcut. Notes use map names. Keys cost the belt units per stack set in the Library. Existing overfull saves retain their contents. Triangle asks to drop the selected stack with No selected by default. Square examines. Dropped items persist with the room and guns keep their loaded rounds.

## D-477: Security workstations, East Corridor and targets

Security has a dispatch workstation by CCTV and an intake desk by the holding cell. Place either as a fixed Library mesh. Rebuild both GLBs from assets/source/props/security_atlas.png with Blender --background --factory-startup --python scripts/tools/security_desks.py. The upper quadrants supply slate and ivory finishes. The lower quadrants supply the intake form and security display. In the B3 East Corridor camera C now covers the Security exit during combat too. The practice target impact preset uses the tracked recordings through scripts/tools/contact_foley.py.

## D-478: C03 production mesh

The Mortuary staff appearance now uses the director's Meshy model generated from the video turnaround. Rebuild with python scripts/tools/build_mortuary.py using NumPy and ffmpeg, then reimport in Godot. Keep the clinical skeleton and animation tracks intact for pursuit and the D-472 cinematic handoff. This supersedes the earlier film projection on clinical staff.

## D-479: Guard interrupts ordinary strikes

A new Block press cancels punches and the opening kick, including hit-stop and pending follow-ups. Holding Block through a counter lets the counter play. While blocking, the stick turns the guard without automatic engagement pulling it back. The two jumping combo moves, running flip, special drop kick and ground sweep remain committed. Only Kick can start a ground sweep.

## D-480: C03 comic and player staging

Cut the master at frames 33 and 66 with scripts/tools/cut_morgue_c03.py. The three panels share a continuous soundtrack. The local place_player action uses a room spawn for position and facing without triggering room entry. After natural playback or a skip, Noor stands at c03_retreat facing the worker across 1.4 metres. A partially skipped zombie rise reserves floor space in proportion to the remaining rise so the wall behind the drawer does not push the worker into Noor.

## D-481: Wave as a selectable Boxer

Warm Up and the room editor share the boxer enemy base. Low left, low right and right body hook form one string. Stepping left hook, reverse right and stepping left uppercut form the other. The right knee and low right uppercut are single heavy attacks. A backward slip uses the Library dodge chance. Follow-ups require sight, attack permission, range and facing.

Rebuild with Blender 5.3 from the project root using `blender -b --factory-startup --python scripts/tools/build_enemy.py -- assets/source/characters/boxer/build.json`. The catalog holds 117 Mixamo actions on one matching bind rig. To pack another set, use `blender -b --factory-startup --python scripts/tools/pack_mixamo.py -- <source-directory> <catalog.blend>` with distinct FBX stems, then reference catalog.blend#stem in the recipe. Preserve the donor's 4K maps because the resized color JPEG failed Godot import. Wave's own run uses the median planted toe speed. The backward fall doubles as defeat and lands at the get-up offset.

## D-482: Axel and Luzia

The director named the boxer Axel and the capoeira fighter Luzia. Keep the boxer and capoeira IDs for existing room and training data. Wave remains the source filename. For Axel's eight strikes, remove horizontal hip displacement on every frame during the bake. A clip can return to its starting point and still lunge more than a metre in the middle. Simulation owns the advance and stops each strike at its measured extension plus torso clearance. Longer follow-ups can step back during wind-up.

## D-483 — Luzia's planted steps and street fighter blood

Bake Luzia's source foot and hand motion, local travel and individual contact ranges with Blender using scripts/tools/bake_capoeira.py after changing the FBXs or strike frames. The simulation applies the baked steps through collision and the view aligns the diagonal ginga stride. Keep Axel and Luzia's fresh blood red with a single tint on airborne drops.

## D-484 — Training dojo

Retain the four existing player zones and the clear 9.6 by 7.2 metre floor. Frame the fights with fixed cameras in the room spec. Camera cuts continue to use normal room logic. Keep furnishings outside the training mat. Rebuild the guides and depth maps with build_room.py --renders-only. Use each guide and the director's dojo reference to generate warm shoji, tatami, a mountain scroll, perimeter racks and cyan wireframe rafters. Fit A, B and D to 2560 by 1440 with Lanczos. Scale C to 2880 by 1620 and crop 2560 by 1440 at (96,180). Rebuild reflections with python scripts/tools/room_env.py training --force. Verify all four floor zones with groups of three and five.

## D-485 — Noor and clone scale

Every new Noor clone must use the same height as the player. Build it through game/view/body.gd so it inherits NOOR_SCALE (1.04) once. This includes both player outfits, Relapse and Elder Relapse, Alter Ego variants and Uber Ego. Never add another multiplier in an enemy scene or bake the increase into an outfit. The separate unarmored rig uses Body.BARE_SCALE, which includes the same multiplier. For a new rig, verify its standing head joint is near 1.431 m from the floor and compare its soles and weapon contacts with Noor. Hair height is unreliable. The increase preserves the existing gameplay reach and collision settings.

Luzia uses a separate 0.88 multiplier. After changing her BODY_SCALE, rerun scripts/tools/bake_capoeira.py to rebuild contact distances and movement paths.

## D-486 — Luzia shotgun landing

The big_hit clip plays at twice source speed. Her back touches down at tick 42 of 93. End the launch and emit the landing event there, allowing ground hits during the remaining floor recoil. Keep the whole clip in the recovery calculation. Recheck contact timing when replacing the animation or changing playback speed.

## D-487 — Sweep contact during get-up

Use the same 1.30 m reach for selecting and landing a sweep. A sweep already in progress can connect during the first quarter of an enemy’s rise while its body is still within reach. Use the existing recovery damage and contact feedback, respecting the two follow-up limit and preserving stand progress. A new kick against a rising target remains a standing kick.

## D-488 — Continuous vertical gun tracking

The room reads the locked enemy’s animated head joint after posing enemy views. Aim 8.5 cm along its local up axis. Apply a damped signed pitch to the spine, arms, grip and muzzle flash for both weapons, using separate level barrel heights and limits of 65 degrees down and 45 degrees up. Only hits on the locked target use the head for impact effects. Retain the simulation’s fallback for missing skeletons, free shots and intervening targets. The simulation owns horizontal targeting, cover, damage and recovery eligibility. Animation sampling stays exclusively in the view.

## D-489 — Inspecting defeated enemies

The editor’s inspect_body trigger accepts named spawns. After both Relapses die the fight still ends immediately. Press X within pickup reach of either body to read their shared line once while the bodies are present.

## D-490 — Research and armory sightlines

Match the eight fixed research cameras to the painted thresholds, floor edges and benches. Keep the existing zones and paintings. Rebuild guide and depth images with build_room.py -- assets/rooms/lz_research --renders-only and refresh the camera layout in renders.json. Keep the chairs clear of benches and the armory targets clear of pickup sightlines in both views.

## D-491 — Last-use keys

An editor event requiring a locked door and a carried key and unlocking that door queues a discard question after its normal actions. Check room and Library events for remaining uses before asking. Default to keeping the key. Explicit confirmation takes all displayed copies directly from inventory without spawning a pickup. Consumed puzzle parts and reusable keys keep their existing behavior.

## D-492 — Tank Room and Hall swing paintings

Project the leaf, jambs and lamp from each facing room painting into the Door fitter’s existing two transparent layers. Keep the 95/625 pixel mirrored pivots and opposite pull and push motions. The editor bakes the layers at authoring time. The runtime keeps its existing door texture loading and reverse-face lookup.

## D-493 — Sliding door audio

The existing editor door type selects the sound. Split panels and painted slides alternate two ElevenLabs motor takes when travel starts. The faster lift opening uses the shorter take at its original speed after the arrival chime. Hinges, ladders and filmed transitions keep their own cues.

## D-494 — Axel and Luzia combat voices

The editor enemy base selects the voice. Axel (boxer) and Luzia (capoeira) have individual attack and hit takes. Only a lethal hit selects a defeat take, falling back to the fighter's hit when absent. A recoverable knockdown keeps the normal hit sound.

## D-495 — Noor combat voices

Use the long effort for the running flip kick and the two short efforts for kip-ups, counters and other voiced finishers. Damage that crosses into DANGER triggers one gasp, including chip damage through a block and the editor hurt action. Death takes priority. Other blows retain the original pain grunts.

## D-496 — Perfect defense sound

Noor's perfect evade and perfect block share a single metallic cue at normal speed. It replaces the slowed whoosh and layered impacts on those two events. Normal guards and guard breaks keep their existing sounds.

## D-497 — VR countdown and third punch

Reload simulation counts down three seconds (180 ticks) after selection. The wave-cleared prompt keeps its one-second delay. Noor's third punch uses the short hah take once at swing start, including when countering.

## D-498 — Drop kick contact

The special kick after a perfect evade keeps its short effort at takeoff. On enemy contact it plays Noor's backflip yell once, regardless of how many enemies the kick strikes.

## D-499 — Local reflections and unlit iris masks

Supersedes D-450 and D-451 and the eye emission in D-328. Training uses its own painted panorama through the same room lookup as every other room. Both Noor outfits and all clone finishes share the current panorama. Blue and white Alter Ego and gold Uber Ego keep their painted eye colors without emissive textures.

## D-500 — Perfect evade follow-ups

Use the D-246 input window for kick and punch. The flying kick retains the drop_kick settings key, knockdown and D-498 contact sound. Punch triggers the first punch and elbow from the longer recording, with separate contact windows and no damage during retraction. Cap forward travel against the target. Both specials use their authored startup, with ordinary counters still accelerated. Edit their timings in Combat. Bake the shared follow-up library with make_anims.py using assets/models/characters/kunoichi/full.gltf assets/models/anims/evade.glb --only=drop_kick,punch_elbow.

## D-501 — Dojo lighting and panorama coverage

Match the dojo's fill light to its warm paper windows. When cameras cover less than 65 percent of the horizon, room_env.py fills missing directions from rotated copies of the painted views. The shared chrome shader compresses highlights by luminance and retains more reflected color on silver. This preserves contrast through bright windows.

## D-502 — Perfect evade uppercut

Supersedes D-500 for punch. Step into an elbow, chain six alternating punches and finish at the apex of the uppercut before the hook. Keep the existing punch_elbow settings key. Each setup strike deals one damage with minimal hit-stop and no push. The uppercut applies the same hard knockdown as the flying kick. Combat timing changes scale all eight contacts.

## D-503 - Elbow spacing and clone attacks

The perfect-evade elbow moves the target 12 cm and Noor preserves that gap through the flurry. Supersedes the zero opening push in D-502.

Alter Ego, Uber Ego and Relapse link basic strikes on contact while in sight, facing and reach. Reduce opening recoil and step in on the second strike. Stop at two punches or two kicks with one damage event each. A fresh directional evade during the second hit's pause cancels the stagger when the pause ends. Keep the running flip separate.

## D-504 - Depth for open rooms

Training cameras see phantom wall ends in the baked depth maps. The room editor's floor-only depth switch uses the camera's intersection with the floor for rooms without foreground scenery. Leave it off where painted objects must hide actors.

## D-505 - Butterfly Twirl

Replace the D-500 flying kick with Butterfly Twirl in the shared evade bake. Preserve the drop_kick profile key, input, knockdown and contact sound. Compress the planted hold at frames 10-18 into two ticks. The high sweep hits from tick 36 through 46 and the first foot lands at 49.

## D-506 - Impact-side blood

Blood sprays back out from the impact or to the sides for melee and shots. Only a shotgun hit flagged as a point-blank blast by the simulation also produces exit streaks. Pools still form under fallen bodies.

## D-507 - Two Butterfly Twirl contacts

Supersedes D-505's single hit window. The leading leg staggers without push for one damage and the trailing leg knocks down for two. Contact begins on ticks 37 and 45 at default timing. Both windows scale with the editor active duration. Play the connection voice once per reversal.

## D-508 - Uber Ego wake-up kick

The enemy library wake_kick option lets an Alter Ego type use Noor's kip-up after a surviving knockdown. Enable it for Uber Ego. At recovery start, require Noor within 1.2 metres, clear sight and an available attack turn. Keep the fall facing and use the shared radial contact at clip tick 32 with 1.6 metres of reach. Recheck sight and range on contact. Otherwise recover normally.

## D-509 - Lowtide streets and camera registration

The director expanded Act II to 30 rooms. The Night Market and Ferry Square anchor the two halves. Station Road holds the flashlight before the first dark passage. Preserve both safe rooms and the tram shortcut. Axel and Luzia are the main street opponents, with ninjas on flanks and the two Egos at the bridge. The editor specs supersede the 19-room draft. See [Lowtide](LOWTIDE.md).

Lock 85 static cameras and overlap their exploration zones. Use the same ImageGen panels for the two faces of a doorway, with mirrored fittings. Bake the paintings and axial depth from the same dressed geometry. Outdoor rooms omit the roof and preview the skyline in the lit editor.

## D-510 - Dark passages

A room's light_item selects a carried item. In dark rooms the backdrop shader reconstructs the surface position for a directional light cone. A spot light follows the same pose for live objects. Prevent dropping that light inside the passage. Ordinary editor door events guard the approaches from both sides. The culvert, cable conduit and storm drain use the waterproof flashlight.

## D-511 - Inline datapad settings

The Settings tab owns its interactive rows in the right-hand panel. Tab navigation, a click on Settings and Esc reach the same controls. Apply changes immediately and save on leaving the tab. Controls keeps its pad diagram and returns to the selected row. Cancel leaves the datapad directly from the settings list.

## D-512 - Minimal static scenery geometry

Model static scenery only where it can realistically obscure the player in an active camera. Use the simplest matching silhouette and let ImageGen paint the remaining detail. Check sightlines even for unreachable foreground objects. Gameplay surfaces, collision and interactions remain independent requirements.

## D-513 - Restart Lowtide at the subway

Retire the 30-room layout. Keep the Lazaret arrival and one enemy-free subway greybox for review. Defer street transitions, painting and encounters.

## D-514 - Architectural sketches and spatial triggers

Draw profiles on picked face planes and retain the ordered modelling operations in the room spec. The editor rebuilds triangles and collision footprints on save with JSCAD. Blender and Godot consume the same geometry. Existing props and rooms retain their original format. Each room still has one walkable plane. Inter-room stairs use door transitions. Within a room an area can play a cinematic before placing the player at a local landing where the active camera is reevaluated. The Gameplay workspace projects existing doors and areas into one spatial trigger list. Preserve event ordering because saves identify one-shot events by index. See [Room modelling](ROOM_MODELLING.md).

## D-515 - Material colours and fixed-camera continuity

Author guide colours on the room and individual faces using the intended materials. Reserve false colours for inspection. Project shared painted landmarks from the same positions before requesting the next angle. See [Backdrop painting](BACKDROP_PAINTING.md).

## D-516 - Lowtide station turnstile depth

The two approved paintings project the turnstile corners differently. Use view-specific occlusion meshes in the final depth bake for these gates only. Keep the shared gameplay collision. See the [station bake instructions](../assets/rooms/lt_subway/BACKDROP.md).

## D-517 - Station camera preview and export parity

Extend D-516 to the kiosk, stair parapet and vending machines. Share the registered surfaces between the editor camera view, browser export and Blender depth bake. Use editable source geometry when camera pose or registered geometry changes. Test the exported depth against Blender in the scratch editor.

## D-518 - Compile and install fixed-camera room art

Use a local Blender compiler with building profiles, shared materials, modular props and a fitted station set. Keep room specs authoritative for camera pose and gameplay. Stage previews separately. Install complete, current finals with backups. Bake axial depth from evaluated camera-visible geometry into separate art depth files so greybox exports leave the compiled masks intact. Render an orthographic leaf and frame from the same door assembly and animate the pair for split passages, retaining the existing atlas fallback. See scripts/room_art/README.md.

## D-519 - Shared Lazaret pressure door

Select the pressure door at building level for the lz kit. Use a single local coordinate system for the mesh, machined inspection rim and ComfyUI oxidation texture, including the two front-facing transition layers. Room signs remain editable. Refresh paintings and depth together on recompilation. Existing painted rooms retain their artwork until compiled and installed.

## D-520 - Full door texture and recessed hardware

Use one full-height generated UV atlas for the pressure door leaves and steel trim. The ComfyUI texture study remains available for comparison. Retain the physical geometry, dynamic room label and separate frame. Set the lamp 19 mm behind its header and the keypad buttons 3 mm behind the jamb with a steel rim. Check lens and key visibility with editor/tests/pressureDoor.mjs.

## D-521 - Room art assignments and shared lighting

Store the environment and explicit art assignments in the room spec. The editor keeps proxy geometry for gameplay and the compiler fits library assets to it. Building presets and legacy detailing remain available. New rooms use the editor lights as the shared source for gameplay and Blender, with 1× room brightness as the standard. Preserve existing authored rooms until their lighting is explicitly switched. See [room art](../scripts/room_art/README.md).

## D-522 - Tank room compilation

Compile lz_tank_room with the Lazaret pressure doors, synchronized editor lights at 1× and 0.48 stops of backdrop exposure. Use the tank lab profile for the olive wall treatment, smaller floor tiles and workstations. Keep the three cameras, activation zones, live props, pickups and original glass masks. The two desktop displays use square corners to match the glass footprint. Camera A sits inside the south ceiling rack, so omit that run from its camera rays and depth only. Both exits use the same assembled door for the room and the swing transition. The locked purge entrance has a red lamp.

## D-523 - Tank room facility style

The director chose the redesigned operator desk as the guide for the entire tank room. This supersedes D-522’s olive wall treatment and common door choice. Use the same clipped corners, inset graphite panels, worn pale enamel and cyan trim on the desk, cabinets, equipment rack and walls. The decontamination entrance uses its own red vented swing leaf. Keep the standard pressure door to the Hall. Add local lighting for both readers and the equipment bench in the saved room. The original gameplay fixtures, glass guides and camera transforms remain in place.

## D-524 - Tank room exit to Hall

Use the split passage for door1 on the tank room side. Its pressure door opens from the middle and uses the existing paired portraits and sliding sound. Keep the vented PURGE door on its hinge. The separately painted Hall return face is unchanged.

## D-525 - Protect new text from combat input

Messages, reading windows and cinematic opening lines accept a fresh dismissal press from the sixth simulation tick after opening (0.1 seconds). Ignore earlier presses without buffering them or displaying a countdown.

## D-525 - Lazaret Hall and the lab return

Use the tank room facility kit on the Hall's saved orthogonal footprint. Build the deck in horizontal spans, choose the nearest finite wall for each opening and apply camera clearance to the individual wall plane. The Hall keeps its magenta fixtures, cool turn and amber office. Keep freight cases live. The Hall and lab use the same pressure-door assembly and split passage with destination-specific lettering. Office and Service Bay retain their hinges and locks.

Record the current camera layouts after installing a complete validated set of paintings and art depth so an editor save can detect later changes.

## D-526 - Controller rumble in combat

Play short two-motor pulses on the last active pad for melee contacts, parries, damage and gunfire. Keyboard presses clear the target. Bullet impacts leave the recoil pulse alone. Feedback stays in the room view.

## D-527 - DualSense feedback on Windows x64

Use a native GDExtension with a worker for HID output. Leave ordinary vibration and controller input to Godot. One identifiable DualSense or Edge receives health colour and weapon resistance. Release the triggers on loss of focus, controller switch and shutdown. Avoid picking between multiple matching physical devices.

With the default bindings, L2 aims and R2 can also fire while aiming. A fresh pull must follow a released trigger in aim. Keep Square and normal running, respect changed bindings, and use a firmer, deeper break for the shotgun. See native/dualsense/README.md.

## D-528 - Lighter aim and controller menu audio

Reduce L2 resistance from 45 to 15 for the pistol and 80 to 26 for the shotgun. Keep R2 unchanged. Register the nine beep samples in the audio autoload so the title also has them. Import as mono 48 kHz PCM and send the selected sample with its pitch and SFX level to the active USB DualSense speaker. Use the normal mix when unavailable. The Windows default output stays unchanged.

## D-529 - Reserve the controller speaker for the player terminal

Only inventory, map, notes and settings (including controls) request speaker playback through Audio.terminal_beep. Keypad navigation, digit entry, refusal, unlock, doors, title, programs and room shortcuts use the normal mix. The terminal falls back to the main mix if the USB speaker is unavailable. Narrows D-528.

## D-530 - Select the main audio device in Settings

Audio Output cycles through System Default and the available Godot playback devices. Apply the selection immediately and save its name with the other settings. Use System Default at launch if the saved device is absent. Leave Windows settings untouched. D-529 terminal beeps still use the USB controller when available, independently of this choice.

## D-531 - Danger heartbeat on the USB DualSense

During active play, repeat the supplied double beat every 750 ms at 25 HP down to 600 ms at 1 HP. The room view schedules real-time pulses while injured and alive. Pause in menus, dialogs, door transitions and scripted loss of control. Respect SFX volume and use no main speaker fallback. D-529 still governs menu beeps.

## D-532 - DualSense heartbeat pulses and asynchronous speaker playback

Schedule two light low-frequency pulses at 55 and 305 ms into each heartbeat. Skip late pulses and let combat rumble take priority. Stop scheduling when the D-531 cue stops. Copy the latest speaker request into a single pending buffer and handle resampling, interruptions and Windows playback on the HID worker. Avoid audio device waits on the game thread.

## D-533 - Stage fixed cameras from the playable route

Use [the camera guide](SURVIVAL_HORROR_CAMERAS.md) before painting. Give each cut a reveal or a movement purpose. Review the actor against the registered depth in both directions. The [Act I review](ACT_I_CAMERA_REVIEW.md) replaces the exterior overviews of Server and Lift Shaft with four and two interior views respectively. Keep the saved camera zones authoritative. Rebuild projections, art, depth and environment together. Use the same split-door assembly for the two Server transition portraits.

## D-534 - Compile the remaining Lazaret rooms as registered sets

Extend the facility kit to the other 23 Act I rooms. Use the existing AI-generated material library and sample selected signs, displays and windows from the project's original generated paintings. Preserve gameplay meshes as live objects. Keep prop-to-assembly assignments in the room profiles and lights, camera transforms and zones in the editor spec. Compile Generator and Stairwell twice with the same geometry for the two power states. For Corridor, Decontamination, East B3, East B4, North B3, North B4 and West B3 retain the activation zones and alternate an interior view with the higher coverage views. See the [camera review](ACT_I_CAMERA_REVIEW.md) and [batch instructions](../scripts/room_art/README.md).

## D-535 - Dry concrete in the Lazaret

Use porous, non-metallic concrete for the industrial floor. Keep scratches and mottling visible under diffuse light. Darken the contact strip by walls and equipment in the same shader. Limit existing Lazaret floor reflection layers to strength 0.05 and blur 6 px in the saved specs. This affects moving actors. Lamp reflections come from Blender. Preserve the Office desktop layer, authored alternate materials and wet station kit.

## D-536 - Keep screen shake inside the room frame

Impact shake moved the room TextureRect over a black canvas. At a 912-pixel window height the kitchen exposed up to eight full black rows. Shift the sampled picture inside the stationary rectangle and clamp to edge texels. Keep the existing impact offsets, decay, focus tint and independent HUD. Replayed movement with two hurt jolts in Kitchen and Hall and found no full black rows in either 66-frame capture.

## D-537 - Match gameplay furniture to the approved paintings

Treat the director's 85–95% target as a visual review goal. Require the same furniture function, silhouette, compartments and interaction hardware even when small finish differences are acceptable. A keypad medicine cabinet needs closed glazed doors, visible medicine and a keypad. The Lazaret profile selects medlock and the compiler checks the keypad binding before rendering. Preserve approved changes such as the Tank Room workstation and dry floor finish.

Reuse the fitting and placement workflow across rooms. Choose fronts and incidental objects per room, place them once in world space and keep interactive objects under gameplay control. Keep source paintings separate from render outputs. Review fixed cameras alongside their originals and check the playable views after depth import.

## D-538 - Build the stairwell around the blocked route and distinguish lifts

The editor wedge faces downhill along local positive Z. Honour its saved rotation. In Stairwell, the first flight rises south toward the turn. The collapse interrupts that flight before the return run and upper walkway to the shutter. A visitor can reach the foot on the floor. Stairs remain scenery and the powered lift is the route to B3. Keep the low approach and shutter height in the editor geometry regression test.

Use the passage type to select a lift assembly on both sides. Bake its split steel leaves and fixed frame separately. Use the powered signal for travel portraits, keep the moving floor indicator and retain the atlas fallback when portraits are unavailable.

## D-539 - Direct light by room and protect gameplay landmarks

Cafeteria, Stairwell and Medbay opt into `layered_finish` in the industrial profile. Compare each room with its original painting. Use separate pools of light for the clue, threat or exit, with enough spill to read the floor and navigate. Keep the principal sources in editor lights. Local fixture bounce in Blender contributes to the baked image only. Avoid changing exposure across the act to solve a problem in one shot.

The Stairwell return support meets the back wall. The former recess hid a standing character behind the support. Regenerate the guide, render and depth from the saved geometry together, then check every camera zone in Godot.

## D-540 - Keep the facility finish and the evidence of damage separate

The B4 east corridor uses a sealed floor. Keep the floor between incidents readable. Retain modest variation in roughness, fine scuffs and contact dirt. Give each unusual stain a source. Follow the gurney smear, the bedside trail, the overturned drink and the broken flight through their reverse angles. Use the same coordinates on the underlying surface for every shot. Reserve scorch marks and debris for visible sources of heat or structural damage. Paintings remain the guide for the original furniture.

## D-541 - Fallen staff as inert, weighted room meshes

Two poses use the existing clinical staff rig. Bake static meshes and place them in the editor as dynamic scenery. They have no enemy controller, attack, loot or reanimation. Keep the original poses through contact. The deterministic room simulation uses the model outline and a small collision core against walls. For a table pose, the authored tabletop supports upper contact points, and the feet stay on the floor. A displaced body can leave the support. A full jointed ragdoll would need separate joint constraints and persistence.

The examples weigh 76 kg. Editor mesh weight remains adjustable. Check body placement against doors, clues and attack lanes. Preserve the order of previously saved dynamic meshes when adding a new one.

## D-542 - Tank Room sidearm locker

The armor bay comes first on the path from the opening tank. Either suit transmits the wireless ID. Use a placed item ID for both the interact and pickup events so other handguns stay independent. Block the ordinary pickup prompt while unarmored. Keep the case closed until the player accepts the item. On pickup switch the live mesh to its empty, open look. This preserves saves, item glints and the standard inventory prompt. Use the existing editor mesh states and events for other lockers.

To reuse the case on a worktop, place the locker at surface height with its front facing the player. At yaw 90 the sidearm offset in metres is (0.005, 0.073, 0) and its yaw is -8 degrees. Reserve 0.5 m of vertical space for the raised lid.

## D-543 - Noor's knowledge after waking

Noor wakes with combat reflexes and no personal memories. This supersedes the earlier wording about getting her armor back. Let her notice the suit and guess what it might do. Ground directions and names in visible evidence, especially when an optional document can be skipped. She can recall what she has experienced since waking. Check both room events and shared strings when writing prompts.

## D-544 - Reusable message displays

Store the optional sender, subject and summary with the read action. The full message remains in its text field and a PIN never needs to be baked into the model. The editor adds an ordinary mesh and a matching event in one undo step. A material named `Duty display` accepts a one-frame display per instance in Godot. Notes use the subject when available. Legacy notes and read events retain their existing fields and behavior.

## D-545 - Fast per-room dimming

Use the editor's In-game brightness slider for a uniform dimmer after lighting and reflections. A value of 80 scales the composed view by 0.8, including characters and visible fixtures. Dialogue, HUD and door transitions stay unchanged. Omitted values default to 100. Save to refresh the running debug room. The exported room carries the same value. This control does not affect camera layout, source light energy or depth. Use Blender for changes to light direction, contrast or individual fixtures.

## D-546 - Fallen staff joint motion and body contacts

Keep one loose body for mass, movement blocking and combat queries. A hit or shove releases the authored pose into a 60 Hz joint solver anchored to the pelvis. Joints collide with the room outlines, floor and assigned tabletop. They do not register individual combat hits. Store the resulting joint positions with mesh_at. No enemy AI runs. Rebuild the flat skinned staff rigs with `blender --background --factory-startup --python scripts/tools/staff_poses.py` from the repository root. Run `python scripts/tools/contact_foley.py` with NumPy to rebuild three body strikes and a softer landing from the existing recordings, seeded noise and a synthesized thump.

## D-547 - Dead enemies stay in the room

The director wants dead enemies to remain and react physically. Finish the death or kick fall clip, including floor recoil, then give its final pose to the joint solver from D-546. Keep the predicted landing centre. Bodies can move under impacts and play flesh or metal sounds. They leave walkable routes open. Temporary knockdowns retain their recovery and VR holograms still fade.

Save the body transform, joints and inspection identity per room. On return, rebuild scenery separately from combatants so it cannot attack or repeat death events. Leaving mid-fall restores the final pose. A relay in the same room records deaths without firing exit triggers. Older saves have no recorded poses for past kills.

After changing a rig or fall clip, run Godot with `--headless --path . --script res://scripts/tools/bake_fallen.gd` to rebuild `assets/models/anims/fallen.json` from the game rigs.

## D-548 - Contact during enemy falls and recovery

The director wants sound and slight displacement even during damage immunity. Test melee and missed shots against a body segment that lengthens through the fall and shortens through the rise. Use the current position during shotgun flight. A protected contact uses the flesh or metal impact sound and the existing 6 cm collision-limited nudge. Keep damage, follow-up counts and recovery timers separate. Preserve valid gun targets and leave landed ragdolls to their own physics.

## D-548 - Walk-through PVC curtains

The Decontamination washbay uses an editor-placed `pvc_strips` mesh. Each strip bends independently around nearby standing characters, then swings back. Keep the curtain out of combat collision, pathfinding and baked depth. Fade out the strips when a fixed camera is within 0.7 m of the curtain plane. The support stays in place. See the room BACKDROP.md for source and bake commands.

Each strip uses eight spring-driven links interpolated over 32 mesh spans. The PVC shader diffuses the opaque screen pass through the moving strips so characters and scenery behind them blur together. Keep gaps clear and retain depth testing for actors in front.

## D-549 - Blackout lighting and room reviews

Use twin work lights from Blender Art and matching editor point lights for a dark corridor with working portable lamps. The industrial profile's broken_lights coordinates locate dead fixtures and glass, and disable built-in emission. See lz_corridor/BACKDROP.md. Keep moving silhouettes in Godot. Wall shadow contrast (wall_shadow_gain, default 1) scales the existing shadow catcher on vertical surfaces independently of floors. B4 east uses 2.4.

At room sign-off show static, side-by-side in-game shots of each camera in traversal order. Capture the old views before changing the room and show new angles separately when they lack an earlier counterpart.

## D-550 - Room lights and sky fill

The corridor uses room lights for character shading, with 5% of the usual sky ambient for readability. An explicit sky_fill (0 to 100 percent) turns off the camera rig and neutral sky reflections. Keep room panorama material passes. Omit sky_fill to retain the previous studio setup in rooms pending review. This is a live setting and needs no backdrop bake.

## D-551 - Medbay isolation ward

Use Act I wall panels and flooring. The nursing side supplies the light, with 5% sky fill. The industrial profile's powered_from_z separates working fixtures from the failed bed bank. Keep the clear PVC variant in the live scene so it can move and clear the reverse camera. The two prone aisle enemies wake at the bed screen independently of the cabinet worker. See assets/rooms/lz_medbay/BACKDROP.md for the rebuild steps.

## D-552 - Medbay encounter and reverse view

Keep only the two prone enemies between beds. Remove the cabinet ambush from D-551 and retain the drug cabinet puzzle. Clear vinyl uses symmetric camera fading so it remains visible from both ward cameras. The heavy decontamination curtain retains the longer reverse fade.

## D-553 - Cafeteria lighting and lunch debris

Keep one low-output aisle light, the warm counter and clue lights, and a red vending light. The red fault emitter adds intermittent sparks and light to live actors over the fixed spill. Use failed_fixtures for individual broken fittings without disconnecting the other circuits. Fallen chairs are movable variants of the same mesh. Keep meal details in the room compiler and the chair bake instructions in the room's BACKDROP.md.

## D-555 - Freeze the skeleton for shadow trails

Player focus and AlterEgo steps share the original meshes and skins with one frozen skeleton per source rig per afterimage. Sampling bone transforms avoids baking every vertex on the game thread. Keep the existing trail timing, tint and fade.

## D-554 - Kitchen equipment and damaged privacy screen

Keep the south wash station and island as editor collision geometry. Use the same room compiler for both views and project appliance details onto their specific faces. The torn screen uses the light PVC simulation with trimmed geometry and retains the original UV distances for bending. Bake instructions live in the kitchen BACKDROP.md.

## D-556 - Fighting stance release distance

Keep facing the current opponent out to 4 m so the hero can back away further during an exchange. Stick switching stays at 3.3 m.

## D-557 - Morgue examination lighting

Anchor the two articulated surgical lamps to the saved postmortem_1 and postmortem_2 lights so the room and live characters share their light positions. The northern table carries a sealed shroud in both drawer states. C-03 remains a separate scripted encounter. See assets/rooms/lz_morgue/BACKDROP.md for the bake.

## D-558 - Continuous attacks during enemy recovery

Remove the idle wait after the fall clip and the two-hit targeting limit. Either melee button sweeps through the first half of the rise when no standing opponent is in reach. A committed sweep can finish across that boundary. Keep the 6 cm collision-limited shove and first-hit ground health. With integer health, every ten further hits during that recovery remove one HP, including gunfire. Preserve authored sleeping enemies and floor recoil.

## D-559 - Expand both music rotations

Append Neon Shadows 1 and 2 to exploration and Neon Kill 1 and 2 to combat. Keep existing transitions. Encode each M4A with FFmpeg -vn -map_metadata -1 -c:a libvorbis -q:a 5 and set playback gain for a mean of -26 dB using volumedetect.

## D-560 - Shuffle exploration and combat separately

Shuffle at startup and after all four tracks finish in each rotation. Exclude the previous track from the first slot of the next round. Preserve progress across room changes and interruptions. Event and training overrides do not consume a turn.

## D-561 - B4 power cores and service column

Use Power Core and power core array in the player interface. Retain fuse, fuses and fuse_box internally for saves, old events and inventory stacks. The east entrance faces the solid side of the column. Camera C reveals the live three-stage array from the west. Switch the backdrop and live lighting together on the third insertion. See assets/rooms/lz_generator/BACKDROP.md for source and bake steps.

## D-562 - Encounter and simulation music

Born Twice accompanies the Tank Hall reveal and The White Reflection the checkpoint reveal, including resumed fights. Warm up, Combat and The One use Override (both sources are identical). Glitch uses Fatal Exception. Use the D-559 conversion and level settings.

### D-562 update

The corrected second Override is distinct. Assign it to The One and keep Override 1 on Warm up and Combat.

## D-563 - B4 stairwell transfer bay

Keep the lift and corridor thresholds and camera zones in the editor. Frame the shaft from under the north landing and look down from the gallery in front of the hook. The broken flight, exposed machinery and rubble are compiled with the room depth. Rebuild the hook with `forma eval --strict --scene --out scripts/room_art/library/hoist.glb scripts/room_art/library/hoist.forma`. Run `python scripts/room_art/batch.py --job shaft05 --final lz_stairwell` then install through Room Art. The powered variant uses the generator's cool light conversion in both Cycles and Godot. Leave the cold haze active when the sparks stop.

## D-564 - Carrier Down on Signal Lost

Play Carrier Down once when the iris cinematic ends or is skipped, during the black Signal Lost card. Set the cue in the Library's cinematic-end event. One-shot music pauses the current track and returns to normal selection on completion. Relay wake cuts off any remaining cue. Encode the opening 1.5 seconds of the supplied recording as Vorbis quality 5 with a 0.18-second tail fade and a playback gain of -7.6 dB for a mean of -26 dB.

### D-564 update

Start the full Carrier Down recording at the beginning of the iris shot and carry it through to the Signal Lost card. The Library's Signal Lost event sets the cue length to 16.75 seconds, measured from cue start. Skip the shot with Interact and press it again on the card to cut the cue and wake early. Waiting through the cue wakes Noor automatically. Use Vorbis quality 5 and -11.5 dB playback gain for a mean of -26 dB.

## D-565 - Ground sweep pushback

Sweeps push a downed enemy up to 30 cm per hit. Apply half during hit-stop and ease out the rest, limited by the prone body collision shape. Gunfire and incidental contact retain the 6 cm nudge.

## D-566 - Double ground sweep pushback

A sweep now moves the body up to 60 cm, split equally between impact and slide. Keep the collision limits from D-565.

## D-567 - Shared pushback throughout knockdown

Use the same 60 cm collision-limited shove for all registered impacts while falling, down or getting up, including gunfire, incidental body hits and kip-up strikes. Keep standing reactions unchanged.

## D-568 - Sweep weight and recovery counters

Keep the rotating sweep at 60 cm and use 30 cm for other impacts during knockdown. A struck enemy can begin a counter on the tick its stand clip finishes. Clear the old attack cooldown and hesitation, prioritise a counter over dodging, and retain reach, facing, visibility, move reuse and group attack limits.

## D-569 - Noor crouching hammer fist

Against a nearby downed target, Punch crouches for a right hammer fist and Kick retains the rotating sweep. Resolve the same choice at a queued chain link. Keep standing target priority, the 1.30 m selection radius and the existing shared recovery damage. The fist closes to 70 cm, pushes 30 cm and has 20 startup, 3 active, 22 recovery and 9 hit-stop ticks. Tune these in Combat.

Bake from the repository root with `& C:/dev/Blender/blender.exe -b --factory-startup --python-exit-code 1 -P scripts/tools/hammer.py`. Append `-- temp/hammer` for pose renders. The two director-supplied FBXs under assets/source/anims provide the crouch and rise. Sample the shared rig, blend at the bottom, rotate the torso, solve the right arm against the wrist path and curl the glove. Import hammer.glb at 60 fps to keep the impact pose at tick 21.

## D-570 - Overhead hammer fist and contact timing

Noor starts and finishes in guard. Retiming the supplied crouch lets her load the shoulder, turn through the waist and plant before dropping her right fist. Solve both arms and roll the striking forearm while keeping the wrist aligned. Map Blender frame 1 to game tick 0 so the 45-tick clip reaches contact at tick 21. Keep the existing hit window, pause, damage and pushback. Rebuild with the D-569 command.

## D-571 - Synchronize the hammer fist with the crouch

Peak shoulder-to-wrist extension, lowest knuckle height and lowest hip height coincide on tick 21, the first active tick at default timing. Trim the settling dip from the start of the rising clip so recovery follows impact immediately after hit-stop. The bake checks all three extrema. Damage and combat timings stay unchanged.

## D-572 - Keep the legs driving through hammer contact

The crouch FBX already slows at the bottom. Easing its playback a second time left only 1.3 mm of hip travel in the last tick. Compress those final samples so both knees continue folding into tick 21. Check for at least 3 cm of final hip descent in the bake, alongside the existing contact checks. Keep the attack window and damage unchanged.

## D-573 - Left hammer fist and turning recovery

The six director reference poses and direction correction supersede the right-handed strike in D-569. The left arm starts high and wide on Noor’s left, extends forward, drops across to her right and continues in a circle. The lead left boot supports a clockwise turn viewed from above. The trailing right leg swings around and takes the weight before the left boot resets. Keep the impact at tick 21, the existing standing timing and the original gameplay facing. The Blender bake checks the hand path, knee drop, planted foot and turn direction.

## D-574 - Continuous hammer fist

Start the clockwise pivot during the downswing and carry the trailing leg around through contact. Use a smooth wrist path with no stop overhead or at the bottom. Keep peak extension and the deepest crouch on tick 21. Default hammer hit-stop to zero in the game, Combat panel and training preset, including lethal hits. The rotating kick keeps its existing timing.

## D-575 - Low left backfist replaces rotating hammer fist

Use the single low blow in the director’s 1.mp4 as a motion reference. Noor steps wide, folds the left forearm across the chest, strikes low and rises without spinning or kneeling. Lower the contact point for a prone opponent. Keep the hammer animation and timing keys for compatibility with existing training presets. The D-569 bake uses the two existing crouch files and requires no video. Checks cover boot placement, elbow clearance and full extension at tick 21.

## D-576 - B3 North laboratory breach

Use the editor lights and low sky fill for both actors and baked scenery. Keep the low view from the lift, with a tighter east shot for the clinical staff encounter. The maintenance trail and glass are local to the incident. The cart's contents and collider follow the triage_cart prop. The observation opening spans five north wall panels and the lab behind it is scenery only. Refitting that wall requires updating north_b3.py and the opening in industrial.py.

Rebuild the shelf with `forma eval --strict --scene --out scripts/room_art/library/triage_tray.glb scripts/room_art/library/triage_tray.forma`. Bake with `python scripts/room_art/batch.py --job fracture03 --final lz_north_b3`, install through Room Art, then refresh reflections with `python scripts/tools/room_env.py lz_north_b3`.

## D-577 - Shotgun damage and grounded combat timing

Two slugs ended VR duels too quickly. Halve shotgun damage against Alter Egos (including Uber), capoeira fighters and boxers in all rooms. Keep ordinary targets, other weapons and close knockdown force unchanged. The checkpoint fight now needs a reload with the default shotgun.

Drive the shared hero-body get-up from the landed fall pose across the full recovery timer so enemies cannot appear upright early. Hold the ground punch at clip tick 23 for six ticks before rising. This keeps impact on tick 21 and lets the opponent continue recovering.

## D-578 - Rear knee placement on the ground punch

Keeping both heels down pushed the right knee sideways at impact. Plant the left boot and pivot on the right toes so the knee drops beneath the hip. Preserve the contact frame and D-577 hold. Rebuild assets/models/anims/hammer.glb with Blender -b --factory-startup -P scripts/tools/hammer.py.

## D-579 - B3 shaft sightline

Supersedes D-576's laboratory. The Lowtide lift shaft shares the north corridor boundary from local X 0 to 4 m. Keep the four-panel opening inside that span, from 0 to 3.2 m. The ropes, guide channels and counterweight are static scenery. The inspection lamp spills onto the corridor from the header and the amber light belongs to the shaft's east wall. Preserve the broken pane and use the D-576 bake process with job hoistway3.

## D-580 - F3 enemy practice toggle

In debug builds, F3 protects living enemies in the camera view from combat damage, including ground and recovery hits. Keep reactions, knockdowns and recovery for repeated animation testing. Recheck visibility each tick and keep the toggle across F10 alongside F4 and F6.

## D-581 - Restore Alter Ego and Uber Ego ground attacks

The shared one-tick landing left no time to punish a knockdown. Restore half a second on the floor for the Alter Ego family, scaling the 30-tick window by enemy tempo so Uber Ego keeps the same opportunity. Fit the recoil through clip tick 90 into the 70-tick fall so the boots settle before the hold. Reverse from the same pose. A low hit still starts recovery or an eligible Uber Ego wake-up kick immediately.

## D-582 - Faster ground punch with heavy feedback

Compress the wind-up from 20 to 12 ticks. Tick 13 reaches baked frame 21 at maximum extension. Use heavy sound, shake and rumble plus five ticks of hit-stop on contact. Keep the six-tick follow-through hold and the existing ground damage rules.

## D-583 - Axel lands before the fall clip ends

Axel's back reaches the floor around clip tick 104. At double speed, stop the shotgun lift and travel on tick 52 and play the rest of the 78-tick knockdown on the ground. Keep the original recovery and full KO playback.

## D-584 - Observation uses a surveillance wall and central control island

The north console keeps the coolant clue, log and Blodex. Opaque monitor banks replace the tank window. The island and racks are blocking editor props, with matching Blender geometry in observation.py. Keep the operator, chairs and cooling haze in Godot. Rebuild both views, art depth and the door portrait together. Remove obsolete glass layers when retiring a window because runtime discovery uses filenames.

## D-585 - Staff dorms use two aisles and a cross passage

Keep the West B3 entry and sealed shower shutter at the map anchors. The long walls carry double berths and lockers. Four central cots leave a gap through the patrol route. The west locker is the only one with Pell’s note. Camera D covers the shower approach where the bunks obscure the shutter from the long view. The blocking footprints, lights and encounters live in lz_dorms/spec.json. The dorms Blender module builds the furniture and lighting fixtures from that layout. See the room’s BACKDROP.md for source artwork and rebuild steps.

## D-586 - Current room and unfinished rooms on the facility map

Highlight the current room in teal on both maps. Show one gold question mark for remaining pickups, dropped items, unread journal notes or unresolved map goals in a visited room. The compact map omits badges that cannot fit clear of the player. Derive progress from current and saved room state when opening the terminal or changing floors, so no additional save fields are needed. Use existing map_goals for the tower keypads, lift, lockdown and cooling puzzles.

## D-587 - Two rows of five inventory squares

The terminal separates the equipped gun and melee slot from storage. Stored guns share the grid with keys and supply stacks. The shotgun occupies two adjacent squares and the handgun one. Pack wide items first to avoid fragmentation. Check swaps and shortcuts against the space available after removing the incoming weapon. Keep the existing gear and belt save records and derive card positions from them. The Library size field also controls stored guns.

## D-588 - Distinguish dropped items on the map

Show a purple down arrow for rooms with recoverable drops, independently of the gold question mark for original pickups, unread notes and unresolved goals. A drop in the open terminal updates both maps. Retrieving the last drop removes its arrow.

## D-589 - Noor costume 1 holster panels and bandana seam

After exporting the original kunoichi rig with split_parts.py and its cloth definition, run python scripts/tools/noor_trim.py assets/models/characters/kunoichi once on the fresh exports with NumPy installed. The mesh pass remaps the stray holster imprints onto clean material from the same atlas. It stitches the bandana at the single-point join, matches the spring weights across the seam and widens the fabric before the torn ends. Apply to the complete model and split parts together. The original source rig and shared texture maps stay unchanged.

## D-590 - PVC curtain impacts and close cameras

Keep the vinyl visible at close range, including the reverse washbay camera. Reduce opacity to a minimum of 38% of the usual setting. Apply one local impulse per melee contact window and use the shot travel distance to stop ripples beyond a target. Curtains remain passable and do not absorb damage.

Red floor blood uses the same colour through the mask and fades by opacity to prevent a bright outline. Oil and neon retain their distinct edge colours.

## D-591 - Preserve Noor’s original bandana width

Supersedes the widening in D-589. The trim pass replaces the pointed join with a continuous ribbon at the original width. The moving row shares vertices and uses one set of spring weights across the bend. The build command is unchanged.

## D-592 - Armory storage and live equipment

Use one editor interaction per double locker in lz_armory. All four report high-security locks. Keep stored weapons inside the mesh panels and the only loose shotgun in the pickup system. The movable stands use a shared silhouette model. See assets/rooms/lz_armory/BACKDROP.md for the source and build steps.

## D-593 - Relative pickup and inspection size

Use the cube root of the longest model dimension relative to 0.85 m, clamped to 50–100% before dialog zoom. Preserve the rotation-safe diagonal limit. Inventory thumbnails retain their own framing.

## D-594 - Washbay data core dock

Mount the dock on the east wall by door B4. Keep the existing data_case state keys for saves. The fingerprint prompt releases the red tabs. Declining pickup leaves the green tabs open and the cartridge available. Rebuild with python scripts/tools/data_dock.py after replacing the housing or cartridge.

## D-595 - Terminal body damage display

Use the forward idle0 pose for the armored portrait and the unarmored rig's own idle. Show cosmetic injury rings anchored to joints at 99, 75, 50, 30 and 15 percent health. Orange turns red after losing another 35 percentage points or entering danger. Healing clears the rings. No limb damage is stored.

## D-596 - Animated passage through fixed meshes

A fixed mesh state with passable enabled releases the base footprint and any additional blocking polygons. The model stays visible and can play its animation. Movable bodies keep their physical footprints. The security cell uses this setting on its open state. Its sliding gate remains in the same room and uses the existing saved mesh state. See assets/rooms/lz_security/BACKDROP.md for the build steps.

## D-597 - East B3 evacuation route

East B3 shares the corridor work lights and reduced ambient fill. Keep the evacuation path open between the three doors and place the collapse at the existing southern collision edge. Camera C stays close at Security. The room spec owns portable lights, obstacles, sparks and dust. The Blender pass adds damaged fittings and fractured slabs. See assets/rooms/lz_east_b3/BACKDROP.md.

## D-598 - Leaking return pipe and local reflections

East B3 replaces the portable lamps in D-597 with cold overhead fixtures. The rupture emitter uses the reusable pipe_leak preset. Export the visible water surface in the same ray pass as camera depth and install cam_*_reflect_runoff.png with the art. The existing editor reflection controls and game mirror shader handle actors. Dry tiles retain their original finish.

## D-599 - Washbay vinyl stains

Only wash_barrier uses the generated wash_blood.png mask. Project the two palm prints and lower spray in metres before bending the vinyl so each strip carries its own section of the stain. The source mask is black on white, with blood colour supplied by the PVC shader.

## D-600 - Power Core pickup model

Use the director’s fuse model for the `fuse` inventory item at the previous pickup height of 0.394 m. Retain the model’s centered pivot and embedded textures. The cabinet bake supplies the installed cores used in the generator’s power stages.

## D-601 - B4 hall lighting and finishes

Retain the five saved views and the existing freight, body and gameplay routes. Use the red cargo tube, neutral corner and amber office light to distinguish the two branches. The hall finish keeps sealed floor tiles separate from the more distressed service corridors. See assets/rooms/lz_hall/BACKDROP.md for rebuild notes.

## D-602 - Frosted pharmacy cabinet

The medlock fitting uses six recessed shelves of modeled cartons and capped vials behind two rough transmission panes. Keep the existing exterior hardware, interaction volume and keypad puzzle. The contents are static scenery with a fixed layout seed. Rebuild lz_medbay with scripts/room_art/batch.py --job medsFogFinal --final lz_medbay, install through editor/server/src/installArt.ts and refresh room_env.py.

## D-603 - Medical supply cart model

Use the director’s medical supply cart for the shared `med_cart` prop. Fit its width, height and depth to 0.70 × 0.95 × 0.45 m and center the pivot on the floor so the model matches the existing room placements and physics dimensions.

## D-604 - Office overlooks the central atrium

The west window in lz_office overlooks a sealed B4 atrium carved from the unused air handling zone. Keep its outline and adjacent plant in world.json and map_act1.py. The atrium view and Orison prints use the director's supplied office plates. The desk faces east, the lounge shares the south wall with the Hall door and the east bookcase has an open bay for Blodex. See the office BACKDROP.md for rebuilding the art and desk masks.

## D-605 - Office chair and cardboard box models

Use the director’s office chair and cardboard box for the shared `office_chair` and `cardboard_box` props. Fit the new models to their previous bounds on each axis, center their floor pivots, and keep their original facings and textures.

## D-606 - Plastic chair model

Use the director’s 10,006-triangle model for the shared `plastic_chair` prop. Fit its bounds to the earlier model, keep its facing, and center the floor pivot to match the saved room placements.

## D-606 - Ease visible facing through hit reactions

ActorView and ZombieView share FacingBlend. Keep the simulation facing authoritative for push, attacks and fall placement. Blend the pose over 85 ms and ease abrupt facing changes along the shortest arc. A standing rear hit shows 75 ms of recoil before turning. Falls align sooner. Hit-stop holds the turn and focus slows enemy turns. Leave continuous steering and active firearm aiming responsive.

## D-607 - Barrel model

Use the director’s barrel for the shared `barrel` prop. Match the earlier model’s dimensions and center the pivot at floor level so the mesh fits the saved placements and cylindrical physics body.

## D-608 - Trauma kit and gauze

Replace the `trauma_pack` clamshell with the director’s trauma bag and scatter three rolls, loose gauze and two folded pads around it. Preserve its room IDs, nonblocking placement and floor pivot. The upright bag is 0.394 m wide. Rebuild with `blender -b --factory-startup --python-exit-code 1 --python scripts/tools/trauma_pack.py` from the repository root, then import in Godot.

## D-609 - Specimen carrier model

Use the director’s open case, spill and tray for the shared nonblocking `specimen_carrier`. Scale it uniformly to 0.716 m wide, center its footprint at X 0.161 m and Z 0.147 m relative to the existing pivot, and align its base to Y 0. Limit its larger textures to 2048 px. The evacuation prop bake supplies the dispatch board.

## D-610 - Specimen carrier visibility

Increase the D-609 carrier scale by 20 percent to 0.859 m wide around the same floor-level footprint center. Lift the sRGB base-color channels with a 0.78 power curve and multiply metalness by 0.55 so the tray and case pick up more diffuse room light. Keep the saved placements.

## D-611 - Specimen carrier splatter

Remove the fused tray and lower the surviving case and vials to their support surface. Embed a red emissive splatter and soft halo 3 mm above the model’s base. It sits on the floor in East B4 and the Morgue and on the existing counter in Observation. Move the East B4 placement 0.28 m away from the wall so its backdrop depth leaves the spill visible. Rebuild with `python scripts/tools/specimen_carrier.py` from `assets/source/props/specimen_carrier_tray.glb` and reimport in Godot.

## D-612 - B4 service bay overhaul

Use the service bay's central compressor and suspended manifold as the landmark. The editor owns its rotated footprint, the rolling trolley, jack, bench and cabinets. Keep the bolted Hall shortcut, working East B4 passage and sealed pump shutter. The downed worker is at the bench and the magazine is north of the shutter. Camera B frames the hoist and bolt together. Camera A covers the entrance from above the bench. See assets/rooms/lz_service/BACKDROP.md for source and rebuild instructions.

Camera C covers the rear workbench. The two aisles switch at different distances because the compressor obscures the player on the west approach in B.

## D-613 - Lab access card artwork

Give the Lab Keycard item the director’s clipped badge and project the supplied Vance artwork onto the two planar faces. Preserve the edge and clip material, 90 mm card width and flat pickup framing. The existing generic card asset serves the other card IDs. Rebuild with `blender -b --factory-startup --python-exit-code 1 --python scripts/tools/lab_access_card.py` and reimport in Godot.

## D-614 - Handgun sight and Danger light bar

While aiming the handgun, project a white-core red beam from the under-barrel attachment using the final wrist pose. Fade with distance and mark the nearest room surface, model, vinyl link or animated body proxy. Hide during reload. This sight does not change ballistics.

The DualSense light bar follows the two existing heartbeat impacts in Danger. Use mode bit 8 for dim red between flashes, independent of trigger settings and combat rumble. Rebuild with native/dualsense/build.cmd.

## D-615 - East B4 chilled-water return

Give the route between Service and the generator a failed coolant repair. Share the East B3 rupture geometry and reflection mask bake, anchored on the editor emitter. Keep the cart as an editor obstacle and the bucket dynamic. Use D for the close cut by the leak and preserve B for the approaching worker. See assets/rooms/lz_east_b4/BACKDROP.md.

## D-616 - Bucket model

Use the director’s model for the shared bucket. Fit it to 0.32 × 0.35 × 0.32 m with a centered floor pivot to match the existing placements and physics dimensions.

## D-617 - IV stand model

Use the director’s model for the shared IV stand. Fit it to the previous model’s 1.895 m height and horizontal bounds, with the casters on the floor and centered on the pivot.

## D-618 - Orison corporate eye

Use White Alter Ego’s forehead emblem as the Orison corporate mark. The playable head texture supplies the orbit lines and central pupil. The kneeling cinematic shows the eye horizontally. Use the same geometry for the illuminated checkpoint sign, office posters and Vance’s printed R&D seal. Keep the original illustrations intact underneath. Plain lettering and transit wayfinding can stand alone.

The master is scripts/room_art/orison.py. Run `python scripts/room_art/orison.py` to export library/orison.svg. Rebuild lz_checkpoint and lz_office with the normal final room batch and installer, and the lab card with the D-613 command. Reimport Godot after baking.

## D-619 - Tank Room armor case display

Use the director’s new case shell with transparent blue glass in all three existing states. Show the fitted Armor 1 display before the pickup and swap to the glass-fronted empty case after it. Reshape the fused goggles into the matte cowl for this display model. Keep the case’s existing position, blocking footprint, keypad and pickup events. Rebuild with `blender -b --factory-startup --python-exit-code 1 --python scripts/tools/build_armor_display.py` and reimport in Godot.

## D-620 - Clearer electric-blue armor case glass

Use the same electric-blue pane in the filled and empty displays. Lower the flat tint from 15% to 4.5% opacity and use a brighter emissive rim so the color reads in the Tank Room’s dim light.

## D-621 - Suit II display case

Prepare the director’s Armor 2 model for a later unlock with the Library’s Suit II armor case. Use the same glass, collision footprint and empty look as the Tank Room case. Leave its room and unlock event for a later design pass. The opening case’s Suit II offer remains available as a temporary testing option.

## D-622 - Double-height visitor screening hall

Build lz_checkpoint as a 7 m hall with glazed mezzanines, two walk-through arches, a baggage conveyor and a chamfered security counter beneath the Orison eye. Keep the galleries scenic and use the original ground-floor links and boss trigger. Two west cutaways cover the scanner lane. Preserve the burning obstacle footprint as a wrecked turret, with the console just west of it and an open eastern bypass. Use the saved room and the checkpoint facility compiler to regenerate all six views and depth maps together. See assets/rooms/lz_checkpoint/BACKDROP.md for the rebuild and traversal checks.

## D-623 - Keep the checkpoint exit visible

The queue cutaway removes the west wall, including the lift lobby door. Give the alcove a seventh view from inside the room. Switch before the player reaches the door from either the scanner lane or reception, and retain the original interaction zone and boss reveal.

## D-624 - Noor Costume III texture repair

Bake the face and strap reference onto the supplied Costume III UVs. Treat the front hair locks separately to remove skin-colored projection streaks and keep the hairpin material. Rebuild the 4K albedo and local material-map corrections with `python scripts/tools/noor_costume_3_textures.py`. The fitted texture source is a standalone GLB with the supplied mesh and UV layout.

The built-in imagegen edit used the director’s portrait and this prompt.

> Edit this supplied fictional adult game character reference into a clean front-projection facial albedo source. Keep portrait composition/aspect, face pose strictly frontal, face dimensions and screen-space landmarks (eyes and irises, nose tip, lips, chin, hairline) pixel-aligned to the original as far as possible. Identity is exactly this East Asian woman, with red irises, dark red eyeliner and dark crimson lipstick. Remove only the two narrow foreground strands running across the brows and eyes and down the cheeks and uncover both outer brows, eyelids and cheeks by sweeping side fringe to behind the temples. Preserve the recognizable central part, hairline and hairstyle above the forehead, and retain the ears and choker where visible. Do not shift the face or redesign makeup. Neutralize photographic highlights and strongly directional or hair cast shadows on the face with soft even diffuse illumination, but retain natural pore detail and shading around the eye, nose and mouth. The face is the deliverable area for a texture projector, not a new character design. No text, labels, collage or UV layout.

## D-625 - Noor Costume III v2 texture repair

Bake the clean D-624 face and strap reference and the director’s side-ear reference into the v2 UV layout. Restore the dark front locks independently, keep the hairpin and earpiece detail, and suppress baked streaks on the inward-facing leather. Use a diffuse lip color and a local material roughness of about 0.22 for the gloss. Rebuild with `python scripts/tools/noor_costume_3_textures.py --v2`. Keep the v2 mesh, UVs and 8K albedo size.

## D-625 - Research bypass and clinical finishes

Research keeps both split-door connections and the Observation clue. Put the pressure manifold and gauges in the compiled room, and use the mesh positions for the sockets. The two Forma exports supply raised and lowered live coolant handles. Keep the existing lever IDs so the bypass sequence and saves continue to work. Other rooms keep their own switch models.

Use the director's 25-tile reference on the laboratory floor. Vary tile selection and orientation with a fixed seed, use the joints for subtle relief and keep spills, glass and blood at the incident sites. The wall panels use a smooth finish. See assets/rooms/lz_research/BACKDROP.md for the rebuild steps.

## D-626 - Noor Costume III ear and nape separation

The v2 nape charts include both hair and skin. Separate their texels using the source skin values before grading the hair, and carry the ear reference across the lower concha onto the adjoining chart. This removes the baked dark patch while retaining the hair silhouette. Rebuild with `python scripts/tools/noor_costume_3_textures.py --v2`.

## D-627 - Noor v2 costume 4 texture and material pass

Keep the v2 geometry and UVs. Rebuild with `python scripts/tools/noor_costume_3_textures.py --v2`. The finish pass uses four registered body views for colour and the close-up for facial and chest detail. It limits studio highlights in the colour texture so scene lights drive the reflections. The 4K material map uses separate roughness for black latex trousers, boots, red leather, jacket, hair, skin and lip gloss. The inputs are in `assets/source/characters/noor_costume_4_refs/`. This changes the source model only.

## D-628 - Tank Hall containment shell

Keep all six tank bodies, fluids and occupants in the live renderer. Build the foundations, ceiling couplers, service lines and glazed pipe trench around the live geometry. Preserve both release positions and the sole exit. The south window cuts away with the wall for the aisle camera. The two sides of the Research connection use one split-door builder.

The laboratory and hall share clinical tiles and a panel finish with subdued colour variation across flat faces and heavier wear near the edges. Project marks at work and impact sites separately. See the two room BACKDROP files for the bake and in-game checks.

## D-629 - Suit III on the shared Noor skeleton

Fit the director’s v2 costume to Noor’s 1.70 m bind pose and reuse the articulated gloves for the existing firearm grips. Keep the 75 bones and six swappable parts. The ponytail follows the head. Export a 4K PNG albedo for Godot. Rebuild with the two Suit III commands in `scripts/tools/noor_suit.py`.

Armor offers can set an optional third character folder alongside the alternate folder. Both the keypad unlock and reopening the tank room case offer all three suits. The default suit keeps its masked cinematic. Save the selected folder with the existing costume field.

## D-630 - Relapse knockdown timing

Use the shared Noor body check for the landing pose and the half-second ground window. Relapse and Elder Relapse now settle and rise from the same frame as Alter Ego and Uber Ego. A low hit still starts recovery immediately.

## D-631 - Suit III knee deformation

Subdivide long edges near both knees in the Suit III branch of `scripts/tools/noor_suit.py`. Align the thigh and shin blend with each leg’s bind pivot, spread compression behind the knee and retain depth over the kneecap. Keep the shared skeleton and boot cuffs unchanged. After rebuilding, reimport both legs and the full model even if only their external binary buffers changed.
## D-632 - Tank Hall lateral release

Both Relapses land at their own vessel's Z and face across the aisle, at X = ±1.08 m. Keep these coordinates and yaws on the editable enemy spawns. The live opening, leap, fragments and spill follow the resulting direction. Test both plinths and the card for combat activation. The fluid, glass residue and settling spill remain runtime shaders so the same tanks can drain during the breach.

## D-633 - Point-blank shotgun fall on Noor rigs

Start the shared fall at clip tick 14, near the end of its forward weight shift. Advance quickly into recoil and ease into the existing tick-90 landing pose using the remaining shotgun flight time. Keep the 70-tick launch, damage, ground window and ordinary melee falls unchanged.

## D-634 - Earlier shotgun landing and slide

Noor-based enemies hit the floor at tick 48 of the 70-tick knockback. Play the last 22 ticks of travel at floor height as the boots settle. Keep the swept destination and the full ground attack window after the slide.

## D-635 - Suit III leg silhouette in motion

The fitted mesh carries a fuller taper from thigh to calf. The D-629 split command adds a KneeFlex blend shape to each Suit III leg. The body reads the rotation from the shared rest pose after the skeleton updates and applies each correction independently, capped at 90 degrees. Straight legs retain the fitted shape. The adjustment leaves simulation, bone positions, animation clips and boot placement unchanged.

## D-636 - Freeze enemies with F2

In debug rooms, F2 pauses enemy simulation and animation across all tempos while Noor stays playable. Keep the toggle across F10 and show it alongside F3. Damage protection remains a separate toggle.

## D-637 - Suit III inner thigh and shin contour

Fade pelvis influence out of the inner thigh below the crotch. Mid-thigh vertices were following the pelvis when Noor raised her leg. Reshape the front of the shin below the knee to meet the boot cuff smoothly. Use the D-629 build for both sides. Check the planted leg in profile with the other knee bent to 90 degrees.

## D-638 - Suit III waist taper and material response

Start the outer thigh curve at the waist, carrying belt and holster with it. Taper the boot shafts around the calves without changing the foot positions. Rebuild with the D-629 commands. Use the packed roughness map to keep matte leather out of the training room reflection pass on Suit III. Soften the reflection colour and add a view-dependent highlight on the latex. The existing shine setting controls both contributions. Suits I and II keep their original response.

## D-639 - Act I service rooms and relay access

Pharmacy, Maintenance, North B4, West B3, Server, Lift Lobby and Exit Shaft each have a generated camera study linked in their BACKDROP.md. Keep the studies with the compiler library. Build fixed details through service_routes.py so they share the rendered camera depth. Keep the editor responsible for cameras, lights, doors and live props. Maintenance separates the northeast rest chair from the southwest reconstruction tank and its relay spawn. Keep both approaches open.

## D-640 - Death returns Noor to the starting pod

After signal loss, restore full health and enter the Tank Room at its starting spawn. The room’s relay event plays the existing wake sequence before the relay messages. Continue still uses the synced node. Keep progression, equipment, loaded rounds and existing corpse recovery. Clear enemy kills and remains, reset ambushes and replenish placed ammunition and healing across rooms. Preserve scripted spawn switches and unique pickups.

## D-641 - Decontamination confirmation and Medbay ambush

Use the panel ID to show the decontamination question and choices at the bottom of the picture. Taking the Medbay cabinet Power Core sets med_fuse and wakes both patients together. On return after death, wake the replacement pair if the core was already collected.

## D-642 - Stagger clearance at furniture

Reserve 32 cm behind the enemy’s centre before adding the collision radius during a stagger. Resolve fixed scenery again after contact with loose props. Keep the standing footprint for ordinary movement.

## D-643 - Pipe leaks above reflective runoff

The downward pipe_leak emitters in East B3 and East B4 share one instanced water shader. Compute travel from nozzle height, gravity and speed. Delay the floor spray and expanding rings until the first drops reach the painted pool surface. Keep existing room switches and particle controls.

## D-644 - Maintenance descent to Pharmacy

Use the editor's door_lz_pharmacy footprint to cut the deck and underlay. The fixed ladder continues into a lined shaft with a raised cover, yellow grab rails and a hazard curb. The same rectangle blocks walking over the opening. Use the clear floor directly south for interaction and return from B4.

## D-645 - Wake at the last synchronized healing chair

Supersedes D-640 for the wake location. Death uses the most recently synchronized chair's room and spawn, with the original pod as fallback. The shared relay event plays the wake sequence. Keep progress acquired since synchronization while resetting encounters and supplies. Clear the encounter music override before entering the checkpoint and cancel combat music carryover because death skips the normal room exit.

## D-646 - Supplies on defeated enemies

Roll once on defeat in normal play. A handgun magazine has a 7% chance, shotgun slugs 4% and Blodex 4%. The result travels with the fallen body across visits and saves. X opens the existing pickup window after any scripted body inspection takes priority. Only accepting consumes the supplies. Training, programs and holograms are excluded.

## D-647 - Direct Settings tab and borderless fullscreen

The terminal focuses an editable settings row on entry. Left and right change values immediately. Confirm remains available for controller mapping and actions. Borderless fullscreen uses Godot MODE_FULLSCREEN independently of render size. The preference persists in settings.cfg. Window memory retains the windowed geometry and maximized state while fullscreen is active.

## D-648 - Keyboard bindings and the New Game controls guide

Keyboard Controls lists current physical bindings and swaps conflicts. Save custom keys in settings.cfg. Keep arrows, Enter and Escape available for navigation. Detect AZERTY and QWERTZ by key positions, keep movement under the same fingers and follow the printed M for Map. The mouse adds fixed aim and attack inputs during gameplay.

New Game displays the default bindings for both devices for at least five seconds. Continue bypasses the guide. The generated blank device artwork is assets/textures/ui/control_devices.png. Godot draws the callouts and localized key labels in game/view/start_guide.gd. Keep the 1254 square framing when replacing the artwork.

## D-649 - Containment Officer enemy

The enemy library provides a Containment Officer for room placement. Its rig comes from the supplied kicking FBX, with material maps transferred from the textured GLB. The left hand carries the riot shield by its rear handle and the right hand carries the baton by its lower grip. Both props export with the character and follow the hand bones for every clip.

Use the supplied Sword and Shield Pack for stance, walk, run, baton strike, kick and hit reaction. Retarget the Boxer's fall and get-up for defeat and optional recovery. Gameplay uses the existing melee hit and movement rules. A new encounter can place the officer through the room editor.

Rebuild with Blender in background mode using `--python scripts/tools/build_containment_officer.py -- assets/source/characters/containment_officer/build.json` from the repository root.

## D-650 - Containment Officer shield guard

The shield catches frontal melee and handgun fire within 60 degrees of the officer's facing. The Sword and Shield Pack's standing block and block idle play while he plants his feet and holds that facing for 0.9 seconds. Side and rear attacks reach him during the hold. He is open while swinging and while staggered. A frontal running kick or shotgun slug drives the shield aside into a stagger. Perfectly evading his attack leaves a counter opening through his follow-through.

## D-651 - Officer shield effects and attack contact

Every shield contact absorbs the damage and emits sparks from the shield mesh. A running kick or shotgun slug can still stagger him through the shield and expose him to a follow-up. Flesh impacts still produce blood. Keep the baton opener within the distance its forward step and contact can cover. Both attacks track through more of the wind-up and commit their direction for the final ten ticks before contact.

## D-652 - Chief Garrison's Orison Security Card

The Orison Security Card uses the existing clipped badge mesh with the director's Garrison Level 05 artwork on both faces. Built-in ImageGen straightens the front and back into a matte atlas while preserving the portrait, labels and printed details. The mesh supplies the clip and bevel, and its materials supply the reflections. Rebuild with `blender -b --factory-startup --python-exit-code 1 --python scripts/tools/lab_access_card.py -- orison`.

## D-653 - Defeated officer drops his gear

On defeat, release the shield and baton from the hands and let them settle beside the landing position. They remain floor scenery when the body is restored. The officer's landing and kick-fall poses are baked for the existing corpse system. Rebuild them with `--headless --script res://scripts/tools/bake_fallen.gd -- containment_officer`.

## D-654 - Containment Officer zombie face

Use the director's infected officer concept to turn the face and broken amber visor into a local albedo update. The ImageGen projection follows an unlit orthographic guide taken from the officer mesh. It paints cloudy eyes, grey skin, exposed teeth and dried blood while matching the existing helmet and visor contours. The Blender bake fades the projection around the cheek, throat and helmet brim into the original UV atlas.

Run `blender -b --factory-startup --python-exit-code 1 --python scripts/tools/bake_containment_officer_face.py` to recreate the albedo, then rebuild the officer as in D-649.

## D-655 - Officer baton grip and guard frequency

Seat the baton grip between the right thumb and index finger and turn the guard around the knuckles. The officer covers 70 degrees on each side and can cancel the opening of a swing to raise his shield. He stays committed through contact and recovery, preserving the perfect-evade opening. Set his default health to 24 and make clean point-blank slugs stagger him upright. Frontal hits on the shield still absorb their damage.

## D-656 - Baton placement at the fingers

Follow the director's grip markup by moving the baton toward the curled fingers along the right-hand bone. In the resting stance its knuckle guard sits beyond the glove.

## D-657 - The raised shield stops movement and answers repeated blows

The officer's raised shield has a capsule footprint fitted to the block and hold poses. Noor's movement tests the sweep of her own capsule against it, including rolls and attack steps. She can slide along the shield edge to flank him. The footprint clears when the guard breaks or the shield comes down.

Three closely spaced blocked melee blows trigger a shield bash if Noor is in front and in reach. Light frontal hits still meet his shield during the bash wind-up and cannot freeze it. Guard breaks and flank hits can interrupt the wind-up. The bash can be parried or perfectly evaded and shoves Noor back if it connects.

## D-658 - Fast shield bash and close shotgun openings

Use the opening shield strike from the director's Sword and Shield Pack `sword and shield attack (4).fbx`. Keep source frames 0 through 10 and place the hit at tick 12, about 0.2 seconds into the bash.

A shotgun slug from within 1.8 m forces an upright stagger and opens the officer's guard. The shield absorbs the damage if it catches the slug. The opened guard lasts 84 enemy ticks and lets follow-up hits through. A shield catches longer-range slugs without breaking.

## D-659 - Visible shield recoil

An officer's close shotgun stagger plays a dedicated recoil clip in place of the ordinary impact. The officer recoils with the shield arm out to his side and holds the open pose through the stagger. Use the same clip when a running kick breaks the guard. It starts with frames 0 through 16 of the supplied Sword and Shield Pack impact (2), with the exposed arm pose authored in the officer's Blender build.

## D-660 - Baton contact follows the swing

The officer's baton tests its sweep against Noor's capsule on attack ticks 34 through 42. A swing can connect once. Perfect-evade prediction looks ahead through the same contact samples, and the view seeks to the simulation pose during those frames, including hit-stop. Re-sample the baton after a rig or animation change using `--headless --script res://scripts/tools/sample_officer_baton.gd`.

## D-661 - Officer side carry and close baton contact

The officer carries his shield beside his left hip while ready, moving or striking with the baton or kick. Bring it across the chest for blocks and shield bashes. The shield stays on the hand bone. Cover the full length of the baton from pommel to tip so a close hit can land. The officer's movement, including wall clearance, cannot move his body farther into Noor's.

## D-662 - Only a raised shield stops shotgun launch

A shotgun slug can only be caught if the officer already has the shield raised in the shot's direction. A close blocked blast knocks the shield aside into an upright stagger without damaging the officer. A clean close blast damages and launches him with the standard shotgun knockdown and flight rules. At longer range the usual projectile rules apply.

## D-663 - Relay node model replacement

Use the director’s relay node model for the four existing room placements. Fit the base to the floor at the centre of its 0.864 m square footprint and retain the 1.65 m height and facing. Keep the supplied PBR maps embedded and resize the two 4K maps to 2K for the in-game prop.

## D-664 - Trash can model replacement

Use the director’s wheeled waste container for the existing trash can placements. Preserve the centred floor pivot, the 0.46 m square footprint, the 0.75 m height and the room physics.

## D-665 - Retire unplaced furniture models

Remove the standalone staff bunk variants and the dispatch and booking desk meshes from the Library. The current dorm room uses furniture built for its painted backdrop. Remove the retired model exports, their exclusive textures and sources, and the obsolete draft placements. Keep the unplaced Lowtide pickups and later Suit II display available for future review.

## D-666 - Evacuation manifest and radio replacement

Use the director’s replacement at the three existing evacuation scenery placements. Fit the new assembly to the original footprint and height and put its underside on the floor. Retain the supplied 2K material maps.

## D-667 - Lift keys become access chips

Use the supplied B3 Lift chip for the service lift and the same housing with Mast executive markings for both Act III executive pickups. Keep the existing item IDs and the 0.125 m pickup length. Retain the former mechanical key mesh for the deferred Lowtide tram. Rebuild both chips with `python scripts/tools/build_access_chips.py`.

## D-668 - Supplied Executive Lift chip

Use the director’s finished Executive Lift GLB for both Mast pickups. Fit it to the same pickup dimensions as the B3 Lift chip and retain its original textures. The build tool fits both supplied models directly.

## D-669 - Closed sidearm locker with a blue glass lid

Fit the director’s closed locker to the Tank Room workbench and add a lightly tinted blue pane inside its lid frame. Seat the existing issued sidearm in the new recess so it can be seen through the glass. Retain the original open mesh for the empty state. Rebuild the closed model with `python scripts/tools/build_closed_gun_locker.py`.

## D-670 - Matching open sidearm locker and fitted pistol display

Use the director’s raised-lid model as the empty Tank Room locker. Match the closed housing at its feet and seat the same lightly tinted blue glass in the raised frame. Rebuild both models with `python scripts/tools/build_gun_lockers.py`. Enlarge the placed pistol along the foam tray using per-item display scale and expose that scale in the room editor.

## D-671 - Service room equipment and sightlines

Maintenance reserves pump_skid for the pump motor. Server reserves diagnostic_wing for the terminal desk extension. Both use editor collision footprints and the room compiler builds the detailed assembly at the prop position. Leave the relay chair approach clear. North B4 keeps the dropped dressing and tray on the pharmacy side of the trolley, with light above the cart. See each BACKDROP.md for the matching generated study.
