# Backdrops: B3 west corridor (`lz_west_b3`)

Act I, The Lazaret. Status: **placeholder** (greybox renders `cam_<id>.png`).

What each camera sees: [`assets/rooms/lz_west_b3/BACKDROP.md`](../../assets/rooms/lz_west_b3/BACKDROP.md).

To make:
- `cam_a_paint.png` (1920x1080) over `cam_a.png`, keeping its framing and depth
- `cam_b_paint.png` (1920x1080) over `cam_b.png`, keeping its framing and depth
- `cam_c_paint.png` (1920x1080) over `cam_c.png`, keeping its framing and depth
- `cam_d_paint.png` (1920x1080) over `cam_d.png`, keeping its framing and depth
- `env.png` follows from the paintings (room_env.py, D-160)

Door transitions (one painting per door, `door_<id>.png` + `door_<id>_frame.png`, D-129):
- `to_lz_north_b3`: a door
- `to_lz_research`: a door
- `to_lz_dorms`: a door
- `to_lz_server`: a door
