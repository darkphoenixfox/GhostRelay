# Backdrops: Night market (`lt_market`)

Act II, Lowtide. Status: **placeholder** (greybox renders `cam_<id>.png`).

What each camera sees: [`assets/rooms/lt_market/BACKDROP.md`](../../assets/rooms/lt_market/BACKDROP.md).

To make:
- `cam_a_paint.png` (1920x1080) over `cam_a.png`, keeping its framing and depth
- `cam_b_paint.png` (1920x1080) over `cam_b.png`, keeping its framing and depth
- `cam_c_paint.png` (1920x1080) over `cam_c.png`, keeping its framing and depth
- `cam_fight_paint.png` (1920x1080) over `cam_fight.png`, keeping its framing and depth
- `env.png` follows from the paintings (room_env.py, D-160)

Door transitions (one painting per door, `door_<id>.png` + `door_<id>_frame.png`, D-129):
- `to_lt_subway`: the subway stairs going down, a LOWTIDE CENTRAL sign over them
- `to_lt_clinic`: a stall's back flap with a red cross daubed on it
- `to_lt_alley`: the mouth of a neon alley between two towers
- `to_lt_noodle_bar`: a noodle bar's sliding door under a red neon bowl
- `to_lt_canal`: the canal gate, iron bars with a heavy chain and padlock
- `to_lt_tram_depot`: the depot street's rolled-down shutter, its motor dead
- `to_lt_pawnshop`: the pawnshop's barred door under a pink WE BUY PARTS sign
