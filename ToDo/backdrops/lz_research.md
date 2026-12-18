# Backdrops: B3 research lab (`lz_research`)

Act I, The Lazaret. Status: **placeholder** (greybox renders `cam_<id>.png`).

What each camera sees: [`assets/rooms/lz_research/BACKDROP.md`](../../assets/rooms/lz_research/BACKDROP.md).

To make:
- `cam_a_paint.png` (1920x1080) over `cam_a.png`, keeping its framing and depth
- `cam_b_paint.png` (1920x1080) over `cam_b.png`, keeping its framing and depth
- `cam_fight_paint.png` (1920x1080) over `cam_fight.png`, keeping its framing and depth
- `env.png` follows from the paintings (room_env.py, D-160)

Door transitions (one painting per door, `door_<id>.png` + `door_<id>_frame.png`, D-129):
- `to_lz_stairwell`: the stairwell door, B3
- `to_lz_observation`: a narrow door marked OBSERVATION
- `to_lz_tank_hall`: a pressure door marked TENANT: VATS, with coolant warning lights
- `to_lz_server`: a server room door with a card reader (dead)
- `to_lz_dorms`: a plain door marked STAFF QUARTERS
- `to_lz_security`: a reinforced door with an Orison card reader: SECURITY
