# Ghost Relay game design

Ghost Relay is a single-player cyberpunk action game. The player explores an authored map of connected rooms, fights at close range and uses items and environmental clues to open routes. See [the decision log](DECISIONS.md), especially D-021 and D-213.

## Exploration

A new game starts without armour. Fixed camera angles frame each room. In modern controls, movement follows the screen. Holding a direction across a camera cut preserves the old heading until the player redirects or releases the stick. While a hunting enemy is within 3.3 m, a cut out of the current camera waits 40 ticks, or cuts at once 1 m past its zone. Each camera can change or switch off this hold (D-224). Tank controls are also available.

Approach and face an object to interact. Doors connect rooms through transition sequences. Players can search containers, read messages, use terminals and solve keypad puzzles. Room state carries across visits, including collected items and enemy deaths. Individual enemies can have respawn rules.

## Movement

With modern controls you get up to pace over a twelfth of a second walking and a sixth running. Letting go at a run plays the run stop: you brake over about 0.75 m into a stance, and after a sixth of a second the stick takes you out of it (injured, you skid instead). Turning straight back at a run costs most of your pace (D-238, D-247).

Facing an opponent you stand in a fighting stance, and walking sideways (within about 50° of straight across) sidesteps round it at 0.75 m/s, still facing it (D-247). Walking away from it you step back in the stance at 0.6 m/s (D-255).

## Combat and failure

Players can fight at close range, dodge and use ranged attacks. In modern controls, leave the stick neutral to stay on the same opponent or steer toward another. When several enemies overlap the strike, the aimed opponent takes priority if within reach.

While you face an opponent in a fight, hold the stick at another enemy within 3.3 m (within about 20 degrees) for a tenth of a second to turn to it instead (D-236). Running ignores it.

### Melee routes

- Chain up to three punches. Switch to the kick chain after the second or third punch. The second kick lands two blows, so three punches followed by three kicks can land seven hits.
- Open with a kick and tap punch during contact or recovery for the finishing hook. The kick must connect with an enemy. A kick chained from punches cannot lead back into the hook.
- Kick in the last 7 ticks of a perfect dodge or within 6 ticks after it for the drop kick (D-246): a leap with both feet out that takes 3 life and sends the enemy reeling, then a landing in a crouch. As a counter its wind-up plays at double pace. A later kick is an ordinary counter kick. The drop kick and the running kick's flip throw the enemy off its feet and about 1.2 m further back as it falls (D-248).
- After the second kick, tap punch for the hook (D-235). A string switches between punches and kicks once at most.
- Near a vulnerable fallen opponent, either strike becomes a sweep if there is no standing target ahead.

The opening jab stays quick. Hits hold the contact pose and then play seven ticks of follow-through before the next queued attack. To launch a running kick, run toward an enemy for 0.4 seconds and press kick within four metres. The leap closes the gap and shortens if the target steps in. The rising leg can land one light hit before the heavy finishing kick. Each leg checks its own contact.

The running kick keeps its takeoff heading. A wall or tall prop within 2.5 m can also trigger it. Only the finishing strike can activate props.

### Facing and dodging

With modern controls, an armoured fighter automatically faces a visible aggressive enemy within 2.5 m while walking or standing. Focus holds out to 3.3 m and breaks on cover or a fall. Landing or taking a hit can switch focus. Running allows free steering and tank controls retain manual facing.

Enemies take turns. Only one swipe winds up at a time; it holds the turn until its blow lands or misses. The others wait just out of reach at 1.3 m. An enemy outside the camera's picture never starts a swipe, including a counter after its stagger (D-225). The waiting enemies spread round you, at least 80° apart, and shift their places now and then (D-240).

An enemy wises up to a long beating: blows less than a second apart count as one beating, and after the seventh (the longest route) each blow staggers it 15 % less, down to 40 %. A short string works as always; mashing on and on leaves gaps for its counter (D-241).

Hold a side or backward direction, then press dodge. The direction is relative to the opponent, even after a long hold. Forward diagonals can sidestep. Straight ahead stays a forward step. Dodging relies on moving clear of the hit and grants no invulnerability.

A dodge pressed during the dodge cooldown, another dodge or the end of a stagger is kept for 10 ticks and goes as soon as it can (D-235). The second kick can branch into the hook with punch; a string changes between punches and kicks once at most.

In DANGER (25 life or less) it takes two more blows to die: no blow kills you before you are in DANGER, and the first blow there leaves you at 1 life at worst (D-244).

**Perfect dodge (D-233).** A dodge started in the last 10 ticks before a swipe would land, while you are in its reach, slips it: time slows for a moment and nothing hits you for the rest of that dodge. The first strike you start within 75 ticks after it is a counter: its wind-up plays at double pace, and its blows take 2 life, stagger 1.5 times as long and add 4 ticks of hit-stop. The fight's last blow slows time for half a second (D-234).

A perfect dodge also starts focus (D-243): for about 3.3 seconds time runs at 60 % and the enemies at half your pace on top of that, so at 30 %. You leave neon-blue afterimages as you move and strike. The picture turns slightly blue, and nothing can hurt you while it lasts (D-245). Focus ends early when the fight does.

A dodge input stays queued for seven attack ticks. Grounded attacks allow a dodge two ticks after hit-stop or four recovery ticks after a miss. Jumping kicks must reach their landing phase. A strike tapped in the last seven ticks of a dodge comes out as the dodge finishes.

### Defeat

At zero health the character falls, SIGNAL LOST appears and the game restarts after five seconds. This is the current implementation. How a mind transfers to another body remains undecided.

### Neural training

The neural training terminal, a reclined chair against the wall across from the desk in the starting room, offers combat practice once you have your armour back (D-257). It asks first, then shows the combat programs: **Warm up** (one zombie, no items), **Combat** (three zombies, a handgun and a healing item) and **The One** (four zombies, a handgun, two magazines and two healing items), then **Quit simulation**. A program puts you in the simulation room, a near-white grid with cyan lines, 20% larger than before, with full life and nothing carried; its items lie in the corners and its zombies are blue holograms that spark instead of bleeding and fade once beaten. Beating every zombie asks whether to reload or exit the simulation; reloading starts a ten-second countdown to the next wave, and the magazines and healing items you picked up lie in their corners again (D-260). Dying in a program brings the programs back after two seconds instead of ending the game. Quit returns you to where you sat down, with the life and gear you had. The programs are Library data, edited on the editor's Training tab.

## Combat training

Run `scripts\training.ps1` from the project root. The isolated room starts with armour and one enemy by default. To practise against a group, open the [Combat panel](../editor/README.md#combat-training), choose three enemies, select **Apply to training** and press **F5** in the game. This restarts the encounter with the saved settings and layout. **No damage** still allows stagger.

The painted floor measures 9.6 by 7.2 metres, in the simulation's near-white with cyan lines (D-257, D-258). Each square spans one metre with 10 cm marks. The cyan axes cross at the centre. Four close cameras each cover a quarter of the floor, split by dashed amber cut lines 1.2 metres right of centre and along the centre line (D-276). Cameras a and c look from the near side over the left half (a the near quarter, c the far one); cameras b and d look from the right side, a quarter turn away, over the right half. The `practice` spawn stands in a's quarter, 1.2 metres from both lines. Use the grid to repeat these checks.

1. **Reach**. Start four squares from a standing enemy. Run toward them for 0.4 seconds, then kick. Try again closer to see the rising leg connect before the finisher. The finisher can still land if the first leg misses.
2. **Rhythm**. Compare **Previous timing** and **Current timing** on the same punch chain. Apply and press **F5** between runs. Watch the contact pose and the time before the next wind-up.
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
| Drop kick | 40 | 12 | 56 | 16 |

Counting from tick 1 and excluding hit-stop, kick 2 strikes on ticks 17 and 26. The running kick checks the rising leg on ticks 7–24 during startup and the finisher on ticks 28–36. Each can hit once. The rising hit pushes the enemy 6 cm and pauses for up to five ticks.

## Presentation and authoring

Real-time 3D actors move through painted camera views. Depth data lets scenery obscure actors. Unpainted cameras can show live 3D blockouts so the director can test layout and movement before painting.

The training room uses a fixed painted view with matching depth. The renderer projects the stored distance along the camera axis directly into the depth buffer. When testing backdrop changes, watch for intermittent black horizontal lines across the floor and speckles on the walls during movement and shadow changes (D-223).

The [design editor](../editor/README.md) defines the world map, room geometry, cameras, lights, spawns and interactions. The Library holds shared definitions. Events combine triggers, conditions and actions to express behaviour locally or across rooms.

## Current priorities

Develop the editor and gameplay mechanics in parallel. Prioritise how movement, camera cuts, interactions and combat feel in play. Defer story work until the director is satisfied with the engine, editor and mechanics.

The [street prototype design](STREET_PROTOTYPE.md) records the earlier direction for reference only.
