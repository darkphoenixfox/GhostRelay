import { useId, useState } from "react";
import { ArrowDown, ArrowUp, ChevronDown, ChevronRight, CopyPlus, Plus, Trash2, Zap } from "lucide-react";
import { ACTIONS, CONDITIONS, describe, fresh, kindOf, TRIGGERS, type Action, type Condition, type Field, type GameEvent, type Kind, type Trigger } from "../../../shared/events.ts";
import type { Library } from "../../../shared/library.ts";
import type { RoomSpec } from "../../../shared/schema.ts";
import type { Media } from "../api";
import { Hint } from "../ui";

/** What the fields of an event can name, where the event is edited: a room's
 *  own things, or (for the Library's events, which run in every room) only
 *  what the whole game shares. Names can always be typed: an event may name
 *  something in another room. */
export interface Refs {
  item: string[]; door: string[]; mesh: { id: string; type: string }[]; prop: string[]; placed: string[];
  area: string[]; enemy: string[]; panel: string[]; cinematic: string[]; room: string[]; spawn: string[];
  camera: string[]; sound: string[]; music: string[]; lib: Library;
}

export function refsFor(lib: Library, media: Media, rooms: string[], spec?: RoomSpec): Refs {
  return {
    item: Object.keys(lib.items),
    door: (spec?.doors ?? []).map((d) => d.id),
    mesh: (spec?.meshes ?? []).map((m) => ({ id: m.id, type: m.type })),
    prop: (spec?.props ?? []).map((p) => p.name),
    placed: (spec?.items ?? []).map((i) => i.id ?? "").filter(Boolean),
    area: (spec?.areas ?? []).map((a) => a.id),
    enemy: (spec?.enemies ?? []).map((e) => e.id ?? "").filter(Boolean),
    panel: [...Object.keys(spec?.panels ?? {}), ...Object.keys(lib.panels)],
    cinematic: Object.keys(lib.cinematics),
    room: rooms,
    spawn: Object.keys(spec?.spawns ?? {}),
    camera: (spec?.cameras ?? []).map((c) => c.id),
    sound: media.sounds, music: media.music, lib,
  };
}

const uniq = (l: string[]) => [...new Set(l.filter(Boolean))];

/** The names a field offers. `row` is the trigger, condition or action it belongs to. */
function choices(f: Field, row: Record<string, unknown>, refs: Refs, all: GameEvent[]): string[] {
  const used = (key: string) => uniq(all.flatMap((e) => [e.when, ...(e.if ?? []), ...e.do].map((x) => String((x as Record<string, unknown>)[key] ?? ""))));
  switch (f.ref) {
    case "item": return uniq([...refs.item, ...(row.on === "pickup" ? refs.placed : [])]);
    case "target": {
      const what = String(row.what ?? "");
      return what === "door" ? refs.door : what === "mesh" ? refs.mesh.map((m) => m.id) : what === "prop" ? refs.prop : uniq([...refs.placed, ...refs.item]);
    }
    case "state": {
      if (row.what === "door") return ["locked", "unlocked"];
      const id = String(row.id ?? row.mesh ?? "");
      const type = refs.mesh.find((m) => m.id === id)?.type;
      const types = type ? [type] : Object.keys(refs.lib.meshes);
      return uniq(types.flatMap((t) => (refs.lib.meshes[t]?.states ?? []).map((s) => s.id)));
    }
    case "var": return used("var");
    case "timer": return used("timer");
    case "mesh": return refs.mesh.map((m) => m.id);
    case undefined: return [];
    default: return refs[f.ref];
  }
}

const cell = "field !py-[2px] text-[11px]";

function FieldInput({ f, row, set, refs, all }: { f: Field; row: Record<string, unknown>; set: (v: unknown) => void; refs: Refs; all: GameEvent[] }) {
  const listId = useId();
  const v = row[f.k];
  const [draft, setDraft] = useState<string | null>(null);
  const label = (
    <span className="text-[10px] text-zinc-500 shrink-0 w-20 truncate" title={f.tip ?? f.label}>{f.label}{f.tip ? " ?" : ""}</span>
  );
  if (f.t === "bool") {
    return (
      <label className="flex items-center gap-1.5 text-[11px] text-zinc-300" title={f.tip}>
        <input type="checkbox" checked={!!v} aria-label={f.label} onChange={(e) => set(e.target.checked)} /> {f.label}
      </label>
    );
  }
  if (f.t === "enum") {
    return (
      <label className="flex items-center gap-1.5">{label}
        <select className={cell} aria-label={f.label} value={String(v ?? "")} onChange={(e) => set(e.target.value)}>
          {f.options!.map((o) => <option key={o.v} value={o.v}>{o.label}</option>)}
        </select>
      </label>
    );
  }
  if (f.t === "long") {
    return (
      <label className="flex flex-col gap-0.5">{label}
        <textarea className="field min-h-20 font-mono text-[11px]" aria-label={f.label} value={draft ?? String(v ?? "")}
          onChange={(e) => setDraft(e.target.value)} onBlur={() => { if (draft !== null) set(draft); setDraft(null); }} />
      </label>
    );
  }
  const number = f.t === "int" || f.t === "num";
  const opts = number || f.t === "text" ? [] : choices(f, row, refs, all);
  const apply = () => {
    if (draft === null) return;
    if (number) {
      const n = Number(draft);
      if (draft.trim() !== "" && Number.isFinite(n)) set(Math.min(f.max ?? 1e6, Math.max(f.min ?? -1e6, f.t === "int" ? Math.round(n) : n)));
    } else set(f.t === "id" ? draft.trim().toLowerCase().replace(/[^a-z0-9_]/g, "_") : draft);
    setDraft(null);
  };
  return (
    <label className="flex items-center gap-1.5">{label}
      <input className={cell} aria-label={f.label} list={opts.length ? listId : undefined} inputMode={number ? "decimal" : undefined}
        placeholder={f.optional ? (f.tip?.match(/Empty = ([^.(]+)/)?.[1] ?? "any") : ""} value={draft ?? String(v ?? "")}
        onChange={(e) => setDraft(e.target.value)} onBlur={apply} onKeyDown={(e) => e.key === "Enter" && (e.target as HTMLInputElement).blur()} />
      {opts.length > 0 && <datalist id={listId}>{opts.map((o) => <option key={o} value={o} />)}</datalist>}
    </label>
  );
}

/** One trigger, condition or action: its kind, then that kind's fields. */
function Row({ table, kindKey, row, set, refs, all, extra }: {
  table: Kind[]; kindKey: "on" | "is" | "do"; row: Record<string, unknown>; set: (r: Record<string, unknown>) => void; refs: Refs; all: GameEvent[]; extra?: React.ReactNode;
}) {
  const kind = kindOf(table, String(row[kindKey]));
  const groups = uniq(table.map((k) => k.group ?? ""));
  const guess = (f: Field) => (f.optional || !f.ref ? undefined : choices(f, row, refs, all)[0]);
  return (
    <div className="flex flex-col gap-1 rounded border border-zinc-800 bg-zinc-950/40 p-1.5">
      <div className="flex items-center gap-1">
        <select className={`${cell} flex-1 font-semibold`} aria-label="Kind" value={String(row[kindKey])} title={kind?.tip}
          onChange={(e) => set({ ...fresh<Record<string, unknown>>(table, kindKey, e.target.value, guess), ...(row.not ? { not: true } : {}) })}>
          {groups.length > 1
            ? groups.map((g) => <optgroup key={g} label={g}>{table.filter((k) => (k.group ?? "") === g).map((k) => <option key={k.v} value={k.v}>{k.label}</option>)}</optgroup>)
            : table.map((k) => <option key={k.v} value={k.v}>{k.label}</option>)}
        </select>
        {extra}
      </div>
      {kind?.fields.map((f) => (
        <FieldInput key={f.k} f={f} row={row} refs={refs} all={all} set={(v) => {
          const next = { ...row, [f.k]: v };
          // Another kind of thing: the name of the old one no longer fits.
          if (f.k === "what") next.id = choices({ ...f, ref: "target" }, next, refs, all)[0] ?? "";
          set(next);
        }} />
      ))}
      {kind?.tip && <Hint>{kind.tip}</Hint>}
    </div>
  );
}

const iconBtn = "text-zinc-500 hover:text-zinc-200 disabled:opacity-30 p-0.5";

/** A list of events (D-152): WHEN a trigger, IF conditions, DO actions. They are
 *  tried in order, so the order can be changed. `only` shows the events that
 *  pass it (the ones about the selected thing), still numbered as in the list. */
export default function EventsEditor({ value, onChange, refs, only, make, addLabel = "Add an event" }: {
  value: GameEvent[]; onChange: (v: GameEvent[]) => void; refs: Refs; only?: (e: GameEvent) => boolean; make?: () => GameEvent; addLabel?: string;
}) {
  const [open, setOpen] = useState<number | null>(null);
  const put = (i: number, e: GameEvent) => onChange(value.map((x, j) => (j === i ? e : x)));
  const move = (i: number, d: number) => {
    const j = i + d;
    if (j < 0 || j >= value.length) return;
    const l = [...value];
    [l[i], l[j]] = [l[j], l[i]];
    onChange(l);
    setOpen(open === i ? j : open);
  };
  const add = () => {
    const e = make?.() ?? { when: fresh<Trigger>(TRIGGERS, "on", "enter_room"), do: [fresh<Action>(ACTIONS, "do", "message")] };
    onChange([...value, e]);
    setOpen(value.length);
  };
  const shownRows = value.map((e, i) => ({ e, i })).filter(({ e }) => !only || only(e));
  return (
    <div className="flex flex-col gap-1.5">
      {shownRows.map(({ e, i }) => (
        <div key={i} className={`rounded border ${open === i ? "border-cyan-700" : "border-zinc-800"} bg-zinc-900`} data-event={i}>
          <div className="flex items-start gap-1 px-1.5 py-1">
            <button className="flex items-start gap-1 flex-1 min-w-0 text-left" aria-expanded={open === i} onClick={() => setOpen(open === i ? null : i)}>
              {open === i ? <ChevronDown size={12} className="mt-0.5 shrink-0 text-zinc-500" /> : <ChevronRight size={12} className="mt-0.5 shrink-0 text-zinc-500" />}
              <span className="text-[11px] leading-snug text-zinc-200 break-words min-w-0">
                <span className="text-zinc-500">{i + 1}. </span>{e.name ? <b>{e.name}: </b> : null}{describe(e)}{e.once ? <span className="text-amber-400"> · once</span> : null}
              </span>
            </button>
            <button className={iconBtn} title="Earlier: events are tried in order" aria-label="Move up" disabled={i === 0} onClick={() => move(i, -1)}><ArrowUp size={12} /></button>
            <button className={iconBtn} title="Later" aria-label="Move down" disabled={i === value.length - 1} onClick={() => move(i, 1)}><ArrowDown size={12} /></button>
            <button className={iconBtn} title="Duplicate" aria-label="Duplicate event" onClick={() => { onChange([...value.slice(0, i + 1), structuredClone(e), ...value.slice(i + 1)]); setOpen(i + 1); }}><CopyPlus size={12} /></button>
            <button className={`${iconBtn} hover:!text-rose-400`} title="Delete this event" aria-label="Delete event" onClick={() => { onChange(value.filter((_, j) => j !== i)); setOpen(null); }}><Trash2 size={12} /></button>
          </div>
          {open === i && (
            <div className="flex flex-col gap-1.5 border-t border-zinc-800 p-1.5">
              <input className={cell} aria-label="Event name" placeholder="A name for it (optional)" defaultValue={e.name ?? ""} key={`n${i}${e.name ?? ""}`}
                onBlur={(ev) => { const n = ev.target.value.trim(); if (n !== (e.name ?? "")) { const { name: _old, ...rest } = e; put(i, n ? { name: n, ...rest } : rest); } }} />
              <div className="text-[10px] font-semibold uppercase tracking-wider text-cyan-400">When</div>
              <Row table={TRIGGERS} kindKey="on" row={e.when} refs={refs} all={value} set={(r) => put(i, { ...e, when: r as Trigger })} />
              <div className="text-[10px] font-semibold uppercase tracking-wider text-cyan-400">If <span className="normal-case font-normal text-zinc-500">all of these hold</span></div>
              {(e.if ?? []).map((c, j) => (
                <Row key={j} table={CONDITIONS} kindKey="is" row={c} refs={refs} all={value}
                  set={(r) => put(i, { ...e, if: e.if!.map((x, k) => (k === j ? (r as Condition) : x)) })}
                  extra={<>
                    <label className="flex items-center gap-1 text-[10px] text-zinc-400 shrink-0" title="The condition holds when this is NOT so">
                      <input type="checkbox" aria-label="Not" checked={!!c.not} onChange={(ev) => { const { not: _n, ...rest } = c; put(i, { ...e, if: e.if!.map((x, k) => (k === j ? ((ev.target.checked ? { ...rest, not: true } : rest) as Condition) : x)) }); }} /> not
                    </label>
                    <button className={`${iconBtn} hover:!text-rose-400`} aria-label="Remove condition" onClick={() => { const l = e.if!.filter((_, k) => k !== j); const { if: _i, ...rest } = e; put(i, l.length ? { ...e, if: l } : rest); }}><Trash2 size={12} /></button>
                  </>} />
              ))}
              <button className="flex items-center gap-1 text-[11px] text-cyan-300 hover:text-cyan-200 self-start" onClick={() => put(i, { ...e, if: [...(e.if ?? []), fresh<Condition>(CONDITIONS, "is", "has", (f) => (f.ref === "item" ? refs.item[0] : undefined))] })}><Plus size={12} />Add a condition</button>
              <div className="text-[10px] font-semibold uppercase tracking-wider text-cyan-400">Do <span className="normal-case font-normal text-zinc-500">in this order</span></div>
              {e.do.map((a, j) => (
                <Row key={j} table={ACTIONS} kindKey="do" row={a} refs={refs} all={value}
                  set={(r) => put(i, { ...e, do: e.do.map((x, k) => (k === j ? (r as Action) : x)) })}
                  extra={<>
                    <button className={iconBtn} aria-label="Action earlier" disabled={j === 0} onClick={() => { const l = [...e.do]; [l[j - 1], l[j]] = [l[j], l[j - 1]]; put(i, { ...e, do: l }); }}><ArrowUp size={12} /></button>
                    <button className={iconBtn} aria-label="Action later" disabled={j === e.do.length - 1} onClick={() => { const l = [...e.do]; [l[j + 1], l[j]] = [l[j], l[j + 1]]; put(i, { ...e, do: l }); }}><ArrowDown size={12} /></button>
                    <button className={`${iconBtn} hover:!text-rose-400`} aria-label="Remove action" onClick={() => put(i, { ...e, do: e.do.filter((_, k) => k !== j) })}><Trash2 size={12} /></button>
                  </>} />
              ))}
              <button className="flex items-center gap-1 text-[11px] text-cyan-300 hover:text-cyan-200 self-start" onClick={() => put(i, { ...e, do: [...e.do, fresh<Action>(ACTIONS, "do", "message")] })}><Plus size={12} />Add an action</button>
              <label className="flex items-center gap-1.5 text-[11px] text-zinc-300" title="Off: every time its trigger happens and its conditions hold">
                <input type="checkbox" aria-label="Once" checked={!!e.once} onChange={(ev) => { const { once: _o, ...rest } = e; put(i, ev.target.checked ? { ...rest, once: true } : rest); }} /> Only once in a game
              </label>
            </div>
          )}
        </div>
      ))}
      <button className="btn self-start" onClick={add} aria-label={addLabel}><Zap size={12} /> {addLabel}</button>
    </div>
  );
}
