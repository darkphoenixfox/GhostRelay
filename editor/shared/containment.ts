import type { RoomSpec } from "./schema.ts";
import type { GameEvent } from "./events.ts";

type Pair = { subject: string; enemy: string };
const names = (ids: string[]) => ids.length === 1 ? ids[0] : ids;

// Keep the standard triggers and timer actions in sync without replacing
// camera cuts, conditions or any other custom choreography.
export function setOccupants(s: RoomSpec, pairs: Pair[]) {
  const c = s.containment!;
  const old = [c, ...c.linked ?? []];
  const matches = (value: unknown, key: keyof Pair) => {
    const ids = [value].flat();
    return ids.length === old.length && old.every(p => ids.includes(p[key]));
  };
  for (const e of s.events ?? []) {
    if (["hit","interact"].includes(e.when.on) && e.when.what === "prop" && matches(e.when.id, "subject")
      && e.do.some(a => a.do === "set" && a.var === c.state))
      e.when.id = names(pairs.map(p => p.subject));
    if (e.when.on === "timer" && e.when.timer === c.timer)
      for (const a of e.do) if (a.do === "spawn" && matches(a.enemy, "enemy")) a.enemy = names(pairs.map(p => p.enemy));
  }
  c.subject = pairs[0].subject;
  c.enemy = pairs[0].enemy;
  if (pairs.length > 1) c.linked = pairs.slice(1);
  else delete c.linked;
}

// Generate ordinary editable events. Never add a second clock or a competing
// interaction to an existing setup.
export function releaseEvents(s: RoomSpec): GameEvent[] {
  const c = s.containment;
  if (!c) return [];
  const pairs = [c, ...c.linked ?? []];
  if (pairs.some(pair => !s.props?.some(p => p.vessel && p.name === pair.subject)
    || !s.enemies?.some(e => e.id === pair.enemy && e.off))) return [];
  const { state, timer } = c;
  const subject = names(pairs.map(p => p.subject));
  const enemy = names(pairs.map(p => p.enemy));
  for (const e of s.events ?? []) {
    if ([e.when, ...e.if ?? [], ...e.do].some(x => x.var === state || x.timer === timer
      || (x.what === "prop" && pairs.some(p => [x.id].flat().includes(p.subject)))
      || (x.do === "spawn" && pairs.some(p => [x.enemy].flat().includes(p.enemy))))) return [];
  }
  return [
    ...["interact", "hit"].map(on => ({
      name: on === "hit" ? "Shoot the vessel" : "Inspect the vessel",
      when: { on, what: "prop", id: subject },
      if: [{ is: "var", var: state, op: "==", value: 0 }],
      do: [{ do: "set", var: state, value: 1 }],
    })),
    {
      name: "Break the glass",
      when: { on: "var", var: state },
      if: [{ is: "var", var: state, op: "==", value: 1 }],
      do: [{ do: "control", on: false }, { do: "timer", timer, seconds: 2.4 }],
    },
    {
      name: "Release the occupant",
      when: { on: "timer", timer },
      do: [{ do: "set", var: state, value: 2 }, { do: "spawn", enemy }, { do: "control", on: true }],
    },
  ];
}
