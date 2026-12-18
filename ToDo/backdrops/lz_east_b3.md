# Backdrops: B3 east corridor (`lz_east_b3`)

Act I, The Lazaret. Status: **placeholder** (greybox renders `cam_<id>.png`).

What each camera sees: [`assets/rooms/lz_east_b3/BACKDROP.md`](../../assets/rooms/lz_east_b3/BACKDROP.md).

To make:
- `cam_a_paint.png` (1920x1080) over `cam_a.png`, keeping its framing and depth
- `cam_b_paint.png` (1920x1080) over `cam_b.png`, keeping its framing and depth
- `cam_c_paint.png` (1920x1080) over `cam_c.png`, keeping its framing and depth
- `cam_d_paint.png` (1920x1080) over `cam_d.png`, keeping its framing and depth
- `cam_e_paint.png` (1920x1080) over `cam_e.png`, keeping its framing and depth
- `cam_f_paint.png` (1920x1080) over `cam_f.png`, keeping its framing and depth
- `cam_g_paint.png` (1920x1080) over `cam_g.png`, keeping its framing and depth
- `cam_fight_paint.png` (1920x1080) over `cam_fight.png`, keeping its framing and depth
- `env.png` follows from the paintings (room_env.py, D-160)

Door transitions (one painting per door, `door_<id>.png` + `door_<id>_frame.png`, D-129):
- `to_lz_security`: a door
- `to_lz_checkpoint`: a door
- `to_lz_maintenance`: a door
