# Backdrops: Pawnshop (`lt_pawnshop`)

Act II, Lowtide. Status: **placeholder** (greybox renders `cam_<id>.png`).

What each camera sees: [`assets/rooms/lt_pawnshop/BACKDROP.md`](../../assets/rooms/lt_pawnshop/BACKDROP.md).

To make:
- `cam_a_paint.png` (1920x1080) over `cam_a.png`, keeping its framing and depth
- `cam_b_paint.png` (1920x1080) over `cam_b.png`, keeping its framing and depth
- the glass layer in the PSD for the see-through props (D-042)
- `env.png` follows from the paintings (room_env.py, D-160)

Door transitions (one painting per door, `door_<id>.png` + `door_<id>_frame.png`, D-129):
- `to_lt_market`: the barred door to the market
