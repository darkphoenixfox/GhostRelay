# GHOST RELAY (working title)

A single-player cyberpunk action game built in Godot 4.7. Explore connected rooms from fixed camera angles, fight cyber zombies and solve environmental puzzles. Windows is the primary target.

## Development

Use the command line for Godot and the [design editor](editor/README.md) for rooms and events. See the [working rules](AGENTS.md), [game design](docs/GDD.md) and [decision log](docs/DECISIONS.md).

```powershell
scripts\run.ps1
scripts\test.ps1
scripts\build_pc.ps1
npm --prefix editor run dev
```

## Combat training

See the [game design](docs/GDD.md#melee-routes) for combo routes, dodging, training drills and default move timings.

Run `npm --prefix editor run dev` and open [Combat](http://localhost:5173/#combat). In a second PowerShell window run `scripts\training.ps1`. Apply your settings and press **F10** in the game to retry. See the [editor guide](editor/README.md#combat-training) for presets and limits.

For fixed-camera art passes, follow the [room review skill](.agents/skills/ghostrelay-room-review/SKILL.md). Its capture script saves in-game comparisons for every camera and checks player visibility.

## Default room controls

See [DualSense on Windows](native/dualsense/README.md) for USB setup, adaptive triggers, health feedback, controller audio, native build instructions and troubleshooting.

| Action | Keyboard | Gamepad |
|---|---|---|
| Move | WASD (ZQSD on AZERTY) or arrows | Left stick |
| Run | Shift | RT / R2 |
| Interact / confirm | F | A / Cross |
| Punch / fire | Left mouse or J | X / Square |
| Kick | C | Y / Triangle |
| Reload while aiming | R | Y / Triangle |
| Aim (hold) | Right mouse or Ctrl | LT / L2 |
| Block (hold) | V | LB / L1 |
| Dodge | Direction + Space | Direction + RB / R1 |
| Item shortcuts | 1–4 | D-pad |
| Inventory | Tab or Enter | Menu / Options |
| Map | M | Back / Share |
| Settings | Esc | Inventory → R1 / RB |
| Examine item | J | Square / X |
| Drop selected stack | C | Triangle / Y |

Select Keyboard Controls or Gamepad Controls in Settings to change bindings. In menus Q/E (A/E on AZERTY) or LB/RB switch tabs. Use Z/X (Y/X on QWERTZ, W/X on AZERTY) while aiming to change target.

Movement follows the screen. The original street prototype is available with `scripts\run.ps1 --gr-street`.

## Browser build (D-146)

```powershell
scripts\deploy_web.ps1
```

Exports the "Web" preset to `builds\web` and mirrors it to the NAS web server: <https://web.phoenixfox.net/ghostrelay/> (LAN and Tailscale only). The same folder is public at <https://ghost.phoenixfox.net/> through the NAS's Cloudflare Tunnel (D-151). The server rules are in `K:\web\conf\sites\web.conf` and `ghost.conf` on the NAS. Needs Godot 4.7.2 and its web export templates.
