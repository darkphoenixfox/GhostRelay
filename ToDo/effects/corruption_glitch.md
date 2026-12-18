# Effect: corruption glitch (D-288)

Corruption is counted (`relays`, the bodies lost) and the events already show it as lines of text after 1, 3, 5 and 8 bodies (Library events, trigger "Player wakes in a new body"). The story also wants it on screen: HUD glitches, a voice in the static.

Not built: the no-placeholder-effects rule (an effect must match the art or stay out). Proposal for the director:
- a short screen tear and chromatic split on waking in a new body, stronger with `relays`;
- rarely, for a frame, the HUD's numbers or a note's text shows wrong;
- a whisper under the static on SIGNAL LOST (sfx `relay/whisper_N`).
Needs: a view effect driven by `sim.relays`, and the director's call on how strong.
