# Ghost Relay game design

Ghost Relay is a single-player cyberpunk action game. The player explores an authored map of connected rooms, fights at close range and uses items and environmental clues to open routes. See [the decision log](DECISIONS.md), especially D-021 and D-213.

## Story

The director's story spine (D-287). Story work comes after the engine, editor and mechanics, so none of it is built yet. The names still need a name check before release. Acts I to III are the spine; more acts, places and enemy types can be added later.

### World

It is the late 22nd century. **Greywire**, a nanite plague grown from scrambled AI code, fuses dying flesh with failing hardware. Society fell within months. The surface is a lawless ruin. **Pickers** strip bodies for parts that Greywire hasn't touched. **Orison**, the corporation behind the research, sends sweepers to burn anything that leaves its sites. The infected, the **Greys**, wander, many still at the posts they held when they turned.

Under the ruins lies **the Lazaret**, Orison's sealed quarantine lab and the home of **Project Tenant**: a synthetic body Greywire cannot infect.

### You

You are **Noor**, a human whose mind was erased and placed in a Tenant body to test it with a living mind. You wake in the only intact tank with no memory, only combat reflexes. The two shattered tanks beside yours held earlier attempts.

### The relay

Resting in a relay chair heals you and syncs the node. The screen dims, "You lie back…" waits for X, then the upload plays as a comic page at the video's pace: three cuts up your body, the whole picture, and UPLOAD COMPLETE inked (D-327).

After SIGNAL LOST, you wake at the relay tank linked to the last healing chair you used. Before your first sync, you wake in the Lazaret’s starting pod. The wake-up sequence plays again. You keep your equipment, loaded rounds, progress items, notes and puzzle progress. Enemies return and the rooms replenish their ammunition and healing pickups. Continue loads the last synced relay node.

- **Your old bodies stay where they died.** You can find them and take back what they carried.
- **Every relay uploads a little more of someone else.** Corruption builds with your deaths: glitches in the HUD, a voice in the static, notes you don't remember writing. It never takes control away from you.
- **The neural training terminal is the first clue.** Training sends your combat data up the relay as well.

### The Patron and the Hollows

**Halden Vey, the Patron**, funded Orison's research and created Greywire. Dying, they built Project Tenant as a vessel to upload into: a body their own plague cannot touch. The relay nodes are theirs, and so is the distress beacon in your HUD, a lure to bring you up to them.

The **Hollows** are the vessels made before yours. They are immune to Greywire, but the upload failed and left obedient shells, with a blade on each forearm. They serve the Patron. The **First Hollow**, the earliest vessel, herds you up the Mast.

Orison's strike team sealed the Lazaret from outside to keep Tenant from ever waking. Its sweepers now purge anything that comes out.

### Acts

1. **The Lazaret.** Escape the lab and follow the beacon. The Greys here were its staff and guards. Logs reveal that Orison sealed the lab from outside. In Lab Storage you find a sealed data core, the last clean backup of humanity's biological data, and carry it from then on. The rooms built so far belong to this act.
2. **Lowtide.** A flooded, neon-lit city in the rain, with towers choked in black cable. Pickers hunt you for your clean body, Orison sweepers hunt anything from the Lazaret, and Hollows appear. Your goal is the Mast, to recover your memory. A log here reveals what the training terminal really does.
3. **The Mast.** A corporate spire rotting from the inside, its server rooms overgrown with Greywire. At the top is the **Choir**, the Patron's server hall. You recover your name, and see how many of you there have been. The climax: the First Hollow, then the Patron's core, which demands your body.

### Endings

- **Sever the signal:** destroy the Mast's uplink and wipe the Patron. With no more relays, you leave as Noor, mortal and free, carrying the data core.
- **Keep the relay:** cut the Patron out but keep the relay. Whether you are still Noor, an immortal or a new Patron is left open.
- **Accept the upload:** the Patron overwrites you, and Greywire becomes a hive mind with you as its silent enforcer.

The choice is always yours. The more you have died, the louder the Patron's voice is at the end.

**Still open:** who Noor was before (Orison staff, or a test subject); how corruption is counted and shown; drones and lab robots as later enemies.

## Exploration

A new game starts without armour. Fixed camera angles frame each room. Movement follows the screen. Across a camera cut, held movement follows the previous view until release or a turn of more than 45 degrees in under half a second. While a hunting enemy is within 3.3 m, a cut out of the current camera waits 40 ticks, or cuts at once 1 m past its zone. Each camera can change or switch off this hold (D-224). There are no tank controls (D-355).

Approach and face an object to interact. Doors connect rooms through transition sequences. Players can search containers, read messages, use terminals and solve keypad puzzles. Room state carries across visits, including collected items and enemy deaths. Individual enemies can have respawn rules.

Inventory has two rows of five squares. Keys, supplies and stored guns share this space. The shotgun uses two adjacent squares in one row, the handgun one. Equipping a gun frees its squares. Swapping guns requires room for the previous one. The melee slot is separate. A purple down arrow marks rooms with dropped supplies. A gold question mark tracks remaining pickups, unread notes and unresolved puzzles. Both can appear together. In Inventory, Square examines an item and Triangle asks whether to drop the selected stack in the room. START opens Inventory and Back/Share opens Map. Notes and Settings are on the same tab bar. The pickup window waits a second before it takes an answer; the settings menu (Esc or the Settings tab) can switch that wait off, and sets the sound and music volume, how much your clothes reflect the room, and the antialiasing (D-154, D-278, D-342). Press interact three times with nothing to use and you stop to think (D-269). The D-pad holds shortcuts, not walking: in the inventory, D-pad up, left or right puts the item under the cursor on that direction, and in the room pressing it takes a weapon in hand or away, or uses the item. Down is kept for later. A plate at the bottom left shows them (D-346). A weapon or healing item you didn't have yet goes on the first free shortcut by itself, in the order left, up, right; keys don't (D-353).

Placed props can be dynamic: loose things with a rigid body of their own (D-268, D-341). Each has a weight, a shape (box, cylinder or ball) and a material (metal, plastic, wood, cardboard or rubber), set in the editor. A box takes its model's own outline, so a fallen chair lies on its back or its side, not on the box around it (D-343). Its weight sits where its model's surface does, so a top-light thing (an IV stand) tips and rights itself as one (D-345).
- Walk into one and it moves ahead of you, slowing you more the heavier it is. Run or dodge into it and you ram it: a light thing is knocked away, a tall one goes over.
- A blow knocks it by its weight and by where it lands. Off its middle it turns; high on a tall thing it tips it over; a light thing leaves the floor for a moment and tumbles; past about 60 kg a kick only rocks it.
- A cylinder on its side rolls, and a ball rolls every way. Metal slides far, cardboard grips and lands dead, rubber bounces.
- Walls, props and other loose things stop it, and it knocks on what it meets. Bullets, enemy blows, enemies walking or thrown into it and bodies falling on it move it too.
- A heavy thing that meets a standing enemy hard staggers it without harm. Meeting you, it only shoves you a little.
- How and where it comes to rest is kept for the room.

## Movement

With modern controls you get up to pace over a twelfth of a second walking and a sixth running. Letting go at a run plays the run stop: you brake over about 0.75 m into a stance, and after a sixth of a second the stick takes you out of it (injured, you skid instead). Turning straight back at a run costs most of your pace (D-238, D-247).

Facing an opponent you stand in a fighting stance, and walking sideways (within about 50° of straight across) sidesteps round it at 0.75 m/s, still facing it (D-247). Walking away from it you step back in the stance at 0.6 m/s (D-255).

## Combat and failure

Players can fight at close range, dodge and use ranged attacks. In modern controls, leave the stick neutral to stay on the same opponent or steer toward another. A blow strikes every enemy inside its reach, and dynamic props too. The aimed opponent, or else the nearest, leads the string and the lock-on (D-262).

While you face an opponent in a fight, hold the stick at another enemy within 3.3 m (within about 20 degrees) for a tenth of a second to turn to it instead (D-236). Running ignores it.

### Melee routes

- Chain up to three punches. Switch to the kick chain after the second or third punch. The second kick lands two blows, so three punches followed by three kicks can land seven hits.
- Open with a kick and tap punch during contact or recovery for the finishing hook. The kick must connect with an enemy. A kick chained from punches cannot lead back into the hook.
- In the last 7 ticks of a perfect dodge or within 6 ticks after landing, press kick for a Butterfly Twirl or punch to step in with an elbow, throw six alternating punches and finish with an uppercut. The first leg of Butterfly Twirl staggers for 1 damage. The second deals 2 and knocks the target down. The elbow and each punch take 1 life. The uppercut deals 2 counter damage and causes a hard knockdown. Both moves use their authored wind-up. Later inputs use the regular counter rules.
- After the second kick, tap punch for the hook (D-235). A string switches between punches and kicks once at most.
- When a fallen opponent is nearby and no standing target is ahead, Punch delivers a low left backfist. Noor widens her stance, draws the glove across her chest, snaps it out low and rises directly into guard. Kick still sweeps. Both moves are available through the first half of the enemy's rise.
- Press Block to interrupt a normal punch or the opening kick, including during hit-stop. The jumping combo kicks, running flip, Butterfly Twirl, elbow-to-uppercut combo and both ground strikes are committed.

The opening jab stays quick. Hits hold the contact pose and then play seven ticks of follow-through before the next queued attack. To launch a running kick, run toward an enemy for 0.4 seconds and press kick within four metres. The leap closes the gap and shortens if the target steps in. The rising leg can land one light hit before the heavy finishing kick. Each leg checks its own contact.

The running kick keeps its takeoff heading. A wall or tall prop within 2.5 m can also trigger it. Only the finishing strike can activate props.

### Facing and dodging

You move freely, facing where you walk, also next to an enemy. You square up to an opponent only in an exchange (D-357): for 1.5 s after you land a blow, take or block one, evade with an enemy within 4 m, or an enemy within 4 m starts a swing at you (D-366). Squared up, you face it, the stick sidesteps and backs off, and the stick held at another enemy switches to it (D-236). The hold reaches 4 m and breaks on cover or a fall. Running ends it at once.

Enemies take turns. Only one swipe winds up at a time; it holds the turn until its blow lands or misses. The others wait just out of reach at 1.3 m. An enemy outside the camera's picture never starts a swipe, including a counter after its stagger (D-225). The waiting enemies spread round you, at least 80° apart, and shift their places now and then (D-240).

An enemy wises up to a long beating: blows less than a second apart count as one beating, and after the seventh (the longest route) each blow staggers it 15 % less, down to 40 %. A short string works as always; mashing on and on leaves gaps for its counter (D-241). Your hook, the third punch, leaves you short half the time: it staggers the enemy only briefly, and the counter it throws as soon as it is free comes through your blows, so you dodge or take it (D-332).

Hold a direction, then press evade. With an enemy on its feet within 4 m the direction is relative to it, even after a long hold, unless you are running; an enemy swinging at you from within 4 m counts at a run too (D-366). Forward diagonals sidestep. Straight ahead is the roll forward (D-363): 2.7 m in under a second, out of a walk or a run, and you come up running if the stick is still held. Dodging relies on moving clear of the hit and grants no invulnerability.

A blow as hard as the running flip kick (AlterEgo's running kick and jumping kick, the termininja's leap) floors you: you fall, lie a moment and get up, about 2.9 s, and nothing lands on you while you are down (D-331). No stun lock: at most three blows chain into one stagger, and for half a second after a stagger or getting up no blow lands, so you can dash away; a dodge pressed during the stagger goes as it ends, and your own attack ends that guard (D-348).

A dodge pressed during the dodge cooldown, another dodge or the end of a stagger is kept for 10 ticks and goes as soon as it can (D-235). The second kick can branch into the hook with punch; a string changes between punches and kicks once at most.

In DANGER (25 life or less) it takes two more blows to die: no blow kills you before you are in DANGER, and the first blow there leaves you at 1 life at worst (D-244).

**Counter aim (D-358).** The follow-up after a perfect dodge or a parry goes for the enemy whose blow you slipped, while it stands. The direction still held from the dodge does not aim it; a new push of the stick does.

**Parry (D-360).** Block pressed no more than 10 ticks before a blow from in front lands turns it aside: no damage, nothing on the block's bar, the attacker staggers back, and your next strike within the counter window is a counter. A strike pressed with your fists still up goes at once. A new parry window opens 0.5 s after the last at the soonest. Time slows to 30 % for half a second and sparks fly off your guard where the blow met it (D-367); focus stays the perfect evade's.

**Kip up (D-362).** Knocked down, press kick any time while you fall or lie: as your body reaches the floor you spring up with a kick instead of rising slowly. It takes 1 life from every enemy on its feet within 1.6 m, all round you, and staggers them back. Nothing lands on you meanwhile.

**Run stop (D-361).** Letting go of the stick at a run pulls you up in half a second over 0.46 m. The stick, a strike, the block or an evade take you out of it at once.

**Block (D-349).** Hold L1 (keyboard V; D-351) to block: you stand your ground with your fists up, and the stick turns you on the spot. A blow from in front takes a quarter of its damage, never your last life point, and pushes you back a little. Four ordinary blows, three hard swipes or two blows heavy enough to floor you break the block, and that blow staggers you. The block recovers a moment after the last blocked blow. A dodge breaks out of it.

**Pad layout (D-351).** R2 runs, L2 aims, L1 blocks, R1 evades (with a direction), Cross interacts, Square punches, Triangle kicks (and reloads while aiming), Circle goes back in menus. The D-pad holds the item shortcuts, Options the inventory, Share/Back the settings. Settings > Controls shows a drawing of the pad with what each button does, and the list of the actions the player can move: Cross on one, then the new button; an action already on that button takes the old one. The D-pad, Options and Share/Back stay put, so a menu can always be left. In menus L1 / R1 also switch tabs.

**Perfect dodge (D-233).** A dodge started in the last 10 ticks before a swipe would land, while you are in its reach, slips it: time slows for a moment and nothing hits you for the rest of that dodge. The first strike you start within 75 ticks after it is a counter: its wind-up plays at double pace, and its blows take 2 life, stagger 1.5 times as long and add 4 ticks of hit-stop. The fight's last blow slows time for half a second (D-234).

A perfect dodge also starts focus (D-243): for about 3.3 seconds time runs at 60 % and the enemies at half your pace on top of that, so at 30 %. You leave red afterimages as you move and strike (blue before D-328). The picture turns slightly blue, and nothing can hurt you while it lasts (D-245). Focus ends early when the fight does.

A dodge input stays queued for seven attack ticks. Grounded attacks allow a dodge two ticks after hit-stop or four recovery ticks after a miss. Jumping kicks must reach their landing phase. A strike tapped in the last seven ticks of a dodge comes out as the dodge finishes.

### Handgun

The handgun lies in the starting room with a full magazine of 10 rounds. Equip it in the terminal; it needs your armour. Hold aim (L2, keyboard Ctrl or right mouse; D-351) to raise it. The aim locks on the nearest enemy in sight, standing or, with none standing, on the floor, and stays on it until that enemy dies; then it moves to the enemy nearest to the dead one among those ahead with a clear line of sight. With none ahead, you keep facing forward. Loose furniture can react to a bullet without blocking it. The right stick (keyboard `,` and `.`) moves the lock to the next enemy on that side of the picture. Locked on, the stick walks you any way, forward, back or sideways, still facing your target (D-364). With no target the stick turns you, and held the way you face it walks you forward (D-141, D-172, D-265).

Attack fires, once every 16 ticks. A shot goes along the gun and hits the first body on its line; locked on a body on the floor, your arms and gaze bend down to it. A shot takes 3 of a cyber zombie's 7 life. Special reloads: the magazine in the gun drops with whatever rounds are left, and the fullest spare goes in. A part-used magazine lies on the floor and can be picked up again. An empty gun clicks.

### Shotgun

West B3 has a handgun magazine on the approach to Research. Two more are in the Armory. The checkpoint Alter Ego can answer a ranged slug with a forward shadow roll and a jab. The roll needs a clear path, has a 2.5 second cooldown and leaves the player a chance to move or counter. Point-blank shots still knock her down.

The shotgun and six spare slugs are on the west workbench inside the keypad-locked armory. Spare shells are in the checkpoint and lift lobby. The shotgun has its own slot and shares the handgun’s aim, lock, movement and attack controls. A slug hits the first body on its line for 8 damage. Alter Egos, capoeira fighters and boxers take half slug damage, rounded up. Aim height gives no damage bonus. The full-health checkpoint boss takes eight clean hits, so bring spare shells and reload. Shots are 48 ticks apart. A standing target within 1.8 m is thrown off its feet even if the slug leaves it alive. In open space it flies 3.4 m back in addition to the fall animation. Walls and props shorten the flight.

The tube holds six. While aiming, each press of Special loads one shell. Extra taps queue insertions up to the available capacity and ammunition. Holding Special does not repeat. Each shell seats at tick 28 of a 36-tick cycle. Press Attack with a round loaded to stop loading, then press again to fire. A hit or weapon switch keeps shells already seated. Spare slugs drop on death like spare magazines.

The Containment Officer's raised shield absorbs a blocked slug. A close blocked blast knocks it aside and staggers him upright. A clean close hit launches him under the same rules as other enemies.

### Enemies

All enemies share one set of rules: sight, a cry when they first see you, the chase, taking turns, stagger, beatings, knockdowns and getting up. Each type has its own body, numbers and moves. A move is data: the range it starts from, its blows with their reach and damage, and its rest after (D-273). An enemy type and its look are Library data.

Enemies begin getting up as soon as their fall animation finishes. The first hit while down or rising deals normal damage. Every ten further hits during the same recovery cost one HP. During knockdown the rotating sweep pushes up to 60 cm and other hits up to 30 cm, half on impact and half as a slide. A hit enemy can counter on the first upright tick. Hits do not restart the fall. The Library can make the first ground hit fatal (D-558).

An enemy that hasn't noticed you sees only so far and only ahead (D-301). Each type has a sight range, a field of view round the way it faces, and a hearing range. It hears you running within that range whichever way it faces, and walking within half of it. Combat carries around cover in the same room. Melee impacts carry twice the running hearing range, handgun shots three times and shotgun shots four times. Sleeping ambushes keep their scripted wake conditions. So you can come into a room behind an enemy, or walk past one at the far end of a corridor, without it noticing. Once it has noticed you, or you hit it, it follows your trail around cover and needs a clear line of sight to attack.

| Base | Sight | Field of view | Hears running / walking |
|---|---|---|---|
| Cyber zombie | 7 m | 110° | 3 m / 1.5 m |
| Termininja | 12 m | 150° | 5 m / 2.5 m |
| Tenant | 9 m | 130° | 4 m / 2 m |
| AlterEgo | 10 m | 140° | 5 m / 2.5 m |
| UberEgo | 10 m | 140° | 5 m / 2.5 m |

- **Cyber zombie** (the story's Greys): 7 life, gets up once, a single swipe for 20 life. It bleeds.
- **Termininja** (the story's Hollows): a head taller than you, with a blade on each forearm. 14 life, never gets up, hesitates at most 0.16 s per decision and pauses for 0.30 s on first alert. Its moves: **slash** (up to 1.4 m away, 25 life); **charge** (from 1.8 to 2.9 m: a crouch as the tell, then a 2.7 m dash with two slashes of 15); **leap** (from 2.2 to 2.95 m, one time in three: both blades land for 30, and nothing reaches it in the air). It laughs when it sees you and when you fall to it, bleeds black oil, and once beaten zaps, sparks and smoulders (D-272 to D-275).
- **AlterEgo**: your own body in its own colours (white panels, blue sash and bandana, D-329), with your own moves at your own pace. It opens with your jab or first kick, wound up longer than yours so there is a tell (14 and 30 ticks), or, from 1.6 to 2.6 m, with your running flip kick: it crouches and holds there 0.1 to 0.3 s, your window, then flips. Only one enemy at a time, never as a fight opens, and at most once every 5 s (D-334 to D-336). It takes the flip 4 times in 10 when it could; otherwise it comes in close (D-348). The flip floors you only if both its blows land (D-337). After a basic hit it follows with one more punch or one more kick while in reach. You can evade out of the second hit. Three times in ten it springs back from your first blow with your dodge; one dodge in five is instead a shadow step, your side dodge, leaving blue afterimages. Hit, it takes your own reaction; knocked down by a Butterfly Twirl it falls, stays down for half a second and reverses from the landed pose over 74 ticks. A low hit starts recovery early. Uber Ego can still kick up when close (D-581). 16 life, 14 damage at a full blow, never gets up once beaten; it bleeds neon blue (D-325, D-328).
- **UberEgo**: AlterEgo in red and gold, with gold glowing eyes. Twice its life (32), 1.25 times its pace in everything, it dodges six times in ten, and its shadow step leaves black afterimages (D-333).
- **Holograms** appear only in neural training: either type in blue light with no shadow. They spark instead of bleeding and fade once beaten (D-257, D-280).

### Defeat

At zero health Noor falls. The room fades to black, her iris goes dark in a skippable close-up, and SIGNAL LOST appears. She wakes at full health in the starting tank or at the last relay node she synced. Armor, weapons, loaded rounds, keys and puzzle progress carry over. Spare ammunition and consumables remain by the old body, including any doses she cannot fit in her inventory when she returns. Syncing at a chair saves the current state. Training programs return to their menu.

### Neural training

The neural training terminal, a reclined chair against the wall across from the desk in the starting room, offers combat practice once you have your armour back (D-257). It asks first, then shows the combat programs: **Warm up** (one hologram zombie and a handgun), **Combat** (two hologram zombies and a hologram termininja, a handgun and a healing injector) and **The One** (three hologram zombies and two hologram termininjas, a handgun, two magazines and two healing injectors), a fourth whose name is a string of glitched characters, `∆Ł̃¥Œ̈R̊ ẞ̌ĢØ¦` (two AlterEgos and an UberEgo, a handgun, two magazines and two healing injectors, to the boss music, D-326, D-333), then **Quit simulation** (D-280). The glitched program is offered only once you have beaten The One, its first wave cleared (D-347). A program puts you in the simulation room, a timber dojo with amber windows and cyan wireframe rafters, with full life and nothing carried; each program has a loaded shotgun and six spare slugs behind the practice spawn, in addition to the items in the corners.

Beating every enemy opens **Wave cleared** (D-261). **Reload simulation** starts a three-second countdown to the next wave, and spare slugs, magazines and healing injectors you picked up return to their starting positions (D-260). **Change difficulty** opens the program list, and another program starts at its first wave (D-280). **Exit simulation** leaves. While a program's enemies hunt you, The One plays its own fight music, Boss 1 (D-281).

Dying in a program brings the programs back after two seconds instead of ending the game. Quitting returns you to where you sat down, with the life and gear you had. The programs are Library data, edited on the editor's Training tab.

## Combat training

Run `scripts\training.ps1` from the project root. The isolated room starts with armour and one enemy by default. To practise against a group, open the [Combat panel](../editor/README.md#combat-training), choose three enemies, select **Apply to training** and press **F10** in the game. This restarts the encounter with the saved settings and layout. **No damage** still allows stagger. **Termininjas** brings the room's enemies as termininjas instead (D-274).

The painted floor measures 9.6 by 7.2 metres, in the simulation's near-white with cyan lines (D-257, D-258). Its shadows are at 0.45 strength so they stay soft on the white floor (D-263). Each square spans one metre with 10 cm marks. The cyan axes cross at the centre. Four close cameras each cover a quarter of the floor, split by dashed amber cut lines 1.2 metres right of centre and along the centre line (D-276). Cameras a and c look from the near side over the left half (a the near quarter, c the far one); cameras b and d look from the right side, a quarter turn away, over the right half. The `practice` spawn stands in a's quarter, 1.2 metres from both lines. Use the grid to repeat these checks.

1. **Reach**. Start four squares from a standing enemy. Run toward them for 0.4 seconds, then kick. Try again closer to see the rising leg connect before the finisher. The finisher can still land if the first leg misses.
2. **Rhythm**. Compare **Previous timing** and **Current timing** on the same punch chain. Apply and press **F10** between runs. Watch the contact pose and the time before the next wind-up.
3. **Crowding**. With three enemies, walk sideways near one, hold the direction and dodge. Check that the fighter keeps facing the opponent and that enemies move smoothly as they pass each other, recoil and stand up.

### Default melee timing

The simulation runs at 60 ticks per second. Hit-stop freezes the attacker and victim at contact while the rest of the room continues. It adds time to the move and pauses the dodge buffer. Knockdowns hold for 14 ticks. On a miss, the seven ticks of follow-through begin after the active window.

| Move | Startup | Active | Recovery | Normal hit-stop |
| --- | ---: | ---: | ---: | ---: |
| Punch 1 | 5 | 4 | 10 | 8 |
| Punch 2 | 10 | 4 | 13 | 9 |
| Punch 3 (hook) | 14 | 4 | 16 | 11 |
| Kick 1 | 13 | 5 | 21 | 10 |
| Kick 2 | 16 | 12 | 23 | 8 |
| Kick 3 | 19 | 4 | 25 | 12 |
| Running kick (finisher) | 27 | 9 | 34 | 12 |
| Sweep | 16 | 6 | 22 | 9 |
| Low backfist | 20 | 3 | 22 | 0 |
| Butterfly Twirl | 36 | 11 | 31 | 16 |
| Elbow to uppercut | 22 | 52 | 5 | 9 |

Counting from tick 1 and excluding hit-stop, kick 2 strikes on ticks 17 and 26. The running kick checks the rising leg on ticks 7–24 during startup and the finisher on ticks 28–36. Each can hit once. The rising hit pushes the enemy 6 cm and pauses for up to five ticks.

## Presentation and authoring

Real-time 3D actors move through painted camera views. Depth data lets scenery obscure actors. Unpainted cameras can show live 3D blockouts so the director can test layout and movement before painting.

The training room uses a fixed painted view with matching depth. The renderer projects the stored distance along the camera axis directly into the depth buffer. When testing backdrop changes, watch for intermittent black horizontal lines across the floor and speckles on the walls during movement and shadow changes (D-223).

A room can set its shadow strength (D-263). Music follows play (D-107, D-108, D-277): exploration and combat each shuffle four themes independently, resume interrupted tracks and avoid repeats across rounds (D-560), and the title has its own theme. A training program can name its own fight music (D-281).

The [design editor](../editor/README.md) defines the world map, room geometry, cameras, lights, spawns and interactions. The Library holds shared definitions. Events combine triggers, conditions and actions to express behaviour locally or across rooms.

## Testing and feedback

Testers get Windows builds as GitHub pre-releases on the private repository, tagged `tester-<date>` (D-170). In any desktop build, F7 reports an issue (D-283 to D-285). It pauses the game on a screenshot, which the tester marks with rectangles and arrows and describes. Send saves one zip in `reports` next to the game, holding the screenshots, the game's picture without the HUD, the session log and the game's state at that moment: room, camera, your state, enemies, items, props and events.

## Current priorities

Develop the editor and gameplay mechanics in parallel. Prioritise how movement, camera cuts, interactions and combat feel in play. Defer story work until the director is satisfied with the engine, editor and mechanics.

The [street prototype design](STREET_PROTOTYPE.md) records the earlier direction for reference only.
