# Service bay (lz_service)

Arriving from East B4, I can see the stripped compressor and the raised manifold. I have to round the machine to check the workbench. The bolted door on the west wall opens the shortcut into the Hall. The east pump shutter remains sealed.

## Layout and lighting

Camera A holds the west aisle past the compressor. B frames the chain hoist and Hall bolt from the east aisle. C cuts across the workbench when the player rounds the machine. Keep the two staggered cuts so the compressor cannot hide the player during the encounter.

Keep the service lane open on both sides of the machine. The editor owns the compressor, tool trolley, workbench, diagnostic cabinets, worker, magazine, lights and camera transforms. The 5.7 × 9.5 m footprint and door sockets are unchanged. The ceiling is 3.45 m high for hoist clearance. North is negative z.

Cold fluorescent strips above the drive, entry and workbench light the room. Amber lamps mark the Hall bolt and coolant riser. Keep the low haze by the east pipe. The bolt, worker and pickups are live objects.

## Art sources

Rebuild the bearing frame from the repo root with Forma using
`forma eval --scene --out scripts/room_art/library/carrier.glb scripts/room_art/library/carrier.forma`.
The frame and shared hoist are assembled in scripts/room_art/overhaul.py. The maintenance illustration supplied by the director is library/overhaul.png. It supplies the cabinet and pegboard faces. The machine and trolley are modelled in depth.

Refresh guides with build_room.py --renders-only and follow the batch, installation and room_env steps in scripts/room_art/README.md. Check both door portraits and the pump shutter after rebuilding.
