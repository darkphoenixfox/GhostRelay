# Staff dorms (`lz_dorms`)

Act I, The Lazaret. Compiled facility pass, pending director review.

**In play**  Search the west lockers for the armory code and the low southeast bunk for the photograph.

## The room

The 15.07 × 9.91 m dorm has eight double sleeping pods along the north and south walls. Four tubular cots split the floor into two aisles. Leave the cross passage open between the centre pairs for the patrol. Keep the east corridor threshold and the sealed showers clear. The locker with the note is on the west wall, the photograph on the southeast bed and the kettle table beside the south bunks.

## Camera coverage

- **A** covers the west lockers, table and Blodex bed.
- **B** looks along the centre cots from the west, across the patrol route.
- **C** looks down the aisle to the east door and photograph.
- **D** frames the shower shutter between two pods on approach.
- **Fight** covers the northeast aisle by the corridor door.

## Rebuild

Save layout and lights in the room editor. Blocking props define the pod, locker, cot, case and bag footprints. The chair, stool, bucket, cardboard box, pickups, enemies and haze are live game objects. Keep the floor, lights and camera data in spec.json.

The industrial compiler calls scripts/room_art/dorms.py. Locker faces and blanket folds sample the supplied reference in library/inset_berths.png. The photograph on the lower east bed uses library/inset_first_day.png, copied from assets/scenes/first_day.png. Refresh that copy if the story artwork changes. If the frame changes, run the following from the project root before rendering.

```powershell
& C:/Users/Phoenixfox/dev/forma/target/release/forma.exe eval --strict --scene --out scripts/room_art/library/berth.glb --render temp/room-art/berth.png scripts/room_art/library/berth.forma
```

Render and install all five views together with their art depths and the West B3 portrait. Refresh the environment map with `python scripts/tools/room_env.py lz_dorms`.
