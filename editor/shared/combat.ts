import { num, obj } from "./check.ts";

export type Tuning = Record<string, number>;
export type Field = [label: string, initial: number, min: number, max: number, step: number];
export const movement: Record<string, Field> = {
  walk: ["Walk (m/s)", 1.23, .5, 3, .01],
  run: ["Run (m/s)", 3.55, 2, 7, .01],
  turn: ["Turn per tick", .22, .05, .49, .01],
  step: ["Step in (m)", .36, 0, .8, .01],
  dodge: ["Dodge scale", .75, .25, 1.5, .01],
  cooldown: ["Dodge cooldown", 12, 0, 45, 1],
};

// Keep in sync with RoomSim.ATTACKS and HIT_STOP.
export const moves: Record<string, [string, number, number, number, number]> = {
  punch1: ["Punch 1", 5, 4, 10, 8], punch2: ["Punch 2", 10, 4, 13, 9],
  punch3: ["Punch 3", 14, 4, 16, 11], kick1: ["Kick 1", 13, 5, 21, 10],
  kick2: ["Kick 2", 16, 12, 23, 8], kick3: ["Kick 3", 19, 4, 25, 12],
  run_kick: ["Running kick", 27, 9, 34, 12], sweep: ["Sweep", 16, 6, 22, 9],
  hammer: ["Low backfist", 12, 3, 28, 5],
  drop_kick: ["Butterfly Twirl", 36, 11, 31, 16],
  punch_elbow: ["Elbow to uppercut", 22, 52, 5, 9],
};
export const runningKick: Record<string, Field> = {
  runup: ["Run-up (ticks)", 24, 1, 60, 1],
  kick_range: ["Target range (m)", 4, 2, 5, .05],
};
// Keep in sync with RoomSim.COMBAT_HOLD and COMBAT_MARGIN (D-224). Cameras can override them.
export const cuts: Record<string, Field> = {
  cam_hold: ["Cut hold (ticks)", 40, 0, 120, 1],
  cam_margin: ["Cut margin (m)", 1, 0, 3, .05],
};
// Keep in sync with RoomSim.MAX_ATTACKERS and OFFSCREEN_ATTACKS (D-225).
export const pressure: Record<string, Field> = {
  attackers: ["Attackers at once", 1, 1, 3, 1],
  offscreen: ["Off-screen attacks", 0, 0, 1, 1],
};
// Keep in sync with RoomSim.PERFECT_WINDOW, COUNTER_WINDOW (D-233), ENGAGE_TICKS (D-357) and PARRY_WINDOW (D-360).
export const perfect: Record<string, Field> = {
  perfect: ["Perfect dodge window (ticks)", 10, 0, 30, 1],
  counter: ["Counter window (ticks)", 75, 0, 180, 1],
  focus: ["Focus (ticks of your time)", 120, 0, 600, 10],
  focus_scale: ["Focus time pace", 0.6, 0.1, 1, 0.05],
  focus_enemy: ["Enemy pace in focus (share of yours)", 0.5, 0.1, 1, 0.05],
  parry: ["Parry window (ticks)", 10, 0, 30, 1],
  engage: ["Squared up after an exchange (ticks)", 90, 0, 300, 5],
};
export const cadence: Record<string, Field> = {
  follow: ["Follow-through", 7, 1, 15, 1],
};
// D-217 comparison. Preserve movement, encounter settings and A/B slots.
export const previousTiming: Tuning = {
  follow: 2,
  punch1_rec: 8, punch1_stop: 4,
  punch2_start: 6, punch2_rec: 9, punch2_stop: 5,
  punch3_start: 8, punch3_rec: 13, punch3_stop: 8,
  kick1_start: 8, kick1_rec: 15, kick1_stop: 6,
  kick2_start: 12, kick2_rec: 18, kick2_stop: 6,
  kick3_start: 14, kick3_rec: 20, kick3_stop: 10,
  run_kick_start: 22, run_kick_rec: 28, run_kick_stop: 10,
  sweep_start: 12, sweep_rec: 18, sweep_stop: 7,
};
export function phases(id: string): Record<string, Field> {
  const [, start, active, rec, stop] = moves[id];
  return {
    [id + "_start"]: ["Startup", start, 1, 40, 1],
    [id + "_active"]: ["Active", active, id === "punch_elbow" ? 32 : 2, id === "punch_elbow" ? 96 : 24, 1],
    [id + "_rec"]: ["Recovery", rec, 2, 60, 1],
    [id + "_stop"]: ["Hit-stop", stop, 0, 20, 1],
  };
}
const fields: Record<string, Field> = {
  enemies: ["Enemies", 1, 0, 3, 1], ninjas: ["Termininjas", 0, 0, 1, 1], god: ["Invincible", 0, 0, 1, 1], ...movement, ...cadence, ...runningKick, ...cuts, ...pressure, ...perfect,
};
for (const id of Object.keys(moves)) Object.assign(fields, phases(id));

export function tuning(raw: unknown): Tuning {
  const data = obj(raw, "combat");
  const result: Tuning = {};
  for (const [key, [, initial, lo, hi, step]] of Object.entries(fields)) {
    const n = data[key] === undefined ? initial : num(data[key], key, lo, hi);
    result[key] = step === 1 ? Math.round(n) : Math.round(n * 100) / 100;
  }
  return result;
}
