# Backdrops: Tram depot (`lt_tram_depot`)

Act II, Lowtide. Status: **placeholder** (greybox renders `cam_<id>.png`).

What each camera sees: [`assets/rooms/lt_tram_depot/BACKDROP.md`](../../assets/rooms/lt_tram_depot/BACKDROP.md).

To make:
- `cam_a_paint.png` (1920x1080) over `cam_a.png`, keeping its framing and depth
- `cam_b_paint.png` (1920x1080) over `cam_b.png`, keeping its framing and depth
- `cam_c_paint.png` (1920x1080) over `cam_c.png`, keeping its framing and depth
- `cam_fight_paint.png` (1920x1080) over `cam_fight.png`, keeping its framing and depth
- `env.png` follows from the paintings (room_env.py, D-160)

Door transitions (one painting per door, `door_<id>.png` + `door_<id>_frame.png`, D-129):
- `to_lt_market`: the shutter to the market
- `to_lt_depot_office`: a door with frosted glass: DISPATCH
