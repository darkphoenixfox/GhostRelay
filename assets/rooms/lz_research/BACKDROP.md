# B3 research lab (`lz_research`)

Act I, The Lazaret. The Termininja patrols the cross-aisle. Keep both approaches and the sealing-date terminal clear. The slumped staff mesh rests on a 750 mm worktop.

## The room

Four specimen benches run north to south. Extraction hoods flank the west sink. A damaged observation pane, gurney and illuminated fridges occupy the east side. Both split-door portraits use the room geometry. The three paired gauges and their supply pipes stay in the background. Godot draws the handles and changes their models on interaction. The clue in Observation calls for A down, B up, C down.

The floor spans 15.07 m east to west and 11.8 m north to south. The ceiling is 4.44 m high. North is negative z.

### Exits

- **B3 west corridor** at (7.26, 0)
- **Tank hall** at (-2.535, -5.625) (initially locked)

## Rebuilding

The editor spec drives `scripts/room_art/research.py`. The two director references are `library/biolab.png` for clinical display and sample details and `library/clinical_tiles.png` for the floor. The latter is a 5 by 5 atlas. Each 590 mm square uses one tile and a quarter-turn orientation. The grout drives relief and roughness. Keep local floor marks in the incident list. Worktop incidents are projected separately in world space above the appropriate bench. The trays, slides and leads use local bench coordinates and move with each workstation. Use `python scripts/room_art/batch.py --job pressurewear --final lz_research` and install the staged set through the room art installer.

Rebuild the two handle states from the project root in PowerShell.

```powershell
foreach ($name in 'coolant_lever','coolant_lever_down') {
    Get-Content "source/forma/$name.forma" -Raw | forma eval --strict --scene --out "assets/models/props/$name.glb"
}
```

## Camera coverage

| Camera | Position | Target | Vertical FOV | Coverage |
|---|---|---|---|---|
| controls | [-0.19, 2.71, 0.78] | [-0.34, 1.13, -5.46] | 56 deg | Coolant bypass and Tank Hall |
| a | [1, 3.74, -2.61] | [-5.6, 0.89, -2.36] | 51 deg | Hoods and west sink |
| b | [1.49, 3.49, 9.78] | [-0.12, 1.22, -0.32] | 47 deg | Wide laboratory view |
| c | [-1.41, 3.46, -2.32] | [5.48, 0.93, -2.28] | 49 deg | West B3 threshold and isolation pane |
| d | [1.22, 3.74, 3.12] | [-5.41, 0.84, 3.17] | 48 deg | Sealing log and staff workstation |
| fight | [-0.42, 3.72, -5.14] | [-0.3, 0.81, 2.64] | 49 deg | South-facing bench aisle |
| e | [-1.6, 3.46, 3.19] | [5.1, 0.94, 3.21] | 48 deg | Cold storage |
| aisle | [-0.35, 3.48, -3.34] | [-0.35, 0.93, 2.57] | 44 deg | Combat cross-aisle |
