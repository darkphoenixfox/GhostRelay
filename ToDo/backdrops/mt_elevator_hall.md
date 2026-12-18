# Backdrops: Elevator hall (`mt_elevator_hall`)

Act III, The Mast. Status: **placeholder** (greybox renders `cam_<id>.png`).

What each camera sees: [`assets/rooms/mt_elevator_hall/BACKDROP.md`](../../assets/rooms/mt_elevator_hall/BACKDROP.md).

To make:
- `cam_a_paint.png` (1920x1080) over `cam_a.png`, keeping its framing and depth
- `cam_b_paint.png` (1920x1080) over `cam_b.png`, keeping its framing and depth
- `env.png` follows from the paintings (room_env.py, D-160)

Door transitions (one painting per door, `door_<id>.png` + `door_<id>_frame.png`, D-129):
- `to_mt_atrium`: the glass doors down to the atrium's escalator
- `to_mt_rnd_lab`: the private lift: brass and steel doors with two executive key slots
- `to_mt_archive`: a plain grey door, RECORDS, with an access terminal
- `to_mt_offices`: glass doors to the open-plan offices
- `to_mt_boardroom`: tall double doors of dark wood, BOARDROOM in brass
