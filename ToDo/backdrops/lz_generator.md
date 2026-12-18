# Backdrops: Generator room (`lz_generator`)

Act I, The Lazaret. Status: **placeholder** (greybox renders `cam_<id>.png`).

What each camera sees: [`assets/rooms/lz_generator/BACKDROP.md`](../../assets/rooms/lz_generator/BACKDROP.md).

To make:
- `cam_a_paint.png` (1920x1080) over `cam_a.png`, keeping its framing and depth
- `cam_b_paint.png` (1920x1080) over `cam_b.png`, keeping its framing and depth
- variant `powered`: `cam_a_paint_powered.png` (see BACKDROP.md)
- variant `powered`: `cam_b_paint_powered.png` (see BACKDROP.md)
- `env.png` follows from the paintings (room_env.py, D-160)

Door transitions (one painting per door, `door_<id>.png` + `door_<id>_frame.png`, D-129):
- `to_lz_stairwell`: the plant room door to the stairwell
