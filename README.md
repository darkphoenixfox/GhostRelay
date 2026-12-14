# GHOST RELAY (working title)

A 2-player cyberpunk beat 'em up with roguelite runs. Your mind lives in a cyborg body; when the body dies, your mind is relayed into the next one.

Godot 4.7. No editor needed: see `CLAUDE.md`. Design: `docs/GDD.md`. Decisions: `docs/DECISIONS.md`.

```powershell
scripts\run.ps1      # play
scripts\test.ps1     # tests
```

**Keyboard**
- Move: WASD
- Attack: J
- Jump: K
- Special: L
- Start: Enter
- Back: Esc

**Pad**
- Move: stick or D-pad
- Attack: X / Square
- Jump: A / Cross
- Special: Y / Triangle

## Browser build (D-146)

```powershell
scripts\deploy_web.ps1
```

Exports the "Web" preset to `builds\web` and mirrors it to the NAS web server: <https://web.phoenixfox.net/ghostrelay/> (LAN and Tailscale only). The same folder is public at <https://ghost.phoenixfox.net/> through the NAS's Cloudflare Tunnel (D-151). The server rules are in `K:\web\conf\sites\web.conf` and `ghost.conf` on the NAS. Needs Godot 4.7.2 and its web export templates.
