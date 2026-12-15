import { num, obj } from "./check.ts";

export type Tuning = Record<string, number>;
export type Field = [label: string, initial: number, min: number, max: number, step: number];
export const movement: Record<string, Field> = {
  walk: ["Walk ? m/s", 1.23, .5, 3, .01],
  run: ["Run ? m/s", 3.55, 2, 7, .01],
  turn: ["Turn per tick", .22, .05, .49, .01],
  step: ["Step in ? m", .3, 0, .8, .01],
  dodge: ["Dodge travel ?", .75, .25, 1.5, .01],
  cooldown: ["Dodge cooldown", 12, 0, 45, 1],
};

// Keep in sync with RoomSim.ATTACKS and HIT_STOP.
export const moves: Record<string, [string, number, number, number, number]> = {
  punch1: ["Punch 1", 5, 4, 8, 5], punch2: ["Punch 2", 8, 4, 10, 6],
  punch3: ["Punch 3", 9, 4, 14, 8], kick1: ["Kick 1", 10, 5, 18, 7],
  kick2: ["Kick 2", 12, 12, 18, 6], kick3: ["Kick 3", 14, 4, 20, 10],
  run_kick: ["Running kick", 22, 9, 28, 10], sweep: ["Sweep", 12, 6, 18, 7],
};
export function phases(id: string): Record<string, Field> {
  const [, start, active, rec, stop] = moves[id];
  return {
    [id + "_start"]: ["Startup", start, 1, 40, 1],
    [id + "_active"]: ["Active", active, 2, 24, 1],
    [id + "_rec"]: ["Recovery", rec, 2, 60, 1],
    [id + "_stop"]: ["Hit-stop", stop, 0, 20, 1],
  };
}
const fields: Record<string, Field> = {
  enemies: ["Enemies", 1, 0, 3, 1], god: ["Invincible", 0, 0, 1, 1], ...movement,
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
