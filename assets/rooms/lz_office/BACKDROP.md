# Office (`lz_office`)

Act I, The Lazaret. Entering from the Hall, I see the desk against the cool atrium. The monitor and leather chair area hide the floor beyond the desk. Crossing toward the east bookcase reveals the card and the blind side of the room.

## The room

The 4.22 m observation window faces west onto the sealed central atrium on B4. The two director-supplied plates in scripts/room_art/library (executive and breach) supply the atrium and framed Orison prints. The cove, downlights, desk lamp and wall lamps are dead. Two cool sources along the west glazing and two warm sources at the Hall header and reader light the room. Keep character sky fill at 6%. The north wall warning uses hand-drawn blood strokes in Suite.warning. One damaged poster, a cracked pane, exposed cables and disturbed papers suggest a recent incident.

The operator faces east from the live chair at (-2.53, -0.39). Keep the keycard at (-1.78, -0.99) clear. The south lounge has a tufted sofa, coffee table and a sparking server beside the Hall door. Keep Blodex reachable in the open centre bay of the east bookcase at (3.44, 0.1). Loose ammunition stays in the east aisle.

The floor spans 8 m east to west and 6 m north to south. The walls are 3 m high. North is negative z. Coordinates are in metres.

### Exits

- **Hall** at (0, 2.725)

Leave enemies and pickups out of the painting.

## Cameras and rebuild

B faces southwest from the northeast corner. Keep its foreground clear of spawning enemies. A looks northeast past the desk toward the bookcase. The cut is at x = 0.41. Camera transforms, furniture footprints, pickups and practical lights live in spec.json.

Rebuild the editor guides using build_room.py --renders-only, then use the room_art batch and install commands in scripts/room_art/README.md. The industrial builder calls executive.py for the suite and uses the common Hall door, display and rack. Refresh the environment with room_env.py lz_office --force.

## Desk reflection

After installing new art depth, run `godot --headless --path . --script res://tools/bake_floor_masks.gd -- lz_office res://assets/rooms/lz_office desk` to recreate both desk masks. Reimport in Godot.

## Paint notes

- Keep the render and its depth map aligned. Preserve the floor and walls. Check raised details against walkable space from every camera with the clearance overlay.
- Show functional doors closed and keep their thresholds clear.
- Keep transparent surfaces on the glass layer and preserve the matching depth behind them.
