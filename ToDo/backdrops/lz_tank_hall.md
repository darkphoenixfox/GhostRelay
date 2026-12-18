# Backdrops: Tank hall (`lz_tank_hall`)

Act I, The Lazaret. Status: **placeholder** (greybox renders `cam_<id>.png`).

What each camera sees: [`assets/rooms/lz_tank_hall/BACKDROP.md`](../../assets/rooms/lz_tank_hall/BACKDROP.md).

To make:
- `cam_a_paint.png` (1920x1080) over `cam_a.png`, keeping its framing and depth
- `cam_b_paint.png` (1920x1080) over `cam_b.png`, keeping its framing and depth
- `cam_c_paint.png` (1920x1080) over `cam_c.png`, keeping its framing and depth
- the glass layer in the PSD for the see-through props (D-042)
- `env.png` follows from the paintings (room_env.py, D-160)

Door transitions (one painting per door, `door_<id>.png` + `door_<id>_frame.png`, D-129):
- `to_lz_research`: the pressure door to the lab
