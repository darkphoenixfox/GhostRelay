# GHOST RELAY: levels (draft)

The level plan for Acts I to III (D-290), built on the story spine (D-287) and the relay (D-288). Each act is about an hour on a first run. Act II uses the greybox listed in [Lowtide](LOWTIDE.md). The original kit describes an earlier layout.

- **Original draft source:** `scripts/tools/levels/act1.py`, `act2.py` and `act3.py` describe the rooms with the kit in `kit.py`.
- **Generating:** `python scripts/tools/draft_levels.py` writes each room's `spec.json`, its `BACKDROP.md` (what each camera sees) and `ToDo/backdrops/<room>.md`, and places the rooms on the world map. Then `build_room.py` makes the greybox renders and depth. A room edited in the editor afterwards is never overwritten (`.draft` keeps the hash of what was generated). Pass `--force` to overwrite it anyway.
- **Checking:** `cd editor; node --import tsx ../scripts/tools/check_specs.ts` runs the editor's rules over every room, and checks that every door leads to a room and spawn that exist.
- **What is still a placeholder:** `ToDo/` has one file per missing piece (backdrops, models, enemies, music, sfx, comics, effects). `ToDo/README.md` lists the morning review.

## Pacing

An act runs as **explore, find what's locked, fight to the thing that opens it, come back**. Each act has:

- one hub per level, with a few branches off it;
- two relay nodes: one about a third of the way in, one before the act's big fight;
- one or two shortcuts that open from the far side, so a death costs a short walk back;
- three kinds of lock:
  - item locks: cards, keys, fuses, a handle;
  - code locks: a keypad whose code is put together from notes in two rooms;
  - switch locks: levers, valves or a fuse box set from a clue;
- enemies that come back as the act moves on (`off` spawns switched on by a variable), so backtracking stays tense;
- a story beat in a room built for it (the tank hall, the archive, the Choir).

As a rough guide, a room with a fight takes 2 to 4 minutes, a puzzle room 3 to 6, and walking back through a cleared room under a minute. About 20 rooms with two or three visits each make an hour.

## Act I: the Lazaret (29 rooms)

Orison's quarantine lab, four levels underground. The staff turned into Greys at their posts. Orison welded the lab shut from outside. The act ends when the service lift reaches the surface.

| Level | Rooms |
|---|---|
| B4 | Cafeteria, West corridor, Decontamination corridor, East service corridor, Generator room, Hall, Kitchen, Medbay, Morgue, North corridor, Office, Pharmacy store, Service bay, Stairwell (to B3), Tank room |
| B3 | Armory, Orison checkpoint, Staff dorms, East corridor, Lift shaft (up to Lowtide), Lift lobby, Maintenance (hatch to B4), North corridor, Observation room, Research lab, Security wing, Server room, Tank hall, gantry (open to below), West corridor |

**The chain:**

1. **Armor.** The glass phone gives code 2142 for the armor case (existing). The office keycard opens Lab Storage (existing). Decontamination unlocks the way back.
2. **The data core.** It is in a sealed case in Lab Storage. Lab Storage's north door leads to the B4 corridor.
3. **Power.** The B3 lift has no power and the stairs have collapsed. The generator's fuse box needs three fuses:
   - **Medbay:** the drug cabinet's keypad. A nurse's note says the code is "my birthday, month first, I.O.", and a card in the cafeteria wishes Ines a happy birthday on 17 April, so the code is **0417**.
   - **Kitchen:** on the floor, guarded by a Grey brute (the cook).
   - **Morgue:** the clipboard says drawer 2 holds Sgt Pell's effects and the fuse, and warns not to open drawer 3. A Grey bursts out of drawer 3.
4. **Up.** Power restarts the lift and the stairwell gets its lit backdrop. Grey runners now come back to the corridor.
5. **B3.** The tank hall's pressure door needs the coolant bypass. Observation's diagram says **A down, B up, C down** (the levers are meshes). The tank hall holds the first **Relapse**, a Tenant body with your face, and a dead guard's **Orison security card**.
6. **Security.** The card opens the security wing:
   - **Armory:** keypad **3091**, from a note taped in a dorm locker.
   - **Captain's safe:** keypad **1206**. The captain's note says the code is "the day they sealed us in, day first", and the research terminal's log is dated 12 June. The safe holds the **lift key**.
7. **Maintenance.** It has a relay node and a hatch with a ladder down to the pharmacy, a shortcut back to B4.
8. **Checkpoint.** The first meeting with a **Hollow**, plus two Grey guards. The gate opens from its control post once the room is clear.
9. **Lift lobby.** Biobank evacuation mode requires both the lift key and the sealed data core from B4 Decontamination. The lift shaft ends the act and moves you to `lt_subway`.

**Relay nodes:** the tank in `start` (where a new game wakes), `lz_server` and `lz_maintenance`.

**Shortcuts:** the Service Bay unbolts the hall door. The Maintenance ladder leads down to Pharmacy, where the north corridor door can be unbolted.

**Enemies:** Greys (the cyber zombie), Grey runners, Grey guards, one Grey brute, the first Relapse and the first Hollow.

**Story beats:**
- the research log: Orison sealed the lab;
- observation: the minds wouldn't take, and the next one is "a volunteer";
- the tank hall: the Relapse has your face;
- the server room: training data goes up the relay, as Vey asked;
- the dorm photo: "N., her first day".

## Act II: Lowtide (subway greybox)

Only the [subway](LOWTIDE.md) is active. The following 30-room design is retired.

A flooded, neon-lit city in the rain, with towers choked in black cable. Pickers want your clean body, Orison sweepers burn anything from the Lazaret, and Hollows hunt you. The goal is the bridge to the Mast.

| Area | Rooms |
|---|---|
| Station and market | subway (start), Station Road, market (hub), noodle bar (relay), pawnshop, clinic |
| High route | alley, fire escape, coin arcade, rooftops (billboard breakers) |
| Low route | canal, sluice house, Blackwater culvert, cable conduit |
| Waterfront | Ferry Square (hub), ferry landing, harbour hospital, isolation ward |
| Depot | tram depot, depot office |
| Old town | church, crypt, storm drain, Orison post, apartments |
| Way out | server café (relay), cable yard, burnt causeway, bridge gate, bridge |

**The chain:**

1. **Subway.** The lift comes up in the flooded subway, and the stairs lead up to Station Road. Pick up the flashlight before entering the market.
2. **The market's locks.**
   - The canal gate is chained, so it needs bolt cutters.
   - The depot street shutter has no power: the billboards took it.
3. **Bolt cutters** are in the pawnshop. Taking them springs a Picker ambush.
4. **The billboards.** On the rooftops, three billboard breakers (levers) must be set as the market's broken neon sign shows: only **UP, DOWN, UP** still light. Set right, they send the power back to the depot shutter.
5. **The tram depot.**
   - The workshop holds the **valve handle**, guarded by a Hollow stalker.
   - The depot office holds the **tram key**.
6. **The sluice.** The handle fits the sluice valve. The canal drains, and the canal and sluice change backdrop sets. Carry the flashlight through the culvert and conduit to Ferry Square. The church is west of the square.
7. **The church.** The crypt's keypad wants the hymn number. The pawnshop's ledger notes a hymnal pawned "open at 314", so the code is **314**. The crypt is the back way to the Orison post.
8. **The Orison post.** Sweepers are dug in. Cleared, its locker gives the **bridge pass**.
9. **Apartments.** An Orison defector's flat. Its terminal log tells what the training terminal really does: every session trained the Patron's next body, through you.
10. **The tram key** runs the depot's tram to the cable yard (a `move`), a shortcut that skips the old town on the way back.
11. **The bridge gate.** Defeat the captain, ninja and Alter Ego. The bridge pass opens the gate. The bridge ends the act and moves you to `mt_lobby`.

**Relay nodes:** noodle bar and server café. **Shortcut:** the tram.

**Previous implementation**
- The rooftop breakers start down, up, down and must read **A up, B down, C up** (the market's broken neon sign and the rooftop clipboard). They light the billboards (rooftops backdrop `lit`) and unlock the depot street.
- The pawnshop ambush comes when the bolt cutters are taken. The Pickers come back to the market after it.
- Draining the canal sets the backdrop `drained` in the canal and the sluice, and opens the culvert to the church. The water is painted and doesn't block (the kit can't switch a prop's block from a variable).
- The tram runs both ways between the depot and the cable yard. Riding it early reaches the server café's relay node and the locked bridge gate, but the pass still needs the church, crypt and Orison post. The post unbolts the door to the café.


**Encounters** use Axel and Luzia as the main street fighters. Ninjas patrol flanks. Alter Ego guards the gate and Uber Ego holds the bridge. The infected are concentrated underground. The noodle bar and server café are safe.

## Act III: the Mast (17 rooms)

A corporate spire rotting from the inside, its server floors grown over with Greywire. At the top is the Choir.

| Floor | Rooms |
|---|---|
| Ground | lobby, security post, atrium (hub) |
| Offices | elevator hall, offices, boardroom, archive |
| Labs | R&D lab, Hollow vats |
| Servers | server floor (relay), cooling plant |
| Top | Vey's office, roof garden (relay), arena, Choir antechamber, Choir, uplink |

**The chain:**

1. **The private lift.** It needs **two executive keys**:
   - one in a manager's desk in the offices: the keypad code is on the archive's door log;
   - one on the boardroom's Hollow elite.
2. **The archive.** Noor's file: who you were before. This is open in the story, so the note is written to leave it open; see `ToDo/review`.
3. **The labs.** The R&D lab and the Hollow vats: Hollow stalkers wake as you pass.
4. **The cooling plant.** The server floor's Choir door is held shut by heat. Three valves must be opened in the order on the cooling plant's chart.
5. **Vey's office.** The safe holds **Vey's badge**. The code is on the roof garden's memorial plaque: Vey's daughter's dates.
6. **The arena.** The **First Hollow**.
7. **The Choir.** The Patron's core is a mesh that cracks under blows (hit events). The Patron speaks louder the more bodies you have lost (the `relays` condition).
8. **The uplink.** Three consoles are three endings:
   - sever the signal;
   - keep the relay;
   - accept the upload.

   Each one asks first, then plays its ending (a placeholder message until its comic exists) and ends the game.

**Relay nodes:** server floor and roof garden.

**As built** (`act3.py`), refined from the plan:
- **The private lift stops at the labs:** cable chokes the shaft above. The Choir antechamber is the top floor's hub, and the cooling plant unlocks the server floor's heat-locked door up to it.
- **The desk keypad's code is 5527:** a sticky note says it is the manager's staff number, and the archive's door log reads "ACHTERBERG R. #5527".
- **The cooling chart's order is BYPASS, RETURN, PRIMARY.** The wheels read PRIMARY, BYPASS, RETURN from left to right. A wrong wheel resets all three with a burst of steam.
- **Vey's safe code is 6271:** the journal names "the years Lise had, two digits each", and the roof garden's plaque reads LISE VEY 2162 to 2171.
- **Vey's badge opens the arena.** The First Hollow's death unseals the Choir. Eight blows break the core and open the uplink.
- **The Patron's voice** on entering the Choir has four lines, chosen by bodies lost: none, 1+, 4+ and 8+.


## Corruption (all acts)

The Library's events answer the trigger "Player wakes in a new body" with lines that grow stranger as you lose bodies (after 1, 3, 5 and 8). A screen effect is left for the director (`ToDo/effects/corruption_glitch.md`).

## Cameras, light, particles and loose things (all rooms)

- **Cameras** (kit, D-291):
  - A room up to 4.5 m a side has one camera.
  - Larger rooms have one per 5.5 m along the long side, at least two. Each hangs at the viewer's end of its stretch, in alternate corners, looking across but never more than 40° off the room's axis, so no cut is harsh (D-099).
  - A room of 40 m² or more with two or more enemies also has a **fight camera** (D-239): high over the south wall and wide. It is used while fighting in the room's middle.
  - Rooms may place their own cameras instead.
- **Lights:** every room has its own motivated lights: lamps, neon, screens, the vats, fires. The kit adds ceiling lights in the room's tone where a room has few, and a glow in front of every glowing prop.
- **Particles** (the Library's presets: smoke, gas, fire, fire's smoke, sparks) appear only where the scene has them. A fire brings its own warm light. Some are switched by the story: the generators' exhaust when the power comes on, the shutter motor's sparks stopping, the billboards' sparks, the valves' steam, the core's sparks and smoke.
- **Loose things with physics** (D-268, D-341): chairs, stools, crates, boxes, trash cans, barrels, cones, buckets, gas canisters, IV stands and carts. They can be pushed, kicked, shot, toppled, tumbled and rolled, two to six in most rooms, never in a doorway or on a spawn. `check_specs.ts` checks all of this, along with harsh cuts (as warnings), spawns in furniture and spawns outside every camera's zone.
