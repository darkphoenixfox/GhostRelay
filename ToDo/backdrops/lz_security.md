# Backdrops: Security wing (`lz_security`)

Act I, The Lazaret. Status: **placeholder** (greybox renders `cam_<id>.png`).

What each camera sees: [`assets/rooms/lz_security/BACKDROP.md`](../../assets/rooms/lz_security/BACKDROP.md).

To make:
- `cam_a_paint.png` (1920x1080) over `cam_a.png`, keeping its framing and depth
- `cam_b_paint.png` (1920x1080) over `cam_b.png`, keeping its framing and depth
- `cam_fight_paint.png` (1920x1080) over `cam_fight.png`, keeping its framing and depth
- `env.png` follows from the paintings (room_env.py, D-160)

Door transitions (one painting per door, `door_<id>.png` + `door_<id>_frame.png`, D-129):
- `to_lz_research`: the reinforced door to the lab
- `to_lz_armory`: a steel door with a keypad: ARMORY
- `to_lz_maintenance`: a service door marked MAINTENANCE
- `to_lz_checkpoint`: a heavy door to the checkpoint
