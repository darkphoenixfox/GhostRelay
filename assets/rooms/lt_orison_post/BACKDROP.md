# Orison post (`lt_orison_post`)

Act II, Lowtide. Draft room (D-290): primitives only, ready for its backdrops.

**In play:** Orison sweepers dug in. Cleared, the equipment locker gives the bridge pass. Unbolts the way to the server cafe.

## The room

Late 22nd century Lowtide, a drowned cyberpunk city in endless rain: towers choked in black cable, neon signs in a dozen scripts bleeding into puddles, rust, wet concrete and plastic sheeting. Outdoors: an Orison purge post in a walled yard: sandbag lines, a prefab command cabin with a dish, a white equipment locker, a burn barrel, floodlights on poles, a pile of burned bodies, Orison banners on the walls of the surrounding towers. Harsh white floodlight against the neon, steam off the wet sandbags.

Size: 12 m wide (x) by 10 m deep (z), walls 4.0 m high. North is the far wall (z = -5.0), south the near wall (z = +5.0).

Doors:
- to **Crypt**: a storm drain grate in the yard, a ladder down into the dark
- to **Defector's flat**: a tower's stair door, a flat number scrawled on it
- to **Server cafe**: a steel side gate out of the yard, barred on this side (starts locked)

Not part of the backdrop (3D models drawn live over it, listed in ToDo): enemies, pickups, and meshes (barrel, crate, gas_canister, traffic_cone).

## Camera a

From (-5.7, 3.75, 4.7) looking at (-3.376, 0.6, 2.376), field of view 60 degrees vertical, 1920x1080.

From the south-west corner high up, looking north-east: the sandbag lines on the right, the command cabin ahead, the white equipment locker and the Orison banners on the north side, the floodlight pole and the tower stair door far right.

In view, nearest first:
- a storm drain grate in the yard, a ladder down into the dark (right, 2.6 m)
- a pile of burned bodies (centre, 4.2 m)
- a sandbag line, steaming in the rain (centre, 6.2 m)
- a prefab Orison command cabin with a satellite dish, a purge order taped to its door (left, 6.4 m)
- a burn barrel, flames licking out (right, 8.1 m)
- a white Orison equipment locker (left, 9.0 m)
- a second sandbag line (centre, 9.6 m)
- a steel side gate out of the yard, barred on this side (right, 10.2 m)

## Camera b

From (1.7, 3.75, 4.7) looking at (1.7, 0.6, 1.413), field of view 60 degrees vertical, 1920x1080.

From the middle of the south side, looking north-west: the burned bodies on the left, the sandbags, the floodlight on the right, the tower stair door, the cabin, the banners and the locker.

In view, nearest first:
- a burn barrel, flames licking out (right, 3.8 m)
- a sandbag line, steaming in the rain (left, 4.9 m)
- a steel side gate out of the yard, barred on this side (right, 5.2 m)
- a second sandbag line (centre, 6.7 m)
- a prefab Orison command cabin with a satellite dish, a purge order taped to its door (left, 7.2 m)
- a floodlight on a pole, blazing (right, 7.7 m)
- a white Orison equipment locker (centre, 8.6 m)
- a tower's stair door, a flat number scrawled on it (centre, 8.8 m)

## Camera c

From (5.7, 3.75, 4.7) looking at (3.376, 0.6, 2.376), field of view 60 degrees vertical, 1920x1080.

From the south-east corner, looking north-west: the burn barrel near on the left, the barred side gate on the right (east wall), the sandbags, the floodlight, the tower stair door, the cabin and the locker beyond.

In view, nearest first:
- a steel side gate out of the yard, barred on this side (right, 4.1 m)
- a burn barrel, flames licking out (centre, 4.5 m)
- a floodlight on a pole, blazing (right, 6.2 m)
- a storm drain grate in the yard, a ladder down into the dark (left, 6.7 m)
- a second sandbag line (centre, 7.0 m)
- a sandbag line, steaming in the rain (centre, 7.8 m)
- a tower's stair door, a flat number scrawled on it (right, 8.7 m)
- a pile of burned bodies (left, 8.8 m)
- a white Orison equipment locker (centre, 10.1 m)

## Camera fight

From (0.0, 3.85, 4.8) looking at (0.0, 0.6, 0.688), field of view 72 degrees vertical, 1920x1080. A fight camera: used while fighting in its zone (the room's middle), so it shows the whole floor from high up.

High over the middle of the south wall, wide (fov 72), looking down across the whole room for fights: the burn barrel and the smouldering bodies either side, the sandbag lines, the cabin, the locker, the banners and the stair door ahead, the side gate on the right.

In view, nearest first:
- a burn barrel, flames licking out (right, 3.9 m)
- a pile of burned bodies (left, 4.0 m)
- a sandbag line, steaming in the rain (centre, 5.0 m)
- a steel side gate out of the yard, barred on this side (right, 5.5 m)
- a second sandbag line (right, 7.0 m)
- a prefab Orison command cabin with a satellite dish, a purge order taped to its door (left, 7.6 m)
- a floodlight on a pole, blazing (right, 8.2 m)
- Orison banners hung on the tower walls round the yard (centre, 8.3 m)
- a white Orison equipment locker (centre, 9.1 m)
- a tower's stair door, a flat number scrawled on it (centre, 9.4 m)

## Paint notes

- Keep the greybox framing: the depth map (`cam_<id>_depth.png`) is made from these primitives, so walls, floor and large furniture must stay where they are. Detail, texture, dirt and light are free.
- Doors are painted closed; the door transition shows them opening.
- Glass props (see-through) need the glass layer in the PSD (D-042).
