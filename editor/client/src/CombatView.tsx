import { useEffect, useState } from "react";
import { cadence, cuts, movement, perfect, pressure, moves, phases, previousTiming, runningKick, tuning, type Field, type Tuning } from "../../shared/combat.ts";
import type { GuardRef } from "./nav";
import { api } from "./api";

const defaults = tuning({});
const slots = ["A", "B"];
const slotKey = (name: string) => "gr.combat.v1." + name;

export default function CombatView({ guard }: { guard: GuardRef }) {
  const [values, set] = useState(defaults);
  const [saved, remember] = useState<Tuning | null>(null);
  const [move, select] = useState("punch1");
  const [busy, saving] = useState(false);
  const [note, notify] = useState("");
  const [error, fail] = useState("");
  useEffect(() => {
    api.combat().then(data => { set(data); remember(data); }).catch(e => fail(String(e)));
  }, []);
  const dirty = saved && Object.keys(defaults).some(k => values[k] !== saved[k]);
  async function apply() {
    if (busy) return false;
    saving(true);
    try {
      const data = await api.saveCombat(values);
      set(data);
      remember(data);
      fail("");
      notify("Applied. Press F10 in the game to restart with these settings.");
      return true;
    } catch (e) {
      fail(String(e));
      return false;
    } finally { saving(false); }
  }
  useEffect(() => {
    guard.current = { unsaved: () => dirty ? "combat settings" : "", save: apply };
    return () => { guard.current = null; };
  });
  function change(patch: Tuning) {
    set({ ...values, ...patch });
    notify("");
    fail("");
  }
  function preset(slot: string, write: boolean) {
    try {
      const key = slotKey(slot);
      if (write) localStorage.setItem(key, JSON.stringify(values));
      else change(tuning(JSON.parse(localStorage.getItem(key)!)));
      notify(write ? "Preset " + slot + " saved in this browser." : "Preset " + slot + " loaded. Apply to use it.");
    } catch (e) { fail(String(e)); }
  }
  function sliders(fields: Record<string, Field>) {
    return Object.entries(fields).map(([key, [label, initial, min, max, step]]) =>
      <div key={key} className="grid grid-cols-[8rem_1fr_4rem_3rem] items-center gap-3 py-2">
        <label htmlFor={key}>{label}</label>
        <input id={key} type="range" className="w-full accent-cyan-400" {...{min, max, step}} value={values[key]}
          onChange={e => change({ [key]: e.target.valueAsNumber })} />
        <input className="field text-right" type="number" aria-label={label + " value"} {...{min, max, step}}
          key={key + values[key]} defaultValue={values[key]}
          onKeyDown={e => { if (e.key === "Enter") e.currentTarget.blur(); }}
          onBlur={e => {
            const n = e.target.valueAsNumber;
            if (Number.isFinite(n)) change({ [key]: tuning({ [key]: Math.min(max, Math.max(min, n)) })[key] });
            if (!Number.isFinite(n) || !e.target.validity.valid) e.target.value = String(values[key]);
          }} />
        <button title="Restore default" className="text-right text-zinc-500 hover:text-cyan-300" onClick={() => change({ [key]: initial })}>{initial}</button>
      </div>);
  }
  const [wind, active, recovery] = ["start", "active", "rec"].map(k => values[move + "_" + k]);
  const total = wind + active + recovery;
  const panel = "rounded-lg border border-zinc-800 bg-zinc-900/60 p-5 space-y-3";
  return <div className="h-full overflow-auto text-sm">
    <fieldset disabled={busy || !saved} className="mx-auto max-w-6xl p-6 space-y-5">
      <div className="flex items-center gap-3">
        <h1 className="font-semibold text-xl">Combat training</h1>
        <span className="text-xs text-zinc-400">{!saved ? "Loading" : dirty ? "Unapplied changes" : "In sync"}</span>
        <div className="flex-1" />
        <button className="btn" title="Compare the previous timing and follow-through. Combat rules stay current."
          onClick={() => change(previousTiming)}>Previous timing</button>
        <button className="btn" title="Restore the new timing and follow-through only"
          onClick={() => change(Object.fromEntries(Object.keys(previousTiming).map(k => [k, defaults[k]])))}>Current timing</button>
        <button className="btn" onClick={() => change(defaults)}>Reset defaults</button>
        <button className="btn btn-on" onClick={apply}>Apply to training</button>
      </div>
      <div className="text-zinc-400">Run <code className="text-cyan-300">scripts\\training.ps1</code> from the same checkout. Apply changes here, then press <kbd className="text-white">F10</kbd> in the game to reset the encounter.</div>
      <div role="status" className={error ? "text-rose-400" : "text-cyan-300"}>{error || note}</div>
      <div className="grid gap-5 lg:grid-cols-2">
        <div className="space-y-5">
          <section className={panel}>
            <h2 className="font-semibold">Encounter</h2>
            <div className="flex items-center gap-2">Enemies
              {[0,1,2,3].map(n => <button key={n} aria-pressed={values.enemies === n} className={values.enemies === n ? "btn btn-on" : "btn"} onClick={() => change({ enemies: n })}>{n}</button>)}
              <label className="ml-auto"><input type="checkbox" checked={!!values.ninjas} onChange={e => change({ninjas: Number(e.target.checked)})} /> Termininjas</label>
              <label><input type="checkbox" checked={!!values.god} onChange={e => change({god: Number(e.target.checked)})} /> No damage</label>
            </div>
            <p className="text-xs text-zinc-400">Uses the first N enemy spawns in the training room. Edit their positions in the room editor. Hits still stagger you. Termininjas: they spawn as termininjas instead of their own type.</p>
            <div>{sliders(pressure)}</div>
            <p className="text-xs text-zinc-400">Attackers at once: swipes wound up together; each keeps its turn until its blow, and the others wait just out of reach. Off-screen attacks: 0 means an enemy outside the picture never starts one.</p>
          </section>
          <section className={panel}>
            <h2 className="font-semibold">Movement <span className="float-right text-xs text-zinc-500">Default</span></h2>
            <div>{sliders(movement)}</div>
            <p className="text-xs text-zinc-400">Walk and run speeds apply to healthy, armoured movement. Turn controls modern steering. Cooldown is in ticks.</p>
          </section>
          <section className={panel}>
            <h2 className="font-semibold">Perfect dodge <span className="float-right text-xs text-zinc-500">Default</span></h2>
            <div>{sliders(perfect)}</div>
            <p className="text-xs text-zinc-400">A dodge started this many ticks or fewer before a swipe lands slips it: time slows a moment and nothing hits you for the rest of the dodge. The first strike within the counter window after it winds up twice as fast and hits for double, with a longer stagger. 0 turns it off. Then focus: for that many of your ticks time runs at the focus pace, and enemies at their share of yours on top (0.6 and 0.5: you at 60 %, enemies at 30 %). You leave afterimages.</p>
          </section>
          <section className={panel}>
            <h2 className="font-semibold">Camera cuts <span className="float-right text-xs text-zinc-500">Default</span></h2>
            <div>{sliders(cuts)}</div>
            <p className="text-xs text-zinc-400">While an enemy within 3.3 m is hunting you, leaving a camera's zone waits this many ticks before cutting, unless you go the margin past its edge first. 0 ticks cuts at once. A camera's own setting in the room editor wins. The dashed amber line is the training cut.</p>
          </section>
        </div>
        <section className={panel}>
          <h2 className="font-semibold">Attack timing</h2>
          <div className="flex flex-wrap gap-2">{Object.entries(moves).map(([id,[label]]) =>
            <button key={id} onClick={() => select(id)} className={move === id ? "btn btn-on" : "btn"}>{label}</button>)}</div>
          <div className="flex h-4 rounded overflow-hidden">
            <div className="bg-cyan-600" style={{flex:wind}} />
            <div className="bg-amber-400" style={{flex:active}} />
            <div className="bg-violet-500" style={{flex:recovery}} />
          </div>
          <div className="flex gap-4 text-xs"><span className="text-cyan-400">Startup</span><span className="text-amber-300">Active</span><span className="text-violet-300">Recovery</span></div>
          <p>{total} ticks / {Math.round(total * 1000 / 60)} ms before hit-stop</p>
          {move === "kick2" && <p className="text-amber-300">Second hit opens on tick {wind + Math.min(active - 1, Math.round(active * .75)) + 1}</p>}
          {move === "punch_elbow" && <p className="text-amber-300">Perfect evade + punch. Elbow on tick {wind + 1}, six punches, then a knockdown uppercut on tick {wind + Math.round(active * 49 / 52) + 1}.</p>}
          {move === "drop_kick" && <p className="text-amber-300">Perfect evade + kick. Sends the target flying.</p>}
          {move === "run_kick" && <div>
            <p className="text-amber-300">Rising hit from tick {Math.ceil(wind / 4)} to {Math.max(Math.ceil(wind / 4), Math.floor(wind * 32 / 36))}. Heavy hit from tick {wind + 1}.</p>
            {sliders(runningKick)}
            <p className="text-xs text-zinc-400">Run for {Math.round(values.runup * 1000 / 60)} ms before pressing kick. The leap adjusts to the enemy distance at takeoff.</p>
          </div>}
          <div>{sliders(phases(move))}</div>
          <div className="border-t border-zinc-700">{sliders(cadence)}</div>
          <p className="text-xs text-zinc-400">All combos wait {values.follow} ticks after hit-stop or a miss before the next move. Recovery caps the wait. Dodges keep their earlier exit.</p>
          <p className="text-zinc-400 text-xs">60 ticks per second. Hit-stop pauses a landed strike. Knockdowns use a separate fixed pause. Click a default value to restore it.</p>
        </section>
      </div>
      <div className="flex items-center gap-3">Browser presets
        {slots.map(slot => <div className="flex gap-1" key={slot}>
          <button className="btn" onClick={() => preset(slot,true)}>Save {slot}</button>
          <button className="btn" disabled={!localStorage.getItem(slotKey(slot))} onClick={() => preset(slot,false)}>Load {slot}</button>
        </div>)}
      </div>
    </fieldset>
  </div>;
}
