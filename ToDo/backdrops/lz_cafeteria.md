# Backdrops: Cafeteria (`lz_cafeteria`)

Act I, The Lazaret. Cyberpunk lighting pass ready for director review.

What each camera sees: [`assets/rooms/lz_cafeteria/BACKDROP.md`](../../assets/rooms/lz_cafeteria/BACKDROP.md).

Rendered for review
- `cam_a_paint.png` (1920x1080) over `cam_a.png`, keeping its framing and depth
- `cam_b_paint.png` (1920x1080) over `cam_b.png`, keeping its framing and depth
- `cam_fight_paint.png` (1920x1080) over `cam_fight.png`, keeping its framing and depth
- `env.png` follows from the paintings (room_env.py, D-160)

Door transitions (one painting per door, `door_<id>.png` + `door_<id>_frame.png`, D-129):
- `to_lz_corridor`: a door
- `to_lz_kitchen`: a door
