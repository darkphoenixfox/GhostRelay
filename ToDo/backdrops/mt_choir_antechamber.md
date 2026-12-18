# Backdrops: Choir antechamber (`mt_choir_antechamber`)

Act III, The Mast. Status: **placeholder** (greybox renders `cam_<id>.png`).

What each camera sees: [`assets/rooms/mt_choir_antechamber/BACKDROP.md`](../../assets/rooms/mt_choir_antechamber/BACKDROP.md).

To make:
- `cam_a_paint.png` (1920x1080) over `cam_a.png`, keeping its framing and depth
- `cam_b_paint.png` (1920x1080) over `cam_b.png`, keeping its framing and depth
- `cam_c_paint.png` (1920x1080) over `cam_c.png`, keeping its framing and depth
- `cam_fight_paint.png` (1920x1080) over `cam_fight.png`, keeping its framing and depth
- `env.png` follows from the paintings (room_env.py, D-160)

Door transitions (one painting per door, `door_<id>.png` + `door_<id>_frame.png`, D-129):
- `to_mt_server_floor`: the blast door down to the server floor, half buried in cable
- `to_mt_vey_office`: a tall door of pale wood, H. VEY
- `to_mt_arena`: black double doors with a badge reader and a red lamp above
- `to_mt_choir`: the Choir's tall doors, cyan light pulsing along their seams
