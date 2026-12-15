# Ghost Relay game design

Ghost Relay is a single-player cyberpunk action game. The player explores an authored map of connected rooms, fights at close range and uses items and environmental clues to open routes. See [the decision log](DECISIONS.md), especially D-021 and D-213.

## Exploration

A new game starts without armour. Fixed camera angles frame each room. In modern controls, movement follows the screen. Holding a direction across a camera cut preserves the old heading until the player redirects or releases the stick. Tank controls are also available.

Approach and face an object to interact. Doors connect rooms through transition sequences. Players can search containers, read messages, use terminals and solve keypad puzzles. Room state carries across visits, including collected items and enemy deaths. Individual enemies can have respawn rules.

## Combat and failure

Players can chain punches into kicks, use a running kick, dodge and use ranged attacks. When an opening kick connects, tap punch during impact or recovery for a hook. Leave the stick neutral to stay on the same opponent or steer toward another in modern controls.

The opening jab stays quick. Hits hold the contact pose and then play seven ticks of follow-through before the next queued attack. To launch a running kick, run toward an enemy for 0.2 seconds and press kick within four metres. The leap closes the gap and shortens if the target steps in. The rising leg can land one light hit before the heavy finishing kick. Each leg checks its own contact.

With modern controls, an armoured fighter automatically faces a nearby hostile opponent while walking or standing. Hold a side or backward direction, then press dodge. The direction is relative to that opponent, even after a long hold. Forward diagonals can sidestep. Straight ahead stays a forward step. Running allows free steering and tank controls retain manual facing.

A side or back dodge can interrupt recovery. Grounded hits allow an earlier exit than misses. Jumping kicks must reach their landing phase. A strike tapped near the end of a dodge comes out as the dodge finishes. Enemy hesitation, attack timing, stagger and recovery shape the opportunities to strike or retreat.

At zero health the character falls, SIGNAL LOST appears and the game restarts after five seconds. This is the current implementation. How a mind transfers to another body remains undecided.

## Presentation and authoring

Real-time 3D actors move through painted camera views. Depth data lets scenery obscure actors. Unpainted cameras can show live 3D blockouts so the director can test layout and movement before painting.

The [design editor](../editor/README.md) defines the world map, room geometry, cameras, lights, spawns and interactions. The Library holds shared definitions. Events combine triggers, conditions and actions to express behaviour locally or across rooms.

## Current priorities

Develop the editor and gameplay mechanics in parallel. Prioritise how movement, camera cuts, interactions and combat feel in play. Defer story work until the director is satisfied with the engine, editor and mechanics.

The [street prototype design](STREET_PROTOTYPE.md) records the earlier direction for reference only.