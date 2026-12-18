# Backdrops: Rooftops (`lt_rooftops`)

Act II, Lowtide. Status: **placeholder** (greybox renders `cam_<id>.png`).

What each camera sees: [`assets/rooms/lt_rooftops/BACKDROP.md`](../../assets/rooms/lt_rooftops/BACKDROP.md).

To make:
- `cam_a_paint.png` (1920x1080) over `cam_a.png`, keeping its framing and depth
- `cam_b_paint.png` (1920x1080) over `cam_b.png`, keeping its framing and depth
- `cam_c_paint.png` (1920x1080) over `cam_c.png`, keeping its framing and depth
- `cam_fight_paint.png` (1920x1080) over `cam_fight.png`, keeping its framing and depth
- variant `lit`: `cam_a_paint_lit.png` (see BACKDROP.md)
- variant `lit`: `cam_b_paint_lit.png` (see BACKDROP.md)
- variant `lit`: `cam_c_paint_lit.png` (see BACKDROP.md)
- variant `lit`: `cam_fight_paint_lit.png` (see BACKDROP.md)
- `env.png` follows from the paintings (room_env.py, D-160)

Door transitions (one painting per door, `door_<id>.png` + `door_<id>_frame.png`, D-129):
- `to_lt_alley`: the top of the fire escape, down to the alley
