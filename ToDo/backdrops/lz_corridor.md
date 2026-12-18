# Backdrops: B4 east corridor (`lz_corridor`)

Act I, The Lazaret. Status: **placeholder** (greybox renders `cam_<id>.png`).

What each camera sees: [`assets/rooms/lz_corridor/BACKDROP.md`](../../assets/rooms/lz_corridor/BACKDROP.md).

To make:
- `cam_a_paint.png` (1920x1080) over `cam_a.png`, keeping its framing and depth
- `cam_b_paint.png` (1920x1080) over `cam_b.png`, keeping its framing and depth
- `cam_c_paint.png` (1920x1080) over `cam_c.png`, keeping its framing and depth
- `env.png` follows from the paintings (room_env.py, D-160)

Door transitions (one painting per door, `door_<id>.png` + `door_<id>_frame.png`, D-129):
- `to_lab_storage`: the decontamination airlock door back to Lab Storage, steel with a round window
- `to_lz_cafeteria`: double swing doors with porthole windows, CAFETERIA above
- `to_lz_medbay`: a white door with a red cross and MEDBAY
- `to_lz_morgue`: a heavy steel door marked MORTUARY, NO ENTRY
- `to_lz_stairwell`: a fire door to the stairwell, B4 painted beside it
