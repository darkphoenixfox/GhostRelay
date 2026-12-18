# Backdrops: B4 stairwell (`lz_stairwell`)

Act I, The Lazaret. Status: **placeholder** (greybox renders `cam_<id>.png`).

What each camera sees: [`assets/rooms/lz_stairwell/BACKDROP.md`](../../assets/rooms/lz_stairwell/BACKDROP.md).

To make:
- `cam_a_paint.png` (1920x1080) over `cam_a.png`, keeping its framing and depth
- `cam_b_paint.png` (1920x1080) over `cam_b.png`, keeping its framing and depth
- variant `powered`: `cam_a_paint_powered.png` (see BACKDROP.md)
- variant `powered`: `cam_b_paint_powered.png` (see BACKDROP.md)
- `env.png` follows from the paintings (room_env.py, D-160)

Door transitions (one painting per door, `door_<id>.png` + `door_<id>_frame.png`, D-129):
- `to_hall`: a fire door to the hall, with a heavy bolt on this side
- `to_lz_corridor`: the fire door to the corridor
- `to_lz_generator`: a yellow-striped plant room door, DANGER HIGH VOLTAGE
- `to_lz_research`: the top of the stairs behind the red security shutter
- `to_lz_maintenance`: a maintenance hatch high on the wall, a ladder up to it
