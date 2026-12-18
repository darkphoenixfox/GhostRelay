# Backdrops: Canal (`lt_canal`)

Act II, Lowtide. Status: **placeholder** (greybox renders `cam_<id>.png`).

What each camera sees: [`assets/rooms/lt_canal/BACKDROP.md`](../../assets/rooms/lt_canal/BACKDROP.md).

To make:
- `cam_a_paint.png` (1920x1080) over `cam_a.png`, keeping its framing and depth
- `cam_b_paint.png` (1920x1080) over `cam_b.png`, keeping its framing and depth
- `cam_c_paint.png` (1920x1080) over `cam_c.png`, keeping its framing and depth
- `cam_fight_paint.png` (1920x1080) over `cam_fight.png`, keeping its framing and depth
- variant `drained`: `cam_a_paint_drained.png` (see BACKDROP.md)
- variant `drained`: `cam_b_paint_drained.png` (see BACKDROP.md)
- variant `drained`: `cam_c_paint_drained.png` (see BACKDROP.md)
- variant `drained`: `cam_fight_paint_drained.png` (see BACKDROP.md)
- `env.png` follows from the paintings (room_env.py, D-160)

Door transitions (one painting per door, `door_<id>.png` + `door_<id>_frame.png`, D-129):
- `to_lt_market`: the iron gate to the market
- `to_lt_sluice`: the sluice house's iron door
- `to_lt_church`: the culvert arch under the old town, flooded to its keystone (open and dripping when drained)
