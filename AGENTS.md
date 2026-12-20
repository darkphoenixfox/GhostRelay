# Ghost Relay development

Read [CLAUDE.md](CLAUDE.md) for shared engineering rules, commands and testing guidance. Follow its startup checklist. [Decisions](docs/DECISIONS.md) take precedence over older proposals.

- Work on a dedicated branch separate from main. Check the branch and working tree before editing. The initial Codex branch is `codex/editor-and-mechanics`.
- Codex leads technical implementation. The director owns design, art, names and scope.
- The director usually puts new files in the gitignored `temp/` folder at the project root before integration. Check there for incoming files and preserve the originals during cleanup. Copy required inputs into tracked project folders. Never load from temp in the game, editor or asset builds.
- Build for one player. Improve gameplay feel alongside the custom design editor. Leave the Relay mechanic open and defer story work until the director is satisfied with the engine, editor and mechanics.
- Trace the active game through `game/boot.gd`, `game/rooms/room_main.gd` and `game/rooms/room_sim.gd`. Keep room content editable. Check editor and runtime compatibility whenever data formats or event rules change.
- Log non-trivial decisions in append-only entries. Run `scripts/test.ps1` before committing and the editor checks in CLAUDE.md for editor changes.

- Review rooms as an interior designer first. Use generative AI for every final backdrop at realistic PS3–PS4 fidelity. Blender provides props, layout, lighting and depth guides. Follow `docs/BACKDROP_PAINTING.md`.
- Give designers editor controls for new room behaviours, assets and transitions. Verify a save and reload in the editor and game. Keep external art generation reproducible and document any baking step.
