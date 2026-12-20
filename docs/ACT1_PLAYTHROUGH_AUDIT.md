# Act 1 playthrough audit

## December 20 tester release

The recorded inputs below are historical. The current run reaches the Office at 40 HP, relays once and ends back in the Tank Room. The progression tests pass, but a fresh complete controller run is still needed. Pay particular attention to early combat pressure.

## Earlier tester build review (D-461 through D-464)

The recorded New Game run reached the evacuation lift and crossed the Act 1 boundary. It visited 29 rooms in 24,707 ticks (6 minutes 52 seconds at 60 Hz), fired six shots and finished with 75 HP and two Blodex. Noor started unarmored. There were no deaths and no in-room camera switches less than 20 ticks apart.

Run `godot --headless --path . --script res://tests/play_lazaret.gd` with Godot 4.7.2 after importing the project. The replay feeds recorded controller inputs into RoomSim at the default pickup delay. It uses no debug equipment, teleports or forced puzzle flags. The route knows the codes, skips cinematics and avoids optional fights. Its time measures simulation ticks. Use [the tester checklist](ACT1_TESTER.txt) to assess first-time clue discovery, aiming and resource pressure with a human player.

### Progression and death

The Lift Lobby map is clear of the crate and points to Security on B3. The Medbay note now identifies Ines so her birthday in the cafeteria connects to the lock. Declining Decontamination leaves the panel usable. Running the cycle no longer unlocks an already open door.

Separate recovery tests covered deaths during the Medbay, Kitchen and Morgue fuse hunt, repeated deaths, a full belt, partial stack recovery and saving and reloading drops. The remaining quantity now survives a partial pickup. The death close-up plays after the fade and can be skipped. Keep the starting tank as the B4 recovery point for this test. Each fuse site is three or four doors away and collected fuses persist. Record any cases where that return trip feels excessive.

### Cameras and scenery

Reviewed 83 camera views. The 0.20 m grid audit sampled 32,912 collision-cleared positions and camera combinations. Every sampled cell had coverage and no valid sample hid both the head and torso. Two Pharmacy doses were obscured by shelving. Both are now visible on top. The final reach scan found no missing doors or interactions. Samples cannot rule out limb clipping, moving obstructions or awkward cuts on other paths.

Ten rooms now use evacuation paperwork and abandoned equipment from the Library. The new scenery has no pickup glints or collision footprint.

### Performance and package checks

On the RTX 5080, the 83-view sweep measured median room setup at 521 ms before and 376 ms after preloading and the scenery pass. Median camera setup within a room was 1.12 ms. The final sweep reached about 3 GB of GPU memory and 86 draw pipeline compilations. These are local measurements and include cache effects.

In a separate opening replay the median gameplay frame took 16.7 ms at 1080p and 51.9 ms at 4K. Other applications were using about 13 GB of video memory. The two 1080p room handoffs still spiked to roughly half a second and cold cinematic startup also stalled. Retest on an idle GPU before setting a 4K performance target.

Both ZIPs passed CRC and pack checks. The Windows headless test loaded the title. Forced shutdown reported retained intro.ogg playback resources. Check normal menu exit on a tester machine. The Intel Mac executable and permissions were inspected. Launch on Intel hardware remains unverified.

## Earlier audit and balance history

**Follow-up (D-452, D-453)** — Findings 1 and 2 are resolved. Replaying the Security route granted the Lift Key at 100 HP with six doses intact. The unchanged Lift Lobby replay cleared both enemies in 18 seconds with 11 hits from 12 shots and 30 HP remaining. The findings below describe the original build.

**Balance follow-up (D-455, D-456)** — The checkpoint Alter Ego can shadow roll toward the shooter after a ranged slug. The south-entry shotgun replays at 0.5, 1 and 1.5 second request intervals finished in 5.5, 7 and 12 seconds with 100, 92 and 57 HP respectively. Pistol results were unchanged. West B3 now supplies ten rounds before Research and the Armory supplies twenty. The table below records the original distribution.

**Original verdict** — The Lazaret can be completed. Fix the Lift Key inventory conflict and rotated sight blockers before tuning enemy health. The most pronounced difficulty change is between Tank Hall and the checkpoint.

The following sections record the original audit before the fixes above.

## Findings in priority order

### 1. A full belt can stop progression at the Security safe

**Reproduction.** Take the Office keycard, the Decontamination core and the Tank Hall Orison card. Collect one Blodex each from Office, Medbay, Kitchen, Observation, Dorms and Pharmacy. Rest in Maintenance. At 100 HP, enter 1206 in Security. The safe opens but the Lift Key stays inside. Three keys and two stacks of three Blodex occupy all five belt slots. Four or five doses also require two stacks.

Healing is disabled at full health. The belt offers no ordinary discard action. Taking damage and using enough doses to clear a stack allows another attempt. The key is recoverable. A separate retry probe confirmed the safe grants it once a slot opens. The same pressure can affect a late data core pickup.

**Recommendation.** Keep progression items outside the consumable slot budget or retire spent access cards after their permanent unlocks. Preserve the existing save contents. Test both pickup orders, declining the offer, saving, reloading and returning at full health. See `game/rooms/room_sim.gd` under `room_for`, `_quick_use` and the offer action, plus `assets/rooms/lz_security/room.json`.

### 2. Rotated doors can break combat sightlines

**Reproduction.** Enter Lift Lobby from Checkpoint, hold aim, stay still and request a pistol shot every second, reloading when empty. An enemy knocks Noor against the entrance. At approximately (3.619, -0.029) both nearby opponents are alive and alert, but neither has a clear line to her. Lock falls to -1. After 36.7 seconds she has fired 30 times, landed four hits and still has 80 HP. Both enemies remain alive.

`RoomSim.enter` builds sight blockers using the unrotated width and depth. The 90-degree entrance at (3.96, 0) extends inward to x = 3.36. Its intended inner face is x = 3.92. Changing only that polygon in a temporary simulation resulted in 11 hits from 12 shots, victory in 18 seconds and 30 HP remaining.

**Recommendation.** Transform the local corners by the authored yaw before adding a sight blocker. Test shots, lock acquisition and enemy sight from both sides of wall-aligned doors. There are 37 eligible rotated, non-square props across 22 Act 1 rooms, including 30 door props and seven shutters. Only the Lift Lobby stall was reproduced. Other locations need checks.

### 3. The checkpoint is substantially easier with the shotgun

Tests start at 100 HP with armor and stocked weapons. Noor stands still, holds aim and requests fire at fixed intervals, requesting reload when empty. Times include reloads and cooldowns, excluding cinematics. Results are deterministic probes of these positions and inputs, not player success rates.

| Encounter | Weapon | Fire request interval | Result | Shots | HP left |
|---|---|---|---|---:|---:|
| Research from West B3 | Pistol | 0.5 s | Won in 8 s | 13 | 100 |
| Research from West B3 | Pistol | 1 s | Won in 16 s | 14 | 100 |
| Tank Hall at Orison card | Pistol | 0.5 s | Won in 8.5 s | 14 | 100 |
| Tank Hall at Orison card | Pistol | 1 s | Died in 19.7 s | 10 | 0 |
| Checkpoint from south | Pistol | 0.5 s | Won in 7 s | 11 | 100 |
| Checkpoint from south | Pistol | 1 s | Won in 16 s | 11 | 72 |
| Checkpoint from south | Pistol | 1.5 s | Died in 23.9 s | 9 | 0 |
| Checkpoint from south | Shotgun | 0.5 / 1 / 1.5 s | Won in 3.5 / 4 / 6 s | 4 | 100 |
| Lift Lobby from Checkpoint | Shotgun | 1 s | Won in 6 s | 6 | 100 |

Both Relapses have 20 HP. They release together before normal access to the Armory. The 32 HP Alter Ego takes exactly four 8-damage slugs. Moving the checkpoint start forward from z = 1.7 to z = 0.1 still gave a clean four-shot win at one-second intervals. The same advance reduced pistol victory HP from 72 to 44. Waiting at the west entrance did not trigger the encounter at that position. The south test moved into the reveal camera.

**Recommendation.** Decide whether the shotgun should be a reward that trivializes the duel. If the duel should stay threatening, test an evade or reposition after a hit before increasing HP. Play Tank Hall with a partial magazine, melee and evades before changing the pair. Check escape routes with both enemies active.

### 4. Ammunition is concentrated after the hardest stretch

| Area group | Authored enemies | Pistol rounds found | Blodex |
|---|---:|---:|---:|
| Tank Room, Hall, Office | 3 | 20 | 1 |
| Decontamination through B4 power and Stairwell | 12 | 20 | 2 |
| Service Bay and Pharmacy | 2 | 10 | 2 |
| B3 North, Observation, West, Research, Tank Hall, East and Security | 11 | 0 | 1 |
| Dorms, Maintenance and Server | 3 | 20 | 1 |
| Armory, Checkpoint, Lobby and Shaft | 3 | 30 | 1 |

The table excludes the optional Morgue drawer enemy and two powered return runners. Including them gives 37 authored opponents. Cleared rooms can also roll a visitor on return, with a default 20% roll subject to eligibility and spawn clearance. Nine magazines and the loaded handgun provide 100 rounds. The Armory shotgun and three slug pickups provide 24 shells total, 12 available in the Armory itself. Eight Blodex restore up to 50 HP each.

As a comparison, shooting each authored enemy from full standing HP to its first knockdown takes 130 pistol hits, assuming perfect aim and rounding up per enemy. This excludes ground finishes and revivals. Sleepers can be attacked on the floor, melee is available, and many fights can be avoided. The count is a pressure indicator, not a required ammunition total.

**Recommendation.** Test moving one of the three Armory magazines to the Research approach. That maintains the overall supply and reduces dependence on finding the Dorms. Do not add ammunition across the act until the sightline losses are fixed.

## Original route, doors and recovery

- The existing route passed 108 checks. An extended route passed 111 checks including JSON save-state round trips at Server and Maintenance, both Relapses released, and the checkpoint duel won through simulated firing inputs. The final lift reached the next act boundary.
- A 140-check variant skipped the core. The final lift gave the correct B4 hint. Returning through Checkpoint, East B3, Maintenance, Pharmacy, North B4 and West Corridor allowed collection in Decontamination and a successful return. The Pharmacy shortcut had already been unbolted from inside.
- All 62 directed doors have reciprocal destinations and valid destination spawns. A 16 cm floor grid found legal interaction poses for every door and 69 of 70 item or scenery targets across 29 rooms. All listed spawns were within 45 cm of the sampled connected area in their room.
- The exception was the Lift Lobby evacuation map. A 5 cm rescan also found no pose with the cardboard box in its starting position. A kick toward the west wall cleared a valid pose. Move the box away from the map. Its text also places Security on B2 while the playable Security wing is on B3.
- Both relay chairs are on B3. B4 has no intermediate chair before power is restored. Test dying during the fuse hunt and recovering supplies from the starting tank before deciding on another save location.

## Original clue and lock review

| Gate | Available clue or solution | Assessment |
|---|---|---|
| Armor locker | Tank Room phone, 2142 | Direct. Armor is required to leave. |
| Decontamination | Office keycard via Hall | Works. The gas control also unlocks an already unlocked return door. Verify whether the cycle should be optional. |
| Generator | Kitchen fuse, Medbay cabinet, Morgue drawer 2 | All three install correctly. The Morgue log explicitly distinguishes drawer 2 from the dangerous drawer 3. |
| Medbay | Board signed I.O., month first. Cafeteria birthday card for Ines, 17 April. Enter 0417. | Weakest identity link. Use the same name or initials on both notes. |
| B3 lift | Restore generator power with all three fuses | Tested in the powered direction. Both directions unlock together in the event data. |
| Tank Hall | Observation diagram, A down, B up, C down | Starting from default, toggle A and C. The locked pressure door points to Observation. |
| Security | Orison card from Tank Hall | Card pickup triggers the pair. The door checks possession. |
| Security safe | Desk note asks for sealing date day first. Research terminal records 12 June. Enter 1206. | Sound clue chain. Full-belt conflict described above. |
| Armory | Dorm lockers, 3091 | Optional branch. The locker note explicitly names the Armory. |
| Lift Lobby | Defeat checkpoint Alter Ego and use gate controls | Tested with live boss damage. |
| Evacuation | Sealed core and Lift Key | Missing-core recovery tested. |

## Original audit limits and reproduction

The route invokes interactions and door events directly and advances between rooms. Only the checkpoint duel runs live in the extended route. Other encounters are separate fixed-input simulations. The grid flood uses center clearance and samples facing and collision at endpoints. It does not prove continuous movement with every facing or enemy position. Save checks round-trip simulation state in memory. Camera readability, human reaction time, actual menu navigation, controller comfort and real save-file I/O still need a human playthrough.

Local evidence is in `reports/act1-audit`. Run each included GDScript from the project root using Godot 4.7.2 with `--headless --path . --script res://reports/act1-audit/<name>.gd`. The probes extend the project test harness. They alter only isolated simulations and print their measurements.
