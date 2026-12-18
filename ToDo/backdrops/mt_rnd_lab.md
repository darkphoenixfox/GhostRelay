# Backdrops: R&D lab (`mt_rnd_lab`)

Act III, The Mast. Status: **placeholder** (greybox renders `cam_<id>.png`).

What each camera sees: [`assets/rooms/mt_rnd_lab/BACKDROP.md`](../../assets/rooms/mt_rnd_lab/BACKDROP.md).

To make:
- `cam_a_paint.png` (1920x1080) over `cam_a.png`, keeping its framing and depth
- `cam_b_paint.png` (1920x1080) over `cam_b.png`, keeping its framing and depth
- `cam_fight_paint.png` (1920x1080) over `cam_fight.png`, keeping its framing and depth
- the glass layer in the PSD for the see-through props (D-042)
- `env.png` follows from the paintings (room_env.py, D-160)

Door transitions (one painting per door, `door_<id>.png` + `door_<id>_frame.png`, D-129):
- `to_mt_atrium`: the service stair door down to the atrium, a heavy bolt on this side
- `to_mt_elevator_hall`: the private lift's brass doors
- `to_mt_hollow_vats`: a pressure door marked VESSEL PRODUCTION
