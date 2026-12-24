# Pharmacy store (`lz_pharmacy`)

Act I, The Lazaret. Compiled facility pass, pending director review.

**In play**  Descend from maintenance, collect medical supplies and unbolt the north corridor door.

## The room

Rows of boxed medicine sit on two low steel shelving units. A yellow ladder rises through a ceiling hatch at the maintenance threshold. The adjacent corridor door carries a live sliding bolt. Worn inventory labels run along the shelf edges.

The floor spans 7.23 m east to west and 7.8 m north to south. The walls are 3 m high. North is negative z. Coordinates are in metres.

### Exits

- **B4 north corridor** at (0, -3.625) (initially locked)
- **Maintenance passage** at (-2.5, -3.625)

Leave enemies and pickups out of the painting.

## Camera a

From (0.42, 2.83, 3.76) looking at (0.087, 0.7, -1.955), field of view 60.9 degrees vertical. Render colour at 2560x1440 against the registered 1920x1080 depth grid.

Show both northern approaches above the low shelves and the lane alongside the ladder.

In view, nearest first

- shelf (center, 3.0 m)
- shelf (center, 4.9 m)
- B4 north corridor door (center, 7.8 m)
- ladder (center, 7.9 m)
- B3 ladder (left, 8.3 m)

## Camera b

From (-0.64, 2.81, -3.76) looking at (-0.13, 0.391, 1.962), field of view 60.7 degrees vertical. Render colour at 2560x1440 against the registered 1920x1080 depth grid.

Hold the far recovery aisle and the space to turn around either shelf end.

In view, nearest first

- shelf (center, 3.9 m)
- shelf (center, 6.0 m)

## Paint notes

- Keep the render and its depth map aligned. Preserve the floor outline, wall edges and furniture silhouettes.
- Show functional doors closed and keep their thresholds clear.

## Act I visual target

[ImageGen study for camera a](../../../scripts/room_art/library/inset_study_pharmacy.png)

Pharmacy. Two long low refrigerated glass front medicine islands across the frame filled with boxed medicines and amber vials, front one cut by frame. A yellow ladder in rear left up to open ceiling hatch, steel door centered. Wall racks of medicines and pharmacy signs. Emergency inventory left unfinished, loose cartons, prescription slips, one small dark blood transfer, open carton, cool white under shelf lights with soft amber task light at ladder. Leave counter space for pickups.

Keep both Blodex pickup positions and the live bolt clear. Use the generated stock and inventory cards on the side walls. Open the two cartons away from the pickup silhouettes.

Rebuild with the [room art compiler](../../../scripts/room_art/README.md). The editor owns camera framing and lighting. The service_routes module adds fixed detail.
