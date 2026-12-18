# Backdrops: Vey's office (`mt_vey_office`)

Act III, The Mast. Status: **placeholder** (greybox renders `cam_<id>.png`).

What each camera sees: [`assets/rooms/mt_vey_office/BACKDROP.md`](../../assets/rooms/mt_vey_office/BACKDROP.md).

To make:
- `cam_a_paint.png` (1920x1080) over `cam_a.png`, keeping its framing and depth
- `cam_b_paint.png` (1920x1080) over `cam_b.png`, keeping its framing and depth
- `env.png` follows from the paintings (room_env.py, D-160)

Door transitions (one painting per door, `door_<id>.png` + `door_<id>_frame.png`, D-129):
- `to_mt_choir_antechamber`: the door to the antechamber
- `to_mt_roof_garden`: glass doors out to the roof garden, rain streaming down them
