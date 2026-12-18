# Backdrops: Sluice house (`lt_sluice`)

Act II, Lowtide. Status: **placeholder** (greybox renders `cam_<id>.png`).

What each camera sees: [`assets/rooms/lt_sluice/BACKDROP.md`](../../assets/rooms/lt_sluice/BACKDROP.md).

To make:
- `cam_a_paint.png` (1920x1080) over `cam_a.png`, keeping its framing and depth
- `cam_b_paint.png` (1920x1080) over `cam_b.png`, keeping its framing and depth
- `cam_fight_paint.png` (1920x1080) over `cam_fight.png`, keeping its framing and depth
- variant `drained`: `cam_a_paint_drained.png` (see BACKDROP.md)
- variant `drained`: `cam_b_paint_drained.png` (see BACKDROP.md)
- variant `drained`: `cam_fight_paint_drained.png` (see BACKDROP.md)
- `env.png` follows from the paintings (room_env.py, D-160)

Door transitions (one painting per door, `door_<id>.png` + `door_<id>_frame.png`, D-129):
- `to_lt_canal`: the iron door to the canal
