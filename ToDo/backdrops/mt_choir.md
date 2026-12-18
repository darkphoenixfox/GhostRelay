# Backdrops: The Choir (`mt_choir`)

Act III, The Mast. Status: **placeholder** (greybox renders `cam_<id>.png`).

What each camera sees: [`assets/rooms/mt_choir/BACKDROP.md`](../../assets/rooms/mt_choir/BACKDROP.md).

To make:
- `cam_a_paint.png` (1920x1080) over `cam_a.png`, keeping its framing and depth
- `cam_b_paint.png` (1920x1080) over `cam_b.png`, keeping its framing and depth
- `cam_c_paint.png` (1920x1080) over `cam_c.png`, keeping its framing and depth
- `cam_fight_paint.png` (1920x1080) over `cam_fight.png`, keeping its framing and depth
- `env.png` follows from the paintings (room_env.py, D-160)

Door transitions (one painting per door, `door_<id>.png` + `door_<id>_frame.png`, D-129):
- `to_mt_choir_antechamber`: the tall doors to the antechamber
- `to_mt_uplink`: a narrow door behind the core, grown shut with cable
