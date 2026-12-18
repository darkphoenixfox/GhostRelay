# Backdrops: Atrium (`mt_atrium`)

Act III, The Mast. Status: **placeholder** (greybox renders `cam_<id>.png`).

What each camera sees: [`assets/rooms/mt_atrium/BACKDROP.md`](../../assets/rooms/mt_atrium/BACKDROP.md).

To make:
- `cam_a_paint.png` (1920x1080) over `cam_a.png`, keeping its framing and depth
- `cam_b_paint.png` (1920x1080) over `cam_b.png`, keeping its framing and depth
- `cam_c_paint.png` (1920x1080) over `cam_c.png`, keeping its framing and depth
- `cam_fight_paint.png` (1920x1080) over `cam_fight.png`, keeping its framing and depth
- `env.png` follows from the paintings (room_env.py, D-160)

Door transitions (one painting per door, `door_<id>.png` + `door_<id>_frame.png`, D-129):
- `to_mt_lobby`: the tall glass doors to the lobby
- `to_mt_elevator_hall`: glass doors under the mezzanine, beside the escalator's top: the way up to the office floor
- `to_mt_rnd_lab`: a steel service door, SERVICE STAIR, chained shut from the other side
