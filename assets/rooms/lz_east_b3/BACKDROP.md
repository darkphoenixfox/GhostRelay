# B3 east corridor (`lz_east_b3`)

Act I, The Lazaret. Failed evacuation route.

**In play**  The Orison card opens security. Maintenance and the checkpoint branch off farther north.

## The room

Arrows point north toward the checkpoint. An abandoned stretcher, IV pole and overturned cart mark the failed evacuation. Three surviving cold ceiling lights pick out a ruptured return pipe above a reflective pool. Battery lamps mark the checkpoint and sealed offices. Keep the sky fill at 5. The clear lane on the east leads past the barricade to a structural collapse. Broken concrete, exposed rebar, loose cables and a fallen girder close off the entire width at z = 5.8. The 11.305 m beyond the collapse is inaccessible.

The floor spans 3.2 m east to west and 34.21 m north to south. The walls are 3 m high. North is negative z. Coordinates are in metres.

### Exits

- **Security wing** at (-1.325, -5.805) (initially locked)
- **Orison checkpoint** at (0, -16.83)
- **Maintenance passage** at (-1.325, -14.205)

Leave enemies and pickups out of the painting.

## Camera a

From (0.44, 2.6, -9.41) looking at (-0.25, 0.78, -14.47), field of view 46 degrees vertical. Render colour at 2560x1440 against the registered 1920x1080 depth grid.

Show the checkpoint end and the nearby maintenance turn.

In view, nearest first

- Maintenance passage door (left)
- Orison checkpoint door (center)

## Camera b

From (0.52, 1.74, -3.99) looking at (-0.18, 0.46, -11.9), field of view 39 degrees vertical. Render colour at 2560x1440 against the registered 1920x1080 depth grid.

Frame the guard between the ceiling lights, looking across the leak.

In view, nearest first

- Security wing door (left)
- Maintenance passage door (center)
- Orison checkpoint door (center)

## Camera c

From (-0.39, 1.27, -0.67) looking at (0.13, 1.16, -5.7), field of view 50 degrees vertical. Render colour at 2560x1440 against the registered 1920x1080 depth grid.

Keep a close view of the player at the Security junction.

## Camera d

From (0.7, 2.43, -5.41) looking at (-0.21, 0.715, 0.24), field of view 48 degrees vertical. Render colour at 2560x1440 against the registered 1920x1080 depth grid.

Show the collapse beyond the barricade and keep the office doors visible.

In view, nearest first

- sealed offices access (left)
- barricade (center)
- collapsed passage (center)

## Camera e

From (-0.24, 2.33, -0.462) looking at (0.16, 0.94, 4.51), field of view 48 degrees vertical. Render colour at 2560x1440 against the registered 1920x1080 depth grid.

Show the rubble across the full width of the passage and the space to turn back.

In view, nearest first

- barricade (center)
- collapsed passage (center)

## Paint notes

- Show the sealed offices entrance as solid double doors with a red reader and a matching red light above.
- Keep the render and its depth map aligned. Preserve the floor outline, wall edges and furniture silhouettes.
- Show functional doors closed and keep their thresholds clear.

## Rebuild

Save the room in the editor and render all five finals. The worksite pass uses the light and prop positions in spec.json. scripts/room_art/evacuation.py builds the broken trays, signs, stretcher fittings and collapse. The rupture emitter anchors the pipe and pool. Keep its id and the runoff reflection surface. Blender exports the visible pool mask with camera depth so the game can reflect moving actors. Refresh reflections with `python scripts/tools/room_env.py lz_east_b3 --force` after installing the art.
