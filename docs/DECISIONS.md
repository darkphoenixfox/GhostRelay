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
