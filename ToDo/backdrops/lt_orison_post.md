# Backdrops: Orison post (`lt_orison_post`)

Act II, Lowtide. Status: **placeholder** (greybox renders `cam_<id>.png`).

What each camera sees: [`assets/rooms/lt_orison_post/BACKDROP.md`](../../assets/rooms/lt_orison_post/BACKDROP.md).

To make:
- `cam_a_paint.png` (1920x1080) over `cam_a.png`, keeping its framing and depth
- `cam_b_paint.png` (1920x1080) over `cam_b.png`, keeping its framing and depth
- `cam_c_paint.png` (1920x1080) over `cam_c.png`, keeping its framing and depth
- `cam_fight_paint.png` (1920x1080) over `cam_fight.png`, keeping its framing and depth
- `env.png` follows from the paintings (room_env.py, D-160)

Door transitions (one painting per door, `door_<id>.png` + `door_<id>_frame.png`, D-129):
- `to_lt_crypt`: a storm drain grate in the yard, a ladder down into the dark
- `to_lt_apartments`: a tower's stair door, a flat number scrawled on it
- `to_lt_server_cafe`: a steel side gate out of the yard, barred on this side
