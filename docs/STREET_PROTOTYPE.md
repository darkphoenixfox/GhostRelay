> Historical street prototype, superseded by D-021 and D-213. The roadmap and questions below are archived.

# GHOST RELAY: Game Design Document

> Living document. Sections marked **[PROPOSAL]** wait for the director's approval. Decisions are in `DECISIONS.md`.

## 1. Pitch
A 2-player cyberpunk beat 'em up with roguelite runs (D-003). In the megacity, minds are data and bodies are rented chassis. You fight up the city's districts. When your body is destroyed, your mind is **relayed** into the next body in your stock, and a run ends when the stock is empty.

**Pillars**
1. **Arcade-tight brawling.** Belt-scroll depth, hitstop, readable telegraphs, crowds that take turns.
2. **Death is a transfer, not a restart.** Every new body plays differently. Losing one changes your run; it doesn't end it.
3. **Co-op first.** Two players share the street. The design never punishes playing together.
4. **Neon pixels.** Low-poly 3D drawn as chunky pixels: wet streets, signs and glow (D-008).

## 2. Controls (D-004)
| Action | Keyboard | Pad |
|---|---|---|
| Move (belt depth) | WASD / arrows | Stick / D-pad |
| Attack | J / Z | X / Square (left) |
| Jump | K / X | A / Cross (bottom) |
| Special | L / C | Y / Triangle (top) |
| Start / join | Enter | Start |
| Back | Esc | Back / Select |

## 3. Combat (slice 1, D-010)
- **Jab chain:** jab, jab, hook. It only continues on hit, and the hook knocks down.
- **Jump kick:** one per jump, knocks down.
- **Special:** spins and hits all round while you can't be hurt. It costs 6 HP if it hits and is free if it misses. It also breaks out of being hurt.
- **Knockdown:** lie down, then get up blinking and safe for a moment. Airborne enemies can be juggled twice.
- **The crowd:** at most two enemies attack at once and the rest wait their turn. A punk's eyes flash white as it winds up a punch.

## 4. Stage 1: the Neon Gutter
- A wet street of shop fronts and neon under a towering skyline.
- The camera stops twice for fights: FIGHT!, then GO → when it is clear.
- Walk off the right end to clear the stage: STAGE CLEAR, with a bonus for health left.
- Losing all health is SIGNAL LOST.

## 5. The Relay: roguelite structure [PROPOSAL, slice 3–4]
- **Relay stock:** you start a run with a few bodies (chassis). When one is destroyed, your mind jumps to the next with a short "relay" transition, and the run goes on where you fell.
- **Chassis classes:**
  - **Balanced** (the slice 1 body)
  - **Heavy:** slow, with armour that absorbs one hit of a chain
  - **Fast:** dash and a quick chain
  - Each has one signature move.
- **Implants:** after each stage, pick 1 of 3, for example a shock fist, a dash jet or a second jump. To decide: are implants lost with the body, kept, or each kept with a chance?
- **Districts:** a branching route map, for example Gutter → Night Market / Data Docks → Arcology → Spire, with a boss per district.
- **Meta progression:** memory fragments collected in runs unlock new chassis and starting implants. They are saved between runs.
- **Co-op ideas:**
  - A player whose stock runs out can **hijack a downed enemy's body** as an emergency shell.
  - Relay stocks could be shared or per player.

## 6. Roadmap
See D-011:
1. One street, one fist ✅ (placeholder art)
2. Co-op and moveset
3. The Relay
4. The city
5. Presentation
6. Platforms
7. Online co-op

## 7. Open questions for the director
1. Implants on death: lost, kept, or kept with a chance?
2. Relay stock in co-op: shared or per player?
3. Should SIGNAL LOST end the run (pure roguelite) or allow continues?
4. The protagonists: who are the playable minds, and do they have names and a look?
5. Music direction: synthwave, industrial, or chiptune-style like PinGames?
