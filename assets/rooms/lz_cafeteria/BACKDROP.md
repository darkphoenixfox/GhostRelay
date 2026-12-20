# Cafeteria (`lz_cafeteria`)

Act I, The Lazaret. Cyberpunk lighting pass, pending director review.

**In play**  Cross to the kitchen or read the birthday card on the noticeboard for the medbay clue.

## The room

Four tables form two rows on either side of a clear east-west aisle. Trays sit under failing amber tubes. A serving counter lines the north wall and a dead vending machine stands near the east entrance. A low barricade occupies the southeast corner.

The floor spans 9.07 m east to west and 8 m north to south. The walls are 3 m high. North is negative z. Coordinates are in metres.

### Exits

- **B4 east corridor** at (4.26, 0)
- **Kitchen** at (-4.26, 0)

Leave enemies and pickups out of the painting. The game also draws `cafeteria_chair`, `trash_can`.

## Camera a

From (3.96, 2.76, 0.36) looking at (-2.271, 0.368, 0.079), field of view 63.7 degrees vertical. Render colour at 2560x1440 against the registered 1920x1080 depth grid.

Look toward the kitchen door and the cards pinned beside it. Keep the middle aisle uninterrupted.

In view, nearest first

- table (left, 4.0 m)
- table (right, 4.1 m)
- counter (right, 6.6 m)
- table (center, 6.8 m)
- table (center, 6.9 m)
- noticeboard (center, 8.6 m)
- Kitchen door (center, 8.6 m)

## Camera b

From (-4.05, 2.85, 0.22) looking at (2.269, 0.402, 0.046), field of view 62.4 degrees vertical. Render colour at 2560x1440 against the registered 1920x1080 depth grid.

Lead back to the corridor entrance past the vending machine, with the barricade offset from the door.

In view, nearest first

- table (left, 3.4 m)
- table (right, 3.5 m)
- counter (left, 5.3 m)
- table (center, 5.9 m)
- table (right, 5.9 m)
- barricade (right, 8.0 m)
- vending (center, 8.4 m)
- B4 east corridor door (center, 8.7 m)

## Camera fight

From (0.25, 2.9, 6.45) looking at (0.022, 0.078, -0.001), field of view 63.5 degrees vertical. Render colour at 2560x1440 against the registered 1920x1080 depth grid. Combat view.

Show both rows and the lateral escape lanes around the table ends. Leave the chairs to the game.

In view, nearest first

- table (center, 5.3 m)
- barricade (right, 5.6 m)
- table (left, 5.8 m)
- noticeboard (left, 6.9 m)
- B4 east corridor door (right, 7.9 m)
- table (center, 8.2 m)
- Kitchen door (left, 8.2 m)
- table (center, 8.5 m)
- vending (right, 9.0 m)
- counter (center, 10.2 m)

## Paint notes

The four tables have thin brushed steel tops, corner legs, recessed panels and low crossbars. The gaps beneath them show only floor inside their footprints. Three sealed meal hatches line the wall above the counter. The third is empty. Keep the cracked graphite vending machine, yellow-striped steel barricade and red birthday card consistent between views. The south wall reads MESS / 04. Cyan aisle lights lead between paired sliding doors. Warm light picks out the noticeboard beside the kitchen.

- Test each raised tray and cup against the opposite aisle and the combat view. Keep the magazine position clear on the northeast table. Leave room to pass both ends of the serving canopy.
- Show functional doors closed and keep their thresholds clear.

Match the dark steel split slider in lz_corridor, including the center seam and recessed grips.
