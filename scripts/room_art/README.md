# Blender room art

Block the room and compare angles with [Fixed cameras for survival horror](../../docs/SURVIVAL_HORROR_CAMERAS.md) before the final render.

Use the local editor, save the room, then open **Backdrops → Blender room art**. Preview one camera or all. Review a painting with the slider and inspect the door images. The leaf preview includes the frame. The PNG link downloads only the selected layer. Render final with all cameras to enable **Install in game**. Restart the game through scripts/run.ps1 to import assets and refresh environment maps. The editor uses BLENDER, C:/dev/Blender/blender.exe, or the usual editor discovery. Remote editors cannot run this compiler.

From the GhostRelay root in PowerShell, with Blender 5.3 and the editor dependencies installed

```powershell
& C:/dev/Blender/blender.exe -b --factory-startup --python-exit-code 1 --python scripts/room_art/compiler.py -- lz_morgue --camera a
& C:/dev/Blender/blender.exe -b --factory-startup --python-exit-code 1 --python scripts/room_art/compiler.py -- lz_morgue --final
Push-Location editor
node --import tsx server/src/installArt.ts lz_morgue
Pop-Location
.\scripts\run.ps1 --gr-room=lz_morgue --gr-spawn=from_lz_corridor
```

The two Blender calls stage previews and finals under temp/room-art/ROOM/preview and final. Editor builds use unique job folders. The server remembers the latest job per room until restart. Pass its folder name after ROOM to the installer to recover an earlier final. The manifest lists the outputs of that run. Use the packed room.blend timeline to switch cameras. Source edits belong in the room spec, profiles.json or the kit. Manual blend edits do not survive compilation.

Installation replaces the paintings, state variants and door images listed in the manifest and adds cam_ID_art_depth.png. It checks all cameras, door pairs and the input stamp. The previous files are copied to the printed backup folder under temp/room-art/backups. To revert, remove only the newly introduced files listed in added.json, restore the backed-up PNG and import files, then reimport. Keep the backup until review is complete. A manual replacement of a compiled painting must also replace or remove its art depth. Greybox exports retain their own depth. Rebuild after geometry or camera edits.

## Authoring from the editor

1. Create a room with grid-aligned walls on the map. Select the floor or clear the selection and expand **Environment**. Choose a building, floor, walls, ceiling and any door override. Building defaults follow the room prefix, and overrides are local to the room.
2. Select a primitive. **Blender Art** provides searchable thumbnails. Choose **Editor shape** for a primitive or joined parts. Stretch, preserve proportions or repeat library models across the width. The repeat count is limited to 12. The resize button also changes the gameplay bounds. Check clearance after resizing. Selecting a model alone keeps the existing collision.
3. Set the main material, wear and optional glow. Fixtures and displays retain their own materials. Use the existing editor colour with **Use prop colour**. Live game models are excluded. Restore defaults to use automatic detailing.
4. Save, preview and install through **Backdrops**. The modelling viewport continues to show proxies. The packed scene, depth and colour come from the same fitted meshes. The authored subway keeps its own layout. Its ticket machine, vending unit and fare reader are reusable as separate assets.

### Lighting

New rooms start with **Sync with game** and a warm ceiling source plus a cool fill. Keep **Room brightness** at 1× for normal scenes. Lower it deliberately for a darker scene. This multiplies the lights at export and preserves their editable energy. **Backdrop exposure** changes only the rendered photograph. In sync mode use the lights inspector for position, colour, energy and range, then rerender. The Lit viewport previews those inputs. The Cycles compiler replaces preset lamp objects with the editor sources. Emissive screens, strips, ambient illumination and reflections still differ between renderers. Character and fixed-prop energy differ slightly in Godot by design.

Existing rooms keep their lighting. **Kit lighting** uses the authored fixtures. **Kit + Blender watts** adds independent point lights based on the old wattage field. Only Sync uses the gameplay falloff. The Cycles conversion is calibrated at 62 watts per unit of character light energy at one metre. See game/rooms/room_main.gd and [Godot 4.7 omni attenuation](https://github.com/godotengine/godot/blob/4.7/servers/rendering/renderer_rd/shaders/scene_forward_lights_inc.glsl#L413-L420). The first four lights cast shadows. Later lights provide reduced fill.

### Maintaining the library

The industrial builders generate their assets in local coordinates for fitting. The three transit assemblies are packed in library/transit.blend. To refresh them after changing the station, first compile lt_subway, then run these commands from the repository root. Inspect the thumbnails and run the test below before installing new room art.

```powershell
& C:/dev/Blender/blender.exe -b --factory-startup temp/room-art/lt_subway/final/room.blend --python-exit-code 1 --python scripts/room_art/extract_transit.py
& C:/dev/Blender/blender.exe -b --factory-startup --python-exit-code 1 --python scripts/room_art/thumbnails.py
Push-Location editor
npm run build
node tests/authorArt.mjs
Pop-Location
```

The test creates a disposable room in temp/room-art and exercises saving, reload, rendering and installation through the editor. It leaves the scratch room available for visual checks.

## Building another room

The prefix before the first underscore selects a building. Add its shared door finish (steel or enamel), lamp RGB, key, accent, exposure and kit in profiles.json. Unknown prefixes use lz defaults. The industrial kit fits orthogonal floors, including L-shaped halls. It derives door positions from door_DESTINATION props or the nearest wall to each zone. Use shut_NAME for sealed openings. The orthographic portraits reuse the same geometry and signs. Split transitions expect a 1.4 by 2.3 metre image with a 1.044 metre opening. Ladders and dedicated lift animations retain their own presentation.

Assign props by relief tag or override names in the room profile's props map. Available modules include cold, bench, clipboard, console, vent, counter, sandbags, flood, banner and shutter for sealed openings. Use omit for objects drawn at runtime. Check warnings for box substitutes. Lights use [x, z, height, RGB, watts, size, optional target in x z height]. A sets entry adds a lined recess through the cabinet and wall and removes the drawer face in that story state. Both paintings share the closed depth, so keep actors and dynamic props outside the cavity and allow two metres behind the face. Check gameplay, dynamic props and sight lines in game. Arbitrary architecture, glass and custom fixtures may need new modules.

The authored station kit combines spec geometry with fitted detailing. Its layout stamp blocks geometry drift. Refit the set and verify camera and gameplay alignment before updating that stamp with plan.layout(spec). The library stores source Forma parts with their meshes, surface textures, wear masks, station decals and the reference used for diagnostic screen UVs.

Run npm run typecheck, npm test, npm run build, node tests/e2e.mjs and node tests/roomArt.mjs from editor. The last test needs local Blender and uses a scratch room.

## Lazaret pressure doors

The lz building uses the pressure model. Its formed leaf, perimeter channels, reader, indicator, window, grilles and threshold are assembled in pressure_door.py. A sealed roller shutter keeps its own geometry. Each room supplies the sign. Door portraits are rendered after the camera passes with fixed studio lights. Their brightness will vary from the room lighting. Use the same door assembly and artwork for both.

Rebuild the rounded inspection rim from the repo root with Forma if the window profile changes.

```powershell
Get-Content scripts/room_art/library/inspection.forma | & ..\forma\target\release\forma.exe eval --strict --scene --out scripts/room_art/library/inspection.glb --render temp/inspection.png --view iso
```

The shared model uses library/lazaret_door.png, a 1024 by 1536 unlit texture generated from the morgue reference and a front view of the assembly. It is UV mapped once across both formed leaves. The enamel occupies columns 121 through 902. The left and right strips supply the steel rails and the header uses a rotated steel crop. The image drives base colour, microrelief and roughness. The earlier oxidation.png and oxidation.api.json are ComfyUI material studies.

To replace the texture, generate one full-height pale painted steel sheet bordered by two different charcoal steel strips, each about 12 percent of the width. Request localized pinprick rust and runoff near the top, a cleaner middle and asymmetric scuffs at the foot. Keep lettering, panel lines, shadows and hardware out of the texture. Align the UV boundaries in pressure_door.py if the strip widths change. The frame sits in a 65 mm wall rebate. The lamp sits 19 mm behind the face of the header and the keys sit 3 mm behind the jamb, within a blackened reader case. Verify that the header lens and all three columns of keys remain visible after changing the bevel or lamp depth.

Recompile the affected rooms. From editor, run `node tests/pressureDoor.mjs lz_morgue final` to check a final build before installation. Replace the last argument with the job folder name when using the editor.

## Refrigerated drawers

The industrial kit uses library/drawers.png, an image-generated steel sheet based on the original morgue cabinet finish. The face, casing and label sample the sheet at different scales in world coordinates. Keep it free of hardware, labels and lighting so the geometry can cast its own shadows. The fixed case and the removable face share a local origin. Test the C-03 variant with both cameras whenever changing the latch, label or handles.

## Tank room

Use the commands above with `lz_tank_room`. The lab profile assigns the existing desk, two glass monitors, equipment wall, drawer units and bank screen by prop name. Explicit editor art assignments override these defaults. The door proxies and their reader blocks are skipped because the Hall pressure frame and the separate PURGE assembly include readers. Keep the glass guides up to date if moving either monitor. Check the reference depth at the solid white pixels of each glass mask against compiled depth. Partially covered edge pixels use four samples in the mask and one in the depth map. Check the assembled scene in Godot to see the tanks, movable chair, locker and phone.

The desk and inset panels are original Forma assemblies. Rebuild them from the repository root with Forma on the path, then compile all cameras and install the new room as above.

```powershell
foreach ($part in 'facility','fascia') {
    forma eval --strict --scene --out "scripts/room_art/library/$part.glb" "scripts/room_art/library/$part.forma"
}
```

The room uses the common pressure frame for Hall and a vented swing leaf for decontamination. The laboratory lighting includes both reader lights and the equipment light in the editor. Verify the signs in C, three live tanks in B and both exits in A. The LINK plaque intentionally extends beyond the left edge of C as in the original painting.

### Hall floor reflections

After installing a new Hall final, bake the five floor masks against its compiled depth before restarting the game. The tool excludes tile edges where the mirror solver could fit a tilted plane. Use this only for rooms whose entire flat floor reflects. Keep custom reflection zones and other surfaces separate.

```powershell
New-Item -ItemType Directory -Force temp/room-art/hall-masks | Out-Null
& C:/Users/Phoenixfox/Dev/Godot/Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tools/bake_floor_masks.gd -- lz_hall res://temp/room-art/hall-masks
if ($LASTEXITCODE -eq 0) { Copy-Item temp/room-art/hall-masks/cam_*_reflect.png assets/rooms/lz_hall }
```

### Reverse pressure-door portrait

For a matching split door in a room awaiting its own bake, open the fresh compiled scene in background Blender. For example, with the Server final job named `aisle`, run from the project root.

```powershell
& C:/dev/Blender/blender.exe -b --factory-startup temp/room-art/lz_server/aisle/room.blend --python-exit-code 1 --python scripts/tools/reverse_pressure_door.py -- lz_server lz_west_b3
```

This stages the leaf and frame under `temp/room-art/lz_west_b3/reverse/` using the return sign from the destination spec. Inspect both files and copy them together into the destination room. Repeat after changing the model or label. A full destination bake owns its own portraits. See the [camera and transition review](../../docs/ACT_I_CAMERA_REVIEW.md).

### Compile a batch of rooms

Use unique job names. The survey builds small camera views without a packed scene, door portraits or depth. A final produces the same files as a full editor job. This example uses the two powered rooms.

```powershell
$rooms = @('lz_generator', 'lz_stairwell')
python scripts/room_art/batch.py --job powerSurvey @rooms
python scripts/room_art/batch.py --job powerFinal --final @rooms
if ($LASTEXITCODE) { throw 'Inspect the per-room compile.log files before installation' }
```

By default one Blender background process runs at a time. Use `--workers 2` if GPU memory permits. Rerun the same command after an interruption. Only matching manifests with all listed files and no warnings are reused. The log for each room is in `temp/room-art/ROOM/JOB/compile.log`. Changing a Python module in this kit, a library file or the shared profiles invalidates the batch. Keep those stable until installation.

Inspect the images and both power states first. Install reviewed jobs with the existing backup and stamp checks, then regenerate the reflection environment maps.

```powershell
Push-Location editor
try {
    foreach ($room in $rooms) {
        node --import tsx server/src/installArt.ts $room powerFinal
        if ($LASTEXITCODE) { throw "Installation failed for $room" }
    }
} finally { Pop-Location }
python scripts/tools/room_env.py --force @rooms
```

Run the game import and the [Act I capture checks](../../docs/ACT_I_CAMERA_REVIEW.md). The powered option switches fixture materials and lighting for a second exposure with the same depth. Glass masks and custom reflections still use the editor projection. Re-export them if the underlying geometry moves.

The Lazaret profiles select `lab`, a `facility` name and a `props` mapping keyed by saved primitive name. The fixture builder supplies the beds, work surfaces, storage, plant equipment and stairs. A deliberate `omit` can represent a part integrated into a larger assembly. Preserve the names when using the profiles. The editor's explicit per-prop overrides take precedence. The original six inset textures use UV coordinates measured on a 320 by 180 preview of the original paintings. Replacing an inset requires matching its UV quadrilateral. Never sample the current output of a build as its own input.

## Facility floor finish

The industrial concrete floor uses `materials.wear` with the lab flag. World-space wear, fine pits and stains break up the surface. Ambient occlusion deposits dirt near walls and props. The roughness starts at 0.46 and varies with the wear maps. Adjust the final roughness in that function because it overrides the initial ramp. Other floor materials bypass this finish.

The editor reflection layer affects moving characters independently. For a dry room with a floor layer, use strength 0.05 and blur 6 px. Leave other surfaces at their own settings. Compare low and elevated cameras for reflected light streaks and for detail in the shadows. Recompile both power states and all removable props when changing the material.

## Match the painting before dressing the room

1. Compare every camera to the approved pre-Blender painting. Record the furniture footprint, outline, number of bays, glass or solid panels, latch, keypad, material and signs of use. Check puzzle text, panels and events before selecting a model. Aim for 85–95% visual similarity by eye. A different furniture type fails review regardless of how close the surrounding walls look.
2. Select the intended fitting in Blender Art. For automatic selection bind the prop name under rooms → room id → props in profiles.json. Use medlock for the locked drug cabinet. The keypad panel still owns the code. A new locked cabinet needs its own gameplay panel and event bindings. The model alone grants no interaction.
3. For a new front, retain an approved image in library, record its provenance in assets/CREDITS.md and trace the four face corners in fittings.py. Project the quadrilateral onto the correct face, check a second angle and model prominent rails and handles separately. Baked highlights and painted contents have no independent parallax. Use dedicated geometry for parts that move or break the silhouette.
4. Compose small clusters around evidence of a task, such as a sample tray at triage or pans by the stove. Leave walking lines and puzzle approaches clear. The editor offers individual decorative assets as props. Turn blocking off for loose details. In profiles.json each dressing row is [kind, support, x, z, yawDegrees]. For example, ["specimens", "station", 0.6, 0.03, 0] sits on the station. Distances are world-axis metres from the prop centre or absolute for "floor". Recheck offsets after rotating or resizing a support. Moving a prop moves its cluster. Removing the support or assigning explicit art suppresses the automatic cluster. Use static supports only. Keep pickups and removable props separate.
5. Register new choices in editor/shared/roomArt.ts and the inspector size table. Regenerate fitting thumbnails from the repo root.

```powershell
& C:/dev/Blender/blender.exe -b --factory-startup --python-exit-code 1 --python scripts/room_art/thumbnails.py -- --fittings
```

Preview every camera, including both power or removal states. Compare the furniture directly to its source at full size. Verify silhouette, puzzle readability, contact shadows, depth and walkable clearance. Regenerate finals, install through the editor, refresh room environment maps and repeat the Act I capture checks. Keep newly framed shots separate from like-for-like texture comparisons.

## Directing a room with light

The Cafeteria, Stairwell and Medbay profiles set `layered_finish` to true. This selects the weathered surface library and extra fixture detail. Review geometry and fixture placement for each new layout first. Room-specific lamps and dressing are authored for those three rooms.

1. Choose what the player should notice first. In the Cafeteria a warm pool picks out the clue alongside the kitchen exit, cold spill traces the aisle and a weak pink reflection comes from the machine. In the Stairwell red light marks the break. Keep both power states legible. In Medbay the bed heads stay cold and the medicine stock remains visible behind the lock.
2. Use synced editor lights for each principal source. Set position, colour, energy and range, with the four most important lights first for shadows. Local Cycles lights tagged `bounce` survive the preset cleanup and scale with room brightness. Use these for short spill around visible fixtures. They do not cast extra lights onto actors in Godot.
3. Preview all angles at once. Check leg silhouettes against the floor, empty space beside doors, the first point of focus and any clipped highlights. Adjust range and spill before exposure. Check the real character, puzzle props and every alternate state after installing. Run the Act I camera and door reviews described in docs/ACT_I_CAMERA_REVIEW.md.

### Generated material sources

The following built-in ImageGen prompts produced the source images. Keep the approved PNGs under library for repeatable builds. Regeneration produces variations. Check quadrant boundaries and UV crops in materials.py and industrial.py before accepting a new atlas. No image service is needed to compile.

**lz_surface.png**

Square very high resolution realistic game PBR texture atlas. Exactly four equal contiguous square material samples in a precise 2 by 2 grid. Each quadrant fills its entire quarter right out to the edge, NO padding margins labels or gaps. High detail photogrammetry quality, flattened albedo map, orthographic perpendicular surface, zero perspective, fully diffuse neutral illumination with NO shadows, highlights, vignetting or lighting gradient. Materials from a neglected industrial underground medical research facility, tactile and cinematic, believable subtle grime not a ruined building. Top left quadrant aged pearl-grey medical enamel wall cladding: four vertical steel sheet sections, very fine dark seams and tiny round recessed fasteners near the seams, brownish dried drip trails of different lengths from the top, hand scuffs, subtle chipped enamel near lower edge. Top right weathered medium-grey cast concrete wall of a utility stairwell with formwork streaks, pinholes, varied tiny hairline cracks, dark water seepage from top, tiny exposed mineral deposits, no lines, no pattern. Bottom left quadrant dark cool graphite steel gunmetal, subtle worn brushed metal grain, linear abrasion marks clustered around a few fine scratches, oily fingerprints and small edge chips, not overly rusty, no panels or raised features. Bottom right quadrant silver surgical-grade satin stainless work surface, subtle broad cloudy discoloration with very fine scuff arcs, short scratches and cross grain visible with a few ghosted pale glass ring marks. No objects, NO text. The materials must look like extremely real surfaces, no noise filter.

**inset_lz_trim.png**

A game environment trim sheet for a survival horror adult medical research facility. Orthographic straight-on scan of a flat wall of industrial service panels, no perspective, photorealistic tactile texture, evenly diffuse studio lighting, fine deep shadow in recesses. Exactly FOUR equal-height full-width horizontal bands, stacked touching each other, square canvas, all 4 strips exactly 25 percent height and continuous left to right with no padding around. TOP QUARTER: dark graphite ventilation fin grille in a thick rectangular black steel frame with rusty recessed metal screws and worn edges, two banks of fine horizontal dark louvers. SECOND QUARTER: a row of dark grey utility panel doors, inset plugs, switches, old metal outlet boxes, ventilation perforations, chrome clasps, corroded screw heads and small faded warning labels with a subtle ochre triangular electric symbol. THIRD QUARTER: very detailed row of grimy silver and black metal pipes of different diameters and thin dark teal conduits running horizontally through industrial heavy steel securing bands and brackets; dark black shadow in gaps. BOTTOM QUARTER: pale grey metal maintenance access hatches with recessed black handles, bolts, scratched labels, long streaks of dark oily grime, fingerprints and weathered rusty panel edges. Shot flat dead-on front view, no surroundings, no ceiling or floor, no protruding objects, no people, no readable writing, no neon. Extremely convincing believable worn metal materials, retro industrial, no drawing.

**lz_paving.png**

Create a single square high-resolution seamless albedo texture of a four-metre wide area of worn charcoal gray industrial sealed concrete flooring. Photorealistic professional PBR game texture scan. Perfectly top down orthographic, uniform diffuse lighting, edge to edge, seamless edges. Smooth dark cool grey hard-wearing resin-bound cement, worn by decades of hospital gurneys and foot traffic. A few faint long thin cart wheel scuff arcs, small overlapping shoe scuffs with hints of worn boot tread, micro scratches, dark layers of ground in discoloration and irregular pale cloudy abrasion islands, some tiny pinholes, minute flecks of chipped finish, varied scale. Intricate but restrained, believable purposeful wear, hazy subtle stains, mostly medium dark graphite grey. Surface is unbroken: no seams, no grid, no joints, no graphics, no paint lines, no chunky aggregate or rocks, no standing water, no lights, no shiny reflections, no shadows or gradients. Not a photo of a room. Pure flat material texture.

## Localised surface damage

Use the original room description to identify a source and direction. Keep some clean space in each view. In profiles.json set `clean_lab` to true for the sealed finish. Set `weathering` from 0 (sealed) to 1 (original wear). The B4 east corridor uses 0.5. This blends wall and floor material inputs before lighting. The incident marks keep their own opacity. The existing `layered_finish` rooms retain their own materials. Check one camera at a time for visibility and compare all views together before installation. Contact dirt follows geometry.

An `incidents` row has the form `[kind, face, x, height, z, width, length, angleDegrees, opacity]`. Use metres in room coordinates. Faces are floor, north, south, east and west. Use pool, spray, print, spill or gouge. Angles turn in the surface plane. Negative width mirrors the print. Keep the centre on the surface within 13 cm. The material uses the world position of each shading point, preserving tile gaps, occlusion and camera alignment. Check placement again if a wall moves. The corridor trail uses its named smear prop. Fragments and fallen cups use offsets from named props. Keep liquid away from movable containers that would leave it behind unless the puddle is intentional.

The approved outbreak.png is an input. To replace it, generate a square monochrome two-by-two atlas with isolated black marks on white. Put a dragged pool and directional spray on top and one boot print and four claw gouges below. Leave a completely white perimeter around each quadrant. Validate the mask at every edge before using it.

## Fallen staff

In the editor add a 3D mesh, then choose Fallen staff from the type list. Keep Dynamic enabled, use the box outline, set the mass and rotate local +Z toward the room or table. Use unit scale. For a seated pose set the origin about 23 cm from the wall. Place the table pose on the floor about 26 cm outside the short end of a 75 cm high blocking table. Check for nearby movable chairs. A change to the height or shape of the support requires reviewing the pose. Use the preview in Godot to test physics. Blender renders omit moving actors and scenery.

To rebake both poses from the existing rig, run this from the project root and reimport the models in Godot.

```powershell
& C:/dev/Blender/blender.exe -b --factory-startup --python-exit-code 1 --python scripts/tools/staff_poses.py
```

The room simulation retains one transform per mesh on re-entry. The limbs stay in their authored pose. The slumped model detects its original blocking table using the chest position, then checks the height and footprint at each contact. A tall obstacle without a matching table behaves as an ordinary wall.
