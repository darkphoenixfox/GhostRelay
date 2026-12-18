# ToDo: what is still a placeholder (D-290)

One file per missing piece. Delete a file when its piece is done.

| Folder | What |
|---|---|
| `backdrops/` | One per drafted room: its camera paintings, backdrop variants (`powered`, `drained`, `lit`, `cooled`) and door paintings. What each camera sees is in the room's own `BACKDROP.md`. |
| `models/` | Placeholder or borrowed 3D models: puzzle meshes, items, the loose things with physics, the tram. |
| `enemies/` | The new enemy types: stats are in the Library; models and behaviour are wanted. Pickers and sweepers are on the zombie's body for now. |
| `music/` | New tracks with Suno prompts. The drafts set no music yet. |
| `sfx/` | Sounds the events already play (skipped until the file exists), with ElevenLabs prompts. |
| `comics/` | Comic sequences (ComfyUI) for the act joins, the story beats and the three endings. Messages and notes stand in. |
| `effects/` | The corruption glitch, the wake-up transition and the Greywire look, for the director's call. |

## Morning review: decisions and gaps for the director

**Story and names** (all new, all need your name check):
- Act I:
  - Ines Okafor, the nurse (I.O.);
  - Sgt Pell;
  - the photo "N., her first day". It shows Noor's face, and it leans toward Noor having been staff.
- Act II: Doc Marrow, the Picker doctor; St Ysolde's church.
- Act III:
  - R. Achterberg, the manager with code 5527;
  - Lise Vey, the Patron's daughter (2162 to 2171);
  - Noor's file, written with redactions so staff and test subject both stay possible.
- The three ending texts (`mt_uplink`) are first drafts.
- The Patron's four lines in the Choir depend on bodies lost.

**Rooms already painted:**
- The hall has a new door on its east wall, to the B4 stairwell; it is bolted and opens from the stairwell side, a shortcut.
- Lab Storage's north door now leads to the B4 corridor, and the room holds the sealed data core case.
- Neither door is in their paintings yet; their door paintings are needed too.
- Loose things with physics were not added to the painted rooms; those stay as you made them.

**The engine, as built tonight** (D-288, D-289):
- **Death no longer restarts the game.** Your body stays where it fell, with its healing items and spare magazines, and you wake at the last relay node.
- **A save** is written on syncing, and the title offers Continue.
- **The Tenant body and the Greywire look** make the Relapses. The Greywire shader is a first version: please judge it on a Relapse.

**Not in the engine yet** (each needs a new kind of trigger, condition, action or enemy move, so I left them as notes):
- an enemy's life as a condition, for boss phases such as the First Hollow's second phase;
- ranged enemy attacks, such as the sweepers' flamethrowers;
- a prop's block switched by a variable, so flooded water could block until drained;
- removing used keys when the lift opens (the two executive keys stay in the inventory).

**Effects** (your call under the no-placeholder-effects rule):
- the corruption glitch on screen;
- the wake-up transition.

The text side of corruption is in: four Library events after 1, 3, 5 and 8 bodies.

**Not done tonight:**
- door transition textures and comics with ComfyUI;
- music and sfx files.

All are listed in their folders with prompts.

**Known rough edges:**
- The greybox renders show a ceiling in the outdoor rooms too: Lowtide's streets and rooftops, and the Mast's roof garden. The paintings replace them.
- The kit's ceiling lights in those rooms stand in for street light.

## Floor plans (D-297, 2026-12-18)
- [ ] Camera descriptions in `assets/rooms/*/BACKDROP.md` (from the `see` texts in `scripts/tools/levels/act*.py`) still say where doors were before the plans. Where a door moved, rewrite the sentence. The renders and `room.json` are right.
- [ ] `lz_pass_hall_stairwell`: the 45 m service tunnel from the hall to the stairwell is empty. Give it content (a scare, loose things, a note) or shorten it by moving the office or the stairwell.
- [ ] Rooms whose furniture `clear_doors` moved off a doorway: check that they still read well.
