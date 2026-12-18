# Backdrops: Server floor (`mt_server_floor`)

Act III, The Mast. Status: **placeholder** (greybox renders `cam_<id>.png`).

What each camera sees: [`assets/rooms/mt_server_floor/BACKDROP.md`](../../assets/rooms/mt_server_floor/BACKDROP.md).

To make:
- `cam_a_paint.png` (1920x1080) over `cam_a.png`, keeping its framing and depth
- `cam_b_paint.png` (1920x1080) over `cam_b.png`, keeping its framing and depth
- `cam_c_paint.png` (1920x1080) over `cam_c.png`, keeping its framing and depth
- `cam_fight_paint.png` (1920x1080) over `cam_fight.png`, keeping its framing and depth
- variant `cooled`: `cam_a_paint_cooled.png` (see BACKDROP.md)
- variant `cooled`: `cam_b_paint_cooled.png` (see BACKDROP.md)
- variant `cooled`: `cam_c_paint_cooled.png` (see BACKDROP.md)
- variant `cooled`: `cam_fight_paint_cooled.png` (see BACKDROP.md)
- `env.png` follows from the paintings (room_env.py, D-160)

Door transitions (one painting per door, `door_<id>.png` + `door_<id>_frame.png`, D-129):
- `to_mt_hollow_vats`: the stair door down to the vats
- `to_mt_cooling`: a plant room door, COOLING, frost on its window
- `to_mt_choir_antechamber`: a blast door to the stair up to the top floor, a red HEAT LOCK display beside it
