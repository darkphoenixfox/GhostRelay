# Act I fixed camera review

Apply the [camera guide](SURVIVAL_HORROR_CAMERAS.md) to a route in both directions. The first pass covered 86 views in 29 rooms. The two most distracting frames showed the outside of the set. Their depth maps reached the far limit across 42.7% of Server A and 25.1% of Lift Shaft A. Reframing from inside brings the total to 90 views.

## What changed

* **Server room** — Coming from West B3, C establishes the return door and terminal beside the racks. A looks across the rack faces toward the relay. B looks back down the aisle to reveal the chair. D looks down the gap by the log terminal. The rack hid all three test heights at three points in the original C zone. Check the tank wake-up, then approach the log from the chair.
* **Lift shaft** — A puts the viewer at passenger height between the shutter and lobby door. B looks down toward the shutter and the strip of floor behind the passenger. Check the return across the narrow overlap while holding movement.

Both use saved editor cameras, synchronized lighting and the existing generated Lazaret material library. The room notes contain the shot coordinates. The two West B3 / Server transition portraits use the same door assembly with different labels.

## Validation

The six new views each measured 0% empty depth at the sampling resolution. After D-541, none of 22,364 zone samples across Act I lost all three test points. Rebake the five Hall reflection masks after changes to its dressing or depth, following scripts/room_art/README.md. The scripted breach had no traversal samples. In Godot, the camera selector switched once per direction on each of six test paths (Server C/A, C/B, A/B, C/D, D/A and Lift B/A). The office chair partially overlaps the player on the D/A crossing. Check this in motion. These were paired poses at the cuts, not a full playthrough.

## Full facility pass

The remaining 23 rooms now use the same compiler. Their 70 cameras include four extra powered renders across Generator and Stairwell. The complete act has 29 rooms and 90 camera positions. The new lower views are Corridor B, Decontamination B, East B3 C, East B4 B, North B3 B, North B4 B and West B3 B. All retain their editor activation zones. Across thirteen centre-line crossings the selector changed once in each direction. The repeated corridor kit still makes some approaches look alike.

## Checks for playtesting

| Room | Composition and next check |
| --- | --- |
| Armory | Let the weapon cases frame the diagonal lane. Keep the labels visible when approaching the cases. |
| Cafeteria | The body separates the aisles. Keep both approaches visible in the fight. The ceiling fills a large far-depth region here, so a depth warning alone would be misleading. |
| Checkpoint | Sandbags and barrels lead to the red shutter. Protect the boss reveal and the lanes around the cones. |
| Corridor | The stripe carries movement past the carts. Test combining the similar middle views if neither reveals a new door. |
| Decontamination | Moving B away from the right wall reduced the area within a metre of the lens from about 26% to 4.7%. Keep the low view, left purge switch, case and door 03 together. |
| Dorms | Beds separate routes. Check near-bed attacks in the dedicated fight view. |
| East B3 | Rubble distinguishes D and E. Aim across the obstruction to shorten the bare wall in D on the next bake. |
| East B4 | Pipes repeat through B–D. Use the bucket and door numbers as landmarks or remove a redundant cut after testing. |
| Generator | The amber machine and red box balance the blue doors. Preserve the approach to the panel. |
| Hall | Keep the foreground vent and pink light. The vending machine carries the turn toward the Office. |
| Kitchen | Follow the counter edge. The stool and fridge orient the reverse. |
| Lift lobby | The bench and bin give scale. Keep the approach clear around the creature. |
| Maintenance | Tanks frame the grille. Leave the ladder and bucket visible on the return. |
| Medbay | Curtains and the body distinguish the ward. Check the player silhouette above the foreground beds. |
| Morgue | Keep the slabs in front. Check C03 open and closed separately before sign-off. |
| North B3 | Preserve the side door and shutter. Check whether B reveals enough along the straight stretch. |
| North B4 | Use the shutter to orient A, B and D when a side door leaves frame. |
| Observation | Chairs silhouette against green monitors. Preserve the open approach in B. |
| Office | Guest chairs and desktop frame the entry. Check the Hall threshold against the transition. |
| Pharmacy | The counter can hide legs. Keep the player and staff readable above it. |
| Research | Keep the controls, aisle and combat views distinct. Test both directions around the coolant benches. |
| Security | The monitor wall anchors the desk and lockup. Check access to desk papers. |
| Service | Preserve the path from lockers to shutter and bolt. |
| Stairwell | Trace the first steps from the open floor to the broken span. Check the B3 lift on the left in both power states. |
| Tank hall | Green tanks anchor traversal. Inspect the breach insert during its script. |
| Tank room | The rack takes space on the right in A but frames the desk. Keep the monitors and split door legible. |
| West B3 | Repeated violet stretches need distinct thresholds. Use the red doors to orient the return. |

## Repeat the review

After importing current assets, run from the project root with the Godot console executable in `$godot`. Use a graphics device for the viewport captures.

```powershell
& $godot --path . --resolution 960x540 --fixed-fps 60 --script res://tools/review_act1.gd -- --gr-room=lz_hall --gr-spawn=from_start
node tools/act1_coverage.mjs
& $godot --path . --resolution 960x540 --fixed-fps 60 --script res://tools/review_doors.gd -- --gr-room=lz_hall --gr-spawn=from_start
```

Inspect the sheets and JSON in `temp/room-art/act1/`. The tools overwrite previous captures. Each camera is forced for one representative pose. At 25 cm intervals inside each zone, allow 28 cm clearance from walls and obstacles. Test three heights (0.95, 1.30 and 1.62 m) against the field of view and baked depth with 15 cm tolerance. Cropped means all three points project outside. Hidden means none of the framed points clear static depth. Overlapping zones count independently. Treat zero samples as untested.

The depth summary samples every sixth pixel along each axis. Inspect near geometry and empty regions visually. These tests cannot certify cut timing, moving props, scripted states, combat or the player's full silhouette.

Compare both sides of each swing and split at frame 45. The two sides of all 28 swing and split connections use compiled portraits. The seven previous mixed-source pairs now share door assemblies with destination-specific labels. The capture also includes both lift pairs. Verify lift travel and the ladder separately.
