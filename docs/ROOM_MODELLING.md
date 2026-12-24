# Room modelling

Open a room and choose **Architecture** for the outline. Drag vertices in plan. The amber segment starts at the selected point. Split it with **+ point**. Set its wall height to zero to leave the edge open. The floor boundary still contains movement. The roof height is the default for walls without overrides. Open sky removes the roof and uses the panorama in the lit editor view.

## Sketch in the viewport

1. Choose **Modelling** and orient the 3D view before selecting **Create sketch**. Hover to highlight a plane and click its face. Top view also works for horizontal planes.
2. Drag a rectangle or click two opposite corners. For a polygon click points, then click the first point or **Close polygon**. Shift locks a polygon segment to an axis. Backspace removes the last point while drawing.
3. Drag a corner, or drag an edge perpendicular to itself. Select a vertex to change its plane coordinates U and V in metres. Rectangles have width and height fields. **Split next edge** inserts another vertex.
4. Choose **Extrude**. Pull the blue arrow or type the distance and starting offset. Enter commits a numeric field. Select **New body**, **Join** or **Cut**, then **Apply extrusion**. Escape discards the draft. Undo and redo apply to committed edits.
5. Use construction history to revisit a profile, height, face colour or collision setting. Sketch planes are captured at creation. After moving a parent face check dependent operations manually. A cut or join refers to an earlier solid by name.

New bodies can start on planar room geometry or a prop. Join and Cut target solids built from sketches. A floor cut reserves an impassable opening. To make a window in a perimeter wall, set its automatic height to zero, sketch the replacement wall on the floor, then cut its side. A joined feature inherits its parent’s collision setting. Use a separate nonblocking body for overhangs. Keep unreachable detail in the painting.

## Gameplay

The Gameplay sidebar lists area and door triggers together. Select a trigger for its conditions and effects. The original room event list still owns non-spatial rules and ordering. Use doors between rooms, including stairs. For stairs within a room, create a spawn at the destination in the desired camera zone, outside both trigger areas. Select the departure area, choose a landing and optional cinematic, then add stair events. Create the reverse trip separately. Movement stays on a single plane.

## Data

Saving through the editor validates the history, rebuilds the derived mesh and footprints, then writes spec.json and room.json. Never hand-edit baked vertices. Save a changed history through the editor before running Blender. Static paints and depth must be regenerated for changed camera layouts. Existing rooms without sketches keep the original geometry path.
