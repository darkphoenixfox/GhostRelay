# Fixed cameras for survival horror

Use this before dressing a room, choosing a lens or generating a backdrop. The director's Resident Evil 2 background studies informed the observations below. They show still frames. The movement, cut timing and combat checks are Ghost Relay design guidance inferred from those frames. No reference art is required to build the game.

## Give the player a reason to take one more step

At each entrance, finish this sentence in the room's BACKDROP.md.

> Coming from ___, I can see ___, but I have to pass ___ before I can tell ___.

For example, coming from the lab I can see the pink lights and the vending machine, but I have to pass the column before I can tell who is at the Office door. Put the camera where that sentence becomes true. If the next view gives the same answer, try moving the cut or dropping it.

## What the references teach

| Observed composition | How to apply it in Ghost Relay |
| --- | --- |
| A low view looks along a corridor toward a bright door. A nearby wall returns across the line of sight. | Place the lens near the wall, sight along the walking lane and let a real corner hide the next branch. Leave room for an approaching face. |
| A desk edge, car roof or railing crosses the foreground. Behind it there is a clear path, then a recognizable destination. | Compose three distances. The near object establishes where the camera is. The middle belongs to movement. Give the far distance one landmark, such as a reader, gate or lit doorway. |
| A high stair shot exposes the landing while the flight below drops out of sight. | Raise the camera at a change of level, a turn or a tactical choice. Check where the player disappears and which shot picks them up. |
| A bank of machinery or a desk fills one side of the image. A closer shot shows what the operator used. | Give an interaction its own readable silhouette. Move beside the equipment so its face points into the frame. Let the player approach beside it instead of covering the control. |
| Views of the same hall alternate between long, low perspectives and tighter diagonals. A stripe or distinctive corner is visible again. | Vary height, distance and direction across a sequence. Preserve a recognizable landmark across each unfamiliar cut. The reverse route should make sense too. |
| Pools of light separate the route from the dark surround. Bright details occur at places you can reach. | Aim across light so the moving silhouette separates from the wall. Preserve floor texture, hands, enemy windups and threshold edges. Test with the actor under the saved lights. Darkness alone cannot create a blind corner. |

## Four shots worth studying

These are locators on the director's study sheets. Count panels from the left, starting at one. Treat adjacent images as alternative compositions. The sheets do not establish the order of play.

* **Across the wrecks** (`re2detail0.jpg`, top row, panels 2–5). The car roofs consume much of the lower frame. Their changing angles point across a continuous band of street to the shopfronts. Try a similar view across the Checkpoint sandbags. If the barricade and the player merge, raise the lens until the shoulders clear it.
* **At the fork** (`re2detail3.jpg`, bottom row, panel 4). The point of a graffiti-covered wall sits almost in the middle. Both edges recede into passages. A wall can dominate the shot when its shape explains the choice. Compare a blank near wall that obscures a third of a corridor and explains nothing.
* **Inside a cramped office** (`re2detail3.jpg`, top row, panels 2–5). The long aisle shot uses a chair back at the edge. Higher desk views reveal the spaces between chairs, shelves and boxes. In Server, use the raised angle only when the player enters the gap beside the rack.
* **Looking both ways across the court** (`re2street.jpg`, top row, last two panels). The orange bench and ball move from one edge to the other. The destination changes from a fence to a door. Pick a distinctive object the player can recognize from its back or side before deciding on a reverse angle.

## Block three genuinely different options

1. **Approach.** Start around chest or eye height, offset from the line of travel. Let the player grow toward the lens. What can they hear or suspect beyond the frame?
2. **Reveal.** Try the other side of a doorway, a diagonal behind a machine, or a high view over the turn. Show the consequence of crossing the threshold.
3. **Interaction or encounter.** Move closer to the reader, or pull back across the playable space to separate the player and attackers. Choose the option that serves the room. Keep dedicated fight views where movement needs them.

These are trials, not a required camera count. Compare the same entrance, midpoint and exit poses in all three. Start by moving the camera in space. Set the aim, then adjust the vertical field of view to fit the action. Changing height changes which surfaces overlap. Changing the lens from the same point cannot see around a column.

## Frame the edges deliberately

- Near scenery earns space by revealing a material, framing the route, concealing a threat or carrying a clue. A close vent with a readable silhouette can work. A smeared reflection filling a third of the picture rarely does. Slide the camera away before adding decoration.
- The references often have narrower frames than our 16:9 game. Inspect both outer edges at game resolution. Use the extra width for an approach, an object or negative space where a threat might arrive. Avoid stretching the lens to include every wall.
- A black corner can be meaningful when it reads as the underside of a stair or a doorway. An exposed cutaway that shows the entire floor floating in black weakens the sense of being inside. Try two complementary interior views when one wide camera cannot cover a room.
- Let a desk hide legs if the contact makes sense. Keep enough of the body visible to read direction, stance and danger. Never rely on a painted obstruction whose depth is missing. A prop outside the walking area can still cross the sightline.
- Avoid tangencies where a post merges with a character's head, a counter erases the hands or a sign appears to grow from the silhouette. Check enemies as well as the player.

## Direct the cut

Walk each boundary in both directions. Stop just before and after the switch, reverse, then run through while holding the same input. Check screen direction, the distance to the next threat and whether the same landmark explains the reversal. Avoid cuts that flicker, hide the first attack or land inside a foreground prop. In a long corridor, give the next shot a different job before adding a new zone.

Check the extremes of the zone as well as its centre, including door spawns, close combat, aiming, interaction poses and alternate room states. A sampled point in a zone is only a candidate. The current camera can persist in an overlap, dynamic objects can block sight and enemies move. Keep scripted shots separate from traversal statistics.

## Commit the camera before painting

Record position, target, vertical FOV, activation area and the reason for the cut in the editor source and room notes. Keep existing camera IDs and scripted references. For a painted room, preserve the original source and stage the change first. Rebuild the editor projection, game data, art and corresponding depth, glass, reflection masks and environment where applicable. Follow [Backdrop painting](BACKDROP_PAINTING.md) and the [room compiler](../scripts/room_art/README.md). Never shift a finished image independently of the camera.

In-game sign-off includes a clean view, both sides of each cut and a representative encounter. Compare both door portraits with the room. Check the same opening mechanism, seam, frame, material and controls. The label should name the destination on each side.

## Examples from the Act I review

See the [room-by-room review and capture instructions](ACT_I_CAMERA_REVIEW.md).

- Hall A keeps the foreground vent, crates and pink tube in the same shot. The vending machine leads to the turn. Hall B reveals the Office.
- Pharmacy B uses the medicine counter to hide the lower body naturally. Keep the player and staff readable above the counter.
- Decontamination B has a strong low angle. Protect the purge control on the left and the view of door 03 when reducing the blank wall on the right.
- Tank Hall's breach shot has a story purpose. Judge it at the scripted moment, independently of the normal walking cameras.
