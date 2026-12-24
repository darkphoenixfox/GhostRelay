# Morgue (`lz_morgue`)

Act I, The Lazaret. Painted pass, pending director review.

**In play**  The clipboard identifies drawer 2 as the power core cache and warns about drawer 3.

## The room

Eight steel drawers sit in two tiers along the west wall. Cold surgical light picks up drain channels in two autopsy tables. The insulated cold store door stands south of the drawer bank at z = 2.65. The clipboard hangs north of the east corridor door at z = -1.12.

The floor spans 6 m east to west and 8.8 m north to south. The walls are 3 m high. North is negative z. Coordinates are in metres.

### Exits

- **B4 east corridor** at (2.725, 0)

Leave enemies and pickups out of the painting. The game also draws `bucket`, `med_cart`.

## Camera a

From (1.36, 2.1, 4.03) looking at (-0.45, 0.79, -1.62), vertical FOV 54 degrees. Keep the C-02 and C-03 latches readable on the left and the clipboard on the right. The case register is above the cart.

## Camera b

From (1.86, 1.72, -3.96) looking at (-0.42, 1.02, 1.58), vertical FOV 56 degrees. Frame the shrouded body in the foreground with a sightline to the return lane and cold store.

## Rebuild

Keep the named postmortem_1 and postmortem_2 lights over their respective tables. The mortuary kit in scripts/room_art/mortuary.py locates the lamp heads from those editor lights. The sealed bag is static scenery, separate from the C-03 enemy. The editor's Blender room art final build renders both cameras at 2560x1440, matching art depth, open C-03 variants and door portraits. Install together and refresh the environment map with `python scripts/tools/room_env.py lz_morgue`.

The ceiling carriages and surgical arms bake with each lamp. Rebuild the retractor head from the project root with `forma eval --strict --scene --out scripts/room_art/library/retractor.glb scripts/room_art/library/retractor.forma` before baking if its source changes. The four cold_haze emitters are live effects controlled through the editor particle library and room emitters. Keep them out of the baked backdrop.
