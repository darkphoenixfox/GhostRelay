import { useEffect, useMemo, useRef, useState } from "react";
import { Boxes, Clapperboard, Eye, Flame, Gem, Glasses, Hash, Plus, Save, Skull, Trash2, Upload, Zap } from "lucide-react";
import ParticlePreview from "./ParticlePreview";
import ComicPreview from "./ComicPreview";
import ShowPreview from "./ShowPreview";
import { api, assetUrl } from "./api";
import { CINEMATIC_KINDS, COMIC_FROM, type ComicPanel, ENEMY_AWARE, ENEMY_BASES, ENEMY_LOOKS, ITEM_TYPES, LOOKS, type CinematicDef, type EnemyDef, type ItemDef, type Library, type MeshDef, type MeshState, type ParticleDef, PARTICLE_PRESETS, type ProgramDef, SPRITES, type Show, type ShowSet } from "../../shared/library.ts";
import { ID_RE, type RoomSpec } from "../../shared/schema.ts";
import { isAbout } from "../../shared/events.ts";
import EventsEditor, { listen, refsFor } from "./events/EventsEditor";
import { useLibrary } from "./lib";
import type { GuardRef } from "./nav";
import { ColorField, Hint, Section, Select, Slider, TextField, Toggle, type Icon } from "./ui";

type Tab = "items" | "meshes" | "enemies" | "cinematics" | "panels" | "programs" | "particles" | "events";
const TABS: { k: Tab; label: string; icon: Icon; one: string; about: string }[] = [
  { k: "items", label: "Items", icon: Gem, one: "item type", about: "What the player can pick up. An item's type says what it is for: a weapon goes in its slot, a single-use item on the player's belt, armor is worn, ammo adds spare rounds, a document goes to NOTES. Keys take up belt space. Events can check whether the player carries them." },
  { k: "meshes", label: "3D meshes", icon: Boxes, one: "mesh type", about: "Models that stand in a room and are drawn live: containers, machines, screens. A type can have states (closed, open, empty…), each with a look and an animation; events change the state and ask about it." },
  { k: "enemies", label: "Enemies", icon: Skull, one: "enemy type", about: "A type is a body with its behaviour (its base, which is code) and its own numbers. Rooms place enemy spawns of a type." },
  { k: "cinematics", label: "Cinematics", icon: Clapperboard, one: "cinematic", about: "A picture or a video an event shows over the room, while the room waits: a tall picture that scrolls, a still, or a video." },
  { k: "panels", label: "Panels", icon: Hash, one: "panel", about: "Puzzle screens an event opens. A panel ends solved, failed or cancelled, and each of those can set off events. Panels used in one room only can also be made in that room." },
  { k: "programs", label: "Training", icon: Glasses, one: "program", about: "The neural training's combat programs (D-257), offered in this order by the action “Open the training programs”, then Quit simulation. A program moves the player to its room and spawn with nothing; that room holds the program's enemies and items instead of its own. Dying in a program shows the menu again; Quit brings the player back where they were, as they were." },
  { k: "particles", label: "Particles", icon: Flame, one: "particle preset", about: "How a room's particle emitters look and move: smoke, gas, fire. Rooms place emitters on surfaces and pick a preset; the preview draws it as the game does." },
  { k: "events", label: "Global events", icon: Zap, one: "event", about: "Events for the whole game: they are tried in every room, after the room's own. Use them for rules that hold everywhere (what an item does when used, what happens when the player dies or a new game starts)." },
];

const canon = (v: unknown): string =>
  JSON.stringify(v, (_k, x) => (x && typeof x === "object" && !Array.isArray(x) ? Object.fromEntries(Object.entries(x).sort(([a], [b]) => (a < b ? -1 : 1))) : x));

/** Where the rooms and the Library itself use an entry, as short words ("room start", "an event"). */
function usedBy(tab: Tab, id: string, lib: Library, specs: RoomSpec[]): string[] {
  const out: string[] = [];
  const kind = tab === "items" ? "item" : tab === "cinematics" ? "cinematic" : tab === "panels" ? "panel" : null;
  for (const s of specs) {
    const placed = tab === "items" ? (s.items ?? []).some((i) => i.kind === id)
      : tab === "meshes" ? (s.meshes ?? []).some((m) => m.type === id)
        : tab === "enemies" ? (s.enemies ?? []).some((e) => e.kind === id)
          : tab === "particles" ? (s.emitters ?? []).some((e) => e.preset === id) : false;
    if (placed || (kind && (s.events ?? []).some((e) => isAbout(e, kind, id)))) out.push(`room ${s.id}`);
  }
  if (kind && lib.events.some((e) => isAbout(e, kind, id))) out.push("a global event");
  for (const [k, p] of Object.entries(lib.programs)) {
    if ((tab === "enemies" && p.enemies.some((e) => e.kind === id)) || (tab === "items" && p.items.some((i) => i.kind === id))) out.push(`program ${k}`);
  }
  if (tab === "particles" && Object.entries(lib.particles).some(([k, d]) => k !== id && d.with === id)) out.push("another preset's “with”");
  if (tab === "meshes" && Object.entries(lib.meshes).some(([k, m]) => k !== id && (m.states ?? []).some((q) => q.look === id))) out.push("another mesh type's look");
  return out;
}

/** The Library (D-152): everything the rooms place and the events name, defined
 *  once for the whole game. Saved together with Save (or when leaving, D-062). */
export default function LibraryView({ guard, onSaved }: { guard: GuardRef; onSaved: () => void }) {
  const [stored, media, setStored, reloadMedia] = useLibrary();
  const [lib, setLib] = useState<Library | null>(null);
  const [saved, setSaved] = useState<Library | null>(null);
  const [tab, setTab] = useState<Tab>("items");
  const [comicSel, setComicSel] = useState(0);   // the comic panel picked in the preview
  const [at, setAt] = useState<Record<Tab, string>>({ items: "", meshes: "", enemies: "", cinematics: "", panels: "", programs: "", particles: "", events: "" });
  const [status, setStatus] = useState("");
  const [busy, setBusy] = useState(false);
  const [models, setModels] = useState<string[]>([]);
  const [rooms, setRooms] = useState<string[]>([]);
  const [specs, setSpecs] = useState<RoomSpec[]>([]);
  const [newId, setNewId] = useState("");
  const upload = useRef<HTMLInputElement>(null);
  const glb = useRef<HTMLInputElement>(null);   // a model upload (D-194)

  useEffect(() => {
    api.library().then((l) => {
      setLib(l);
      setSaved(l);
    }).catch((e: Error) => setStatus(e.message));
    api.models().then(setModels).catch(() => {});
    api.rooms().then(async (ids) => {
      setRooms(ids);
      setSpecs((await Promise.all(ids.map((id) => api.room(id).then((r) => r.spec).catch(() => null)))).filter((s): s is RoomSpec => !!s));
    }).catch(() => {});
  }, []);

  const dirty = useMemo(() => !!lib && !!saved && canon(lib) !== canon(saved), [lib, saved]);
  const save = async (): Promise<boolean> => {
    if (!lib) return false;
    setBusy(true);
    let ok = false;
    try {
      const l = await api.saveLibrary(lib);
      setLib(l);
      setSaved(l);
      setStored(l);
      setStatus("Saved: assets/library.json. A running game reads it when it next starts.");
      onSaved();
      ok = true;
    } catch (e) {
      setStatus(`Not saved: ${(e as Error).message}`);
    }
    setBusy(false);
    return ok;
  };
  useEffect(() => {
    guard.current = { unsaved: () => (dirty ? "the Library" : ""), save };
  });
  useEffect(() => () => {
    guard.current = null;
  }, [guard]);
  useEffect(() => {
    const onKey = (e: KeyboardEvent) => {
      if ((e.ctrlKey || e.metaKey) && e.key.toLowerCase() === "s") {
        e.preventDefault();
        save();
      }
    };
    window.addEventListener("keydown", onKey);
    return () => window.removeEventListener("keydown", onKey);
  });

  if (!lib) return <div className="p-6 text-sm text-zinc-500">{status || "Loading…"}</div>;
  void stored;

  const info = TABS.find((t) => t.k === tab)!;
  const section = tab === "events" ? {} : (lib[tab] as Record<string, unknown>);
  const ids = Object.keys(section);
  const cur = ids.includes(at[tab]) ? at[tab] : ids[0] ?? "";
  const put = <T,>(f: (d: T) => void) => {
    const l = structuredClone(lib);
    f((l[tab as Exclude<Tab, "events">] as Record<string, T>)[cur]);
    setLib(l);
  };
  const add = () => {
    const id = newId.trim().toLowerCase();
    if (!ID_RE.test(id)) return setStatus("An id is small letters, digits and _, starting with a letter.");
    if (ids.includes(id)) return setStatus(`There is already one called ${id}.`);
    const l = structuredClone(lib);
    if (tab === "items") l.items[id] = { type: "key", name: id, size: 1, stack: 1 };
    else if (tab === "meshes") l.meshes[id] = { name: id, model: models.find((m) => m.includes("/items/")) ?? models[0] ?? "assets/models/items/blodex.glb" };
    else if (tab === "enemies") l.enemies[id] = { base: "zombie", name: id, hp: 7, damage: 20, getups: 1, ground_hp: 3, speed: 1 };
    else if (tab === "cinematics") {
      const file = media.scenes.find((f) => !f.endsWith(".ogv"));
      if (!file) return setStatus("Upload a picture first.");
      l.cinematics[id] = { kind: "still", file, seconds: 4, x: 0.5, y: 0.5, w: 1, back: 1, skip: true };
    } else if (tab === "panels") l.panels[id] = { type: "keypad", code: "0000" };
    else if (tab === "programs") l.programs[id] = { name: id, room: "training", spawn: "practice", enemies: [], items: [] };
    else if (tab === "particles") l.particles[id] = { ...structuredClone(PARTICLE_PRESETS.smoke), name: id };
    setLib(l);
    setAt({ ...at, [tab]: id });
    setNewId("");
    setStatus("");
  };
  const uses = cur ? usedBy(tab, cur, lib, specs) : [];
  const remove = () => {
    const l = structuredClone(lib);
    delete (l[tab as Exclude<Tab, "events">] as Record<string, unknown>)[cur];
    setLib(l);
  };
  const uploadScene = async (f: File) => {
    const name = f.name.toLowerCase().replace(/\.jpeg$/, ".jpg").replace(/[^a-z0-9_.]/g, "_");
    try {
      const r = await api.putScene(name, f);
      reloadMedia();
      if (tab === "items" && cur && !r.file.endsWith(".ogv")) put<ItemDef>((d) => { d.picture = r.file; });
      if (tab === "cinematics" && cur) put<CinematicDef>((c) => { c.file = r.file; if (r.file.endsWith(".ogv")) c.kind = "video"; else if (c.kind === "video") c.kind = "still"; });
      setStatus(`Uploaded ${r.file} to assets/scenes.`);
    } catch (e) {
      setStatus((e as Error).message);
    }
  };
  /** Uploads a .glb (D-194) and makes it this type's model: items go in assets/models/items, meshes in props. */
  const uploadModel = async (f: File) => {
    const name = f.name.toLowerCase().replace(/[^a-z0-9_.]/g, "_").replace(/^(.{0,36}).*?\.glb$/, "$1.glb");
    try {
      const r = await api.putModel(name, f, tab === "items" ? "items" : "props");
      setModels(await api.models());
      if (tab === "items" && cur) put<ItemDef>((d) => { d.model = r.path; });
      if (tab === "meshes" && cur) put<MeshDef>((d) => { d.model = r.path; });
      setStatus(`Uploaded ${r.path}. Save to keep it as this type's model; the game imports it on its next run.`);
    } catch (e) {
      setStatus((e as Error).message);
    }
  };
  const modelField = (value: string | undefined, none: boolean, set: (v: string) => void) => (
    <div className="flex items-end gap-1">
      <div className="flex-1"><Select label="3D model" value={value ?? ""} options={modelOptions(value, none)} onChange={set} /></div>
      <button className="btn !h-[26px]" title="Upload a .glb from this PC and use it" aria-label="Upload a .glb" onClick={() => glb.current?.click()}><Upload size={12} /> .glb</button>
    </div>
  );
  /** How the model is shown in the game's windows (D-196): a live preview of each, and its framing. */
  const showSection = (modelPath: string | undefined, show: Show | undefined, wheres: readonly ("dialog" | "inventory")[]) => {
    const setShow = (w: "dialog" | "inventory", f: (q: ShowSet) => void) => put<ItemDef | MeshDef>((d) => {
      const sh: Show = structuredClone(d.show ?? {});
      const q: ShowSet = sh[w] ?? {};
      f(q);
      for (const k of ["turn", "tilt", "roll"] as const) if (!q[k]) delete q[k];
      if (q.zoom === 1) delete q.zoom;
      if (q.flat === "auto") delete q.flat;
      if (Object.keys(q).length) sh[w] = q; else delete sh[w];
      if (Object.keys(sh).length) d.show = sh; else delete d.show;
    });
    const NAMES = { dialog: "In the pickup and examine window", inventory: "In the inventory" } as const;
    return (
      <Section key="show" icon={Eye} title="How it is shown">
        {!modelPath ? <Hint>Give it a 3D model to see it here.</Hint> : (
          <div className="flex flex-wrap gap-4">
            {wheres.map((w) => {
              const q = show?.[w] ?? {};
              return (
                <div key={w} className="flex flex-col gap-1.5 w-[260px]" aria-label={NAMES[w]}>
                  <ShowPreview path={modelPath} where={w} show={q} label={NAMES[w]} />
                  <Slider label="Turn" min={-180} max={180} step={5} unit="°" value={q.turn ?? 0} onChange={(v) => setShow(w, (x) => (x.turn = v))} onPreview={(v) => setShow(w, (x) => (x.turn = v))} />
                  <Slider label="Tilt toward you" min={-90} max={90} step={5} unit="°" value={q.tilt ?? 0} onChange={(v) => setShow(w, (x) => (x.tilt = v))} onPreview={(v) => setShow(w, (x) => (x.tilt = v))} />
                  <Slider label="Roll" min={-180} max={180} step={5} unit="°" value={q.roll ?? 0} onChange={(v) => setShow(w, (x) => (x.roll = v))} onPreview={(v) => setShow(w, (x) => (x.roll = v))} />
                  <Slider label="Zoom" min={0.3} max={3} step={0.05} unit="×" value={q.zoom ?? 1} onChange={(v) => setShow(w, (x) => (x.zoom = v))} onPreview={(v) => setShow(w, (x) => (x.zoom = v))} />
                  <Select label="A flat thing lying down" value={q.flat ?? "auto"} onChange={(v) => setShow(w, (x) => (x.flat = v as ShowSet["flat"]))}
                    options={[{ v: "auto", label: w === "dialog" ? "auto: stood up if it is flat" : "auto: as modelled" }, { v: "stand", label: "always stood up, top to you" }, { v: "keep", label: "as modelled" }]} />
                  {Object.keys(q).length > 0 && <button className="btn self-start" onClick={() => setShow(w, (x) => { for (const k of Object.keys(x)) delete (x as Record<string, unknown>)[k]; })}>Back to the automatic fit</button>}
                </div>
              );
            })}
          </div>
        )}
        <Hint>The game fits the model to the window first; these turn and zoom it from there. Drag a preview to look around it: only the look, nothing is saved.</Hint>
      </Section>
    );
  };
  const num = <T,>(label: string, get: number | undefined, def: number, min: number, max: number, step: number, set: (d: T, v: number) => void, tip?: string, unit = "") => (
    <Slider label={label} tip={tip} min={min} max={max} step={step} unit={unit} value={get ?? def} onChange={(v) => put<T>((d) => set(d, v))} />
  );
  const modelOptions = (value: string | undefined, none: boolean) => [
    ...(none ? [{ v: "", label: "none" }] : []),
    ...(value && !models.includes(value) ? [{ v: value, label: `${value} (missing)` }] : []),
    ...models.map((m) => ({ v: m, label: m.replace("assets/models/", "") })),
  ];

  const form = () => {
    if (!cur) return <Hint>Nothing here yet: type an id on the left and press +.</Hint>;
    if (tab === "items") {
      const it = lib.items[cur];
      const type = ITEM_TYPES.find((t) => t.v === it.type)!;
      const P = (f: (d: ItemDef, v: string) => void) => (v: string) => put<ItemDef>((d) => f(d, v));
      return (
        <>
          <Section icon={Gem} title={`Item type ${cur}`}>
            <Select label="Type" value={it.type} options={ITEM_TYPES.map((t) => ({ v: t.v, label: `${t.label} · ${t.where}` }))} onChange={P((d, v) => (d.type = v as ItemDef["type"]))} />
            <TextField label="Name" tip="A translation key from core/locale/strings.csv, or the name itself" value={it.name} onChange={P((d, v) => (d.name = v))} />
            <TextField label="Description" tip="Shown in the terminal when the player examines it: a translation key, or the text itself" value={it.desc} onChange={P((d, v) => (v ? (d.desc = v) : delete d.desc))} />
            <TextField label="Line when found" tip="The pickup window's line for it. Empty = “You found a <name>. Take it?”" value={it.found} onChange={P((d, v) => (v ? (d.found = v) : delete d.found))} />
            {modelField(it.model, true, P((d, v) => (v ? (d.model = v) : delete d.model)))}
            <Select label="Picture (assets/scenes)" tip="Shown in its pickup and examine window when it has no 3D model, such as the armor" value={it.picture ?? ""}
              options={[{ v: "", label: "none" }, ...(it.picture && !media.scenes.includes(it.picture) ? [{ v: it.picture, label: `${it.picture} (missing)` }] : []), ...media.scenes.filter((f) => !f.endsWith(".ogv")).map((f) => ({ v: f }))]}
              onChange={P((d, v) => (v ? (d.picture = v) : delete d.picture))} />
            <button className="btn self-start" onClick={() => upload.current?.click()}><Upload size={12} /> Upload a picture</button>
            {it.picture && media.scenes.includes(it.picture) && <img src={assetUrl(`assets/scenes/${it.picture}`)} alt="" className="max-h-40 self-start rounded border border-zinc-800" />}
            {it.model && it.picture && <Hint>The window shows the 3D model; the picture is only used without one.</Hint>}
            <Toggle label="Lies on its side in a room" tip="For a model built standing up, such as a gun" value={it.lay} onChange={(v) => put<ItemDef>((d) => (v ? (d.lay = true) : delete d.lay))} />
          </Section>
          {showSection(it.model, it.show, it.type === "armor" || it.type === "ammo" ? ["dialog"] : ["dialog", "inventory"])}
          <Section icon={Hash} title="Numbers">
            {(it.type === "single_use" || it.type === "key" || it.type === "ranged") && num<ItemDef>("Inventory squares when stored", it.size, 1, 1, 2, 1, (d, v) => (d.size = v))}
            {(it.type === "single_use" || it.type === "key") && num<ItemDef>("Most in one stack", it.stack, 1, 1, 20, 1, (d, v) => (d.stack = v))}
            {it.type === "single_use" && num<ItemDef>("Life it gives back when used", it.heal, 0, 0, 100, 5, (d, v) => (d.heal = v), "0 = it does nothing by itself: give it a “Player uses an item” event")}
            {(it.type === "ranged" || it.type === "ammo") && <Select label="Ammunition" value={it.ammo_family ?? "magazine"}
              options={[{ v: "magazine", label: "Handgun magazine" }, { v: "slug", label: "Shotgun slugs" }]}
              onChange={P((d, v) => (v === "slug" ? (d.ammo_family = "slug") : delete d.ammo_family))} />}
            {it.type === "ranged" && num<ItemDef>(it.ammo_family === "slug" ? "Tube capacity" : "Rounds in its magazine", it.rounds, 10, 1, 100, 1, (d, v) => (d.rounds = v))}
            {(it.type === "ranged" || it.type === "melee") && num<ItemDef>("Life a hit takes", it.damage, 3, 0, 50, 1, (d, v) => (d.damage = v))}
            {it.type === "ammo" && num<ItemDef>("Rounds a pickup gives", it.rounds, 10, 1, 200, 1, (d, v) => (d.rounds = v))}
            {it.type === "document" && (
              <label className="flex flex-col gap-1">
                <span className="text-[11px] text-zinc-400">What it says · _between underscores_ = in cyan</span>
                <textarea className="field min-h-32 font-mono text-[11px]" aria-label="What it says" defaultValue={it.text ?? ""} key={cur}
                  onBlur={(e) => put<ItemDef>((d) => (e.target.value ? (d.text = e.target.value) : delete d.text))} />
              </label>
            )}
            <Hint>
              {it.type === "melee" ? "A melee weapon is carried in its slot, but striking with one is not in the game yet: that needs code."
                : it.type === "ranged" && it.ammo_family === "slug" ? "Uses the gun slot when equipped. Loads loose slugs one at a time."
                : it.type === "ranged" ? "Uses the gun slot when equipped. Reloads from spare magazines."
                  : it.type === "armor" ? "Taking it puts it on. Events ask “Player has an item” for it to know whether the player wears it."
                    : it.type === "key" ? "It does nothing by itself: events ask whether the player has it (a door's lock, a machine)."
                      : `It goes to ${type.where}.`}
            </Hint>
          </Section>
        </>
      );
    }
    if (tab === "meshes") {
      const m = lib.meshes[cur];
      const P = (f: (d: MeshDef, v: string) => void) => (v: string) => put<MeshDef>((d) => f(d, v));
      const states = m.states ?? [];
      const setStates = (f: (l: MeshState[]) => MeshState[]) => put<MeshDef>((d) => {
        const l = f(structuredClone(d.states ?? []));
        if (l.length) d.states = l;
        else delete d.states;
      });
      const looks = [{ v: "same", label: "as it is" }, { v: "dark_glass", label: "its glass goes dark" }, { v: "hidden", label: "hidden" },
        ...Object.keys(lib.meshes).filter((k) => k !== cur).map((k) => ({ v: k, label: `the model of ${k}` }))];
      return (
        <>
          <Section icon={Boxes} title={`Mesh type ${cur}`}>
            <TextField label="Name" tip="Shown when the player looks at it: a translation key, or the name itself" value={m.name} onChange={P((d, v) => (d.name = v))} />
            <TextField label="Description" value={m.desc} onChange={P((d, v) => (v ? (d.desc = v) : delete d.desc))} />
            {modelField(m.model, false, P((d, v) => (d.model = v)))}
            <Toggle label="Ragdoll (loose props with fallen staff rig)" value={!!m.ragdoll} onChange={(v) => put<MeshDef>((d) => (v ? (d.ragdoll = true) : delete d.ragdoll))} />
            <Select label="Loose prop impact" value={m.impact_sound ?? ""} options={[
              { v: "", label: "Use physical material" }, { v: "office_chair", label: "Padded chair with casters" },
              { v: "plastic_chair", label: "Plastic chair" },
              { v: "range_target", label: "Practice target" }, { v: "flesh", label: "Body / flesh" },
            ]} onChange={P((d, v) => { if (v) d.impact_sound = v as MeshDef["impact_sound"]; else delete d.impact_sound; })} />
            <Toggle label="Blocks the floor it stands on" value={!!m.block} onChange={(v) => put<MeshDef>((d) => (v ? (d.block = [1, 1]) : delete d.block))} />
            {m.block && num<MeshDef>("Blocks: width", m.block[0], 1, 0.05, 10, 0.01, (d, v) => (d.block = [v, d.block![1]]), undefined, " m")}
            {m.block && num<MeshDef>("Blocks: depth", m.block[1], 1, 0.05, 10, 0.01, (d, v) => (d.block = [d.block![0], v]), undefined, " m")}
            <Hint>One that blocks is lit as fixed scenery and casts its own shadow on the floor.</Hint>
          </Section>
          {showSection(m.model, m.show, ["dialog"])}
          <Section icon={Zap} title="States" count={states.length}>
            {states.map((q, i) => (
              <div key={i} className="flex flex-col gap-1 rounded border border-zinc-800 p-1.5">
                <div className="flex items-end gap-1">
                  <div className="flex-1"><TextField label={i === 0 ? "State (how it starts)" : "State"} value={q.id}
                    onChange={(v) => (ID_RE.test(v) && !states.some((o, j) => j !== i && o.id === v) ? setStates((l) => { l[i].id = v; return l; }) : setStatus("A state's name is small letters, digits and _, and no two alike."))} /></div>
                  <button className="text-zinc-500 hover:text-rose-400 p-1" aria-label={`Remove state ${q.id}`} onClick={() => setStates((l) => l.filter((_, j) => j !== i))}><Trash2 size={12} /></button>
                </div>
                <Select label="Looks" value={q.look ?? "same"} options={[...(q.look && !looks.some((o) => o.v === q.look) && !LOOKS.includes(q.look) ? [{ v: q.look, label: `${q.look} (missing)` }] : []), ...looks]}
                  onChange={(v) => setStates((l) => { if (v === "same") delete l[i].look; else l[i].look = v; return l; })} />
                <TextField label="Animation" tip="The name of a clip in its model. Played once when the state is entered and held on its last frame, or round and round" value={q.anim} placeholder="none"
                  onChange={(v) => setStates((l) => { if (v) l[i].anim = v; else { delete l[i].anim; delete l[i].loop; } return l; })} />
                <Toggle label="Walk through in this state (fixed meshes)" value={q.passable} onChange={(v) => setStates((l) => { if (v) l[i].passable = true; else delete l[i].passable; return l; })} />
                {q.anim && <Toggle label="Plays round and round" value={q.loop} onChange={(v) => setStates((l) => { if (v) l[i].loop = true; else delete l[i].loop; return l; })} />}
              </div>
            ))}
            <button className="btn self-start" onClick={() => setStates((l) => [...l, { id: ["closed", "open", "empty"].find((n) => !l.some((q) => q.id === n)) ?? `state${l.length + 1}` }])}><Plus size={12} /> Add a state</button>
            <Hint>A mesh with no states always looks the same. To animate one all the time, give it one state with a looping animation. When a state's look differs from the one before, the picture goes briefly to black for the change (a cinematic hides it instead).</Hint>
          </Section>
        </>
      );
    }
    if (tab === "particles") {   // D-202
      const d = lib.particles[cur];
      const P = (f: (q: ParticleDef) => void) => put<ParticleDef>(f);
      const others = Object.keys(lib.particles).filter((k) => k !== cur && !lib.particles[k].with);
      const stop = (i: number, f: (c: [number, number, number, number]) => void) => P((q) => f(q.colors[i]));
      return (
        <>
          <Section icon={Flame} title={`Particle preset ${cur}`}>
            <ParticlePreview lib={lib} preset={cur} />
            <TextField label="Name" value={d.name} onChange={(v) => P((q) => (q.name = v))} />
            <Select label="Sprite" tip="The soft texture each particle is drawn with" value={d.sprite} options={SPRITES.map((x) => ({ v: x.v, label: x.label }))} onChange={(v) => P((q) => (q.sprite = v as ParticleDef["sprite"]))} />
            <Select label="Blend" tip="Glowing adds its light to what is behind (fire); mixed covers it (smoke, gas)" value={d.blend ?? "mix"}
              options={[{ v: "mix", label: "Mixed (smoke, gas)" }, { v: "add", label: "Glowing (fire, sparks)" }]} onChange={(v) => P((q) => (v === "add" ? (q.blend = "add") : delete q.blend))} />
            <Select label="Comes out" tip="A steady stream (smoke, fire) or groups at once, a random gap apart (sparks)" value={d.burst ? "burst" : "stream"}
              options={[{ v: "stream", label: "In a steady stream" }, { v: "burst", label: "In bursts (sparks)" }]}
              onChange={(v) => P((q) => { if (v === "burst") { q.burst = [5, 10]; q.gap = [0.25, 2.2]; } else { delete q.burst; delete q.gap; } })} />
            {d.burst ? (<>
              {num<ParticleDef>("Fewest in a burst", d.burst[0], 5, 1, 50, 1, (q, v) => (q.burst = [v, Math.max(v, q.burst![1])]))}
              {num<ParticleDef>("Most in a burst", d.burst[1], 10, 1, 50, 1, (q, v) => (q.burst = [Math.min(v, q.burst![0]), v]))}
              {num<ParticleDef>("Shortest gap", d.gap?.[0], 0.25, 0.02, 10, 0.01, (q, v) => (q.gap = [v, Math.max(v, q.gap?.[1] ?? v)]), "Between one burst and the next", " s")}
              {num<ParticleDef>("Longest gap", d.gap?.[1], 2.2, 0.02, 10, 0.01, (q, v) => (q.gap = [Math.min(v, q.gap?.[0] ?? v), v]), undefined, " s")}
            </>) : num<ParticleDef>("Particles at once", d.amount, 30, 1, 300, 1, (q, v) => (q.amount = v))}
            {num<ParticleDef>("Life of a particle", d.lifetime, 3, 0.1, 15, 0.1, (q, v) => (q.lifetime = v), undefined, " s")}
            {num<ParticleDef>("Speed out of the surface", d.speed, 0.3, 0, 5, 0.01, (q, v) => (q.speed = v), undefined, " m/s")}
            {num<ParticleDef>("Spread", d.spread, 15, 0, 180, 1, (q, v) => (q.spread = v), "How far from straight out they may leave", "°")}
            {num<ParticleDef>("Rise", d.rise, 0, -10, 5, 0.01, (q, v) => (q.rise = v), "Up (hot smoke, flames) or, below 0, sinking (heavy gas); −9.8 falls as a stone (sparks)", " m/s²")}
            {num<ParticleDef>("Drag", d.drag, 0, 0, 5, 0.01, (q, v) => (q.drag = v), "How quickly they slow down", " m/s²")}
            {num<ParticleDef>("Size at the start", d.size[0], 0.3, 0.005, 5, 0.001, (q, v) => (q.size = [v, q.size[1]]), undefined, " m")}
            {num<ParticleDef>("Size at the end", d.size[1], 1, 0.005, 5, 0.001, (q, v) => (q.size = [q.size[0], v]), undefined, " m")}
            {num<ParticleDef>("Spin", d.turn, 0, 0, 360, 1, (q, v) => (q.turn = v), "At most, either way", "°/s")}
            {num<ParticleDef>("Soft edge", d.soft, 0.35, 0, 1, 0.01, (q, v) => (q.soft = v), "How far from a surface a particle melts into it. Near 0 for sparks, which are born on it", " m")}
            {num<ParticleDef>("Width of the source", d.area, 0.1, 0, 2, 0.01, (q, v) => (q.area = v), "The radius of the disc they leave from", " m")}
          </Section>
          <Section icon={Flame} title="Colour over its life" count={d.colors.length}>
            {d.colors.map((c, i) => (
              <div key={i} className="flex items-end gap-1" aria-label={`Colour ${i + 1}`}>
                <div className="flex-1"><ColorField label={i === 0 ? "At the start" : i === d.colors.length - 1 ? "At the end" : `Then (${i + 1})`} value={[c[0], c[1], c[2]]}
                  onChange={(v) => stop(i, (x) => { x[0] = v[0]; x[1] = v[1]; x[2] = v[2]; })} /></div>
                <div className="w-40"><Slider label="Opacity" min={0} max={1} step={0.01} value={c[3]} onChange={(v) => stop(i, (x) => (x[3] = v))} /></div>
                {d.colors.length > 2 && <button className="btn !h-[26px]" aria-label={`Remove colour ${i + 1}`} onClick={() => P((q) => q.colors.splice(i, 1))}><Trash2 size={12} /></button>}
              </div>
            ))}
            {d.colors.length < 4 && <button className="btn self-start" onClick={() => P((q) => q.colors.splice(q.colors.length - 1, 0, [...q.colors[q.colors.length - 1]] as [number, number, number, number]))}>Add a colour</button>}
            <Hint>Spread evenly over a particle's life. An opacity of 0 at the start fades each one in; at the end, out.</Hint>
          </Section>
          <Section icon={Flame} title="Light and company">
            {num<ParticleDef>("Light", d.light, 0, 0, 6, 0.05, (q, v) => { if (v > 0) { q.light = v; q.light_color ??= [1, 0.55, 0.22]; } else { delete q.light; delete q.light_color; } }, "A flickering light that lights the characters (fire). 0 = none")}
            {(d.light ?? 0) > 0 && <ColorField label="Its colour" value={d.light_color ?? [1, 0.55, 0.22]} onChange={(v) => P((q) => (q.light_color = v))} />}
            <Select label="Comes with" tip="Another preset that comes out of the same spot (a fire's smoke)" value={d.with ?? ""}
              options={[{ v: "", label: "nothing" }, ...others.map((k) => ({ v: k, label: lib.particles[k].name || k }))]} onChange={(v) => P((q) => (v ? (q.with = v) : delete q.with))} />
            {PARTICLE_PRESETS[cur] && <button className="btn self-start" onClick={() => P((q) => { const fresh = structuredClone(PARTICLE_PRESETS[cur]); for (const k of Object.keys(q)) delete (q as unknown as Record<string, unknown>)[k]; Object.assign(q, fresh); })}>Back to the built-in {cur}</button>}
          </Section>
        </>
      );
    }
    if (tab === "enemies") {
      const e = lib.enemies[cur];
      const aw = ENEMY_AWARE[e.base] ?? ENEMY_AWARE.zombie;
      return (
        <Section icon={Skull} title={`Enemy type ${cur}`}>
          <Select label="Base" tip="Its body and behaviour. A new base is code" value={e.base} options={ENEMY_BASES.map((b) => ({ v: b.v, label: b.label }))} onChange={(v) => put<EnemyDef>((d) => (d.base = v))} />
          <TextField label="Name" value={e.name} onChange={(v) => put<EnemyDef>((d) => (d.name = v))} />
          {num<EnemyDef>("Blows to drop it", e.hp, 7, 1, 60, 1, (d, v) => (d.hp = v), "A handgun shot counts as its damage in blows")}
          {num<EnemyDef>("Times it gets back up", e.getups, 1, 0, 10, 1, (d, v) => (d.getups = v))}
          {e.base === "alter_ego" && <Toggle label="Wake-up kick when approached" value={!!e.wake_kick}
            onChange={(v) => put<EnemyDef>((d) => (v ? (d.wake_kick = true) : delete d.wake_kick))} />}
          <Toggle label="First grounded hit is fatal" value={e.ground_hp === 1} onChange={(v) => put<EnemyDef>((d) => (d.ground_hp = v ? 1 : 3))} />
          <Hint>A surviving enemy starts rising on the first ground hit. Only two hits can land before it stands.</Hint>
          {num<EnemyDef>("Life one of its blows takes", e.damage, 20, 0, 100, 1, (d, v) => (d.damage = v), "Of the player's 100")}
          {(e.base === "capoeira" || e.base === "boxer") && num<EnemyDef>("Dodge chance", e.evade, 0.35, 0, 1, 0.05, (d, v) => (d.evade = v))}
          {num<EnemyDef>("Walking pace", e.speed, 1, 0.2, 3, 0.05, (d, v) => (d.speed = v), "Times the base's own pace", "×")}
          {num<EnemyDef>("First alert pause", e.alert_pause, 0.45, 0, 3, 0.01, (d, v) => (d.alert_pause = v), "Time spent turning or calling out before pursuit after seeing the player or hearing combat", " s")}
          {num<EnemyDef>("Hesitation, at most", e.delay, 1, 0, 3, 0.01, (d, v) => (d.delay = v), "Before it reacts to the player or sets off walking, it waits a random time up to this; before a swipe, up to half of it. Being hit is never delayed", " s")}
          {num<EnemyDef>("Chance it swipes at once", e.eager, 0.4, 0, 1, 0.05, (d, v) => (d.eager = v), "How often it strikes the moment the player is in reach, with no hesitation. 0.4 = two times in five")}
          {num<EnemyDef>("Sees the player from", e.sight, aw.sight, 0, 40, 0.5, (d, v) => (d.sight = v), "Before it has noticed the player, it sees no further than this. Once it has, it hunts by line of sight alone", " m")}
          {num<EnemyDef>("Field of view", e.view, aw.view, 0, 360, 5, (d, v) => (d.view = v), "Degrees across, round the way it faces: coming in behind it, it doesn't see the player", "°")}
          {num<EnemyDef>("Hears running from", e.hear, aw.hear, 0, 20, 0.25, (d, v) => (d.hear = v), "It hears the player running this close whichever way it faces, walking only half as close. Standing still makes no sound", " m")}
          <Select label="Look" tip="A training hologram (D-257) is drawn in blue light, casts no shadow, sparks instead of bleeding and fades once beaten. Greywire (D-289): its body greyed and veined, flickering where the plague has taken the hardware" value={e.look ?? ""} options={ENEMY_LOOKS.map((b) => ({ v: b.v, label: b.label }))} onChange={(v) => put<EnemyDef>((d) => { if (v === "hologram" || v === "greywire") d.look = v; else delete d.look; })} />
        </Section>
      );
    }
    if (tab === "cinematics") {
      const c = lib.cinematics[cur];
      const video = c.kind === "video";
      const files = media.scenes.filter((f) => f.endsWith(".ogv") === video);
      return (
        <>
          <Section icon={Clapperboard} title={`Cinematic ${cur}`}>
            <Select label="Kind" value={c.kind} options={CINEMATIC_KINDS.map((k) => ({ v: k.v, label: k.label }))}
              onChange={(v) => put<CinematicDef>((d) => {
                d.kind = v as CinematicDef["kind"];
                if (v === "comic") {
                  d.panels ??= [{ file: media.scenes[0] ?? "", seconds: 5, rect: [0.1, 0.1, 0.8, 0.8] }];
                  return;
                }
                delete d.panels; delete d.hold;
                const fits = media.scenes.filter((f) => f.endsWith(".ogv") === (v === "video"));
                if (!fits.includes(d.file) && fits[0]) d.file = fits[0];
              })} />
            {c.kind === "comic" && <Hint>A comic page: its panels come in one after another, each sliding in from its side and settling into place. A video starts as its panel comes. Each panel shows its whole picture, never cropped: Left, Top, Width and Height are the box it fits in. X skips it.</Hint>}
          </Section>
          {c.kind === "comic" && (c.panels ?? []).length > 0 && (
            <div className="sticky top-0 z-10 border-b border-zinc-800 bg-zinc-950 p-2">
              <ComicPreview def={c} selected={Math.min(comicSel, c.panels!.length - 1)}
                onSelect={(i) => { setComicSel(i); document.getElementById(`comic-panel-${i}`)?.scrollIntoView({ block: "nearest", behavior: "smooth" }); }}
                onRect={(i, r) => put<CinematicDef>((d) => (d.panels![i].rect = r))} />
            </div>
          )}
          {c.kind === "comic" && (c.panels ?? []).map((q, i) => {
            const P = (f: (p: ComicPanel, v: any) => void) => (v: any) => put<CinematicDef>((d) => f(d.panels![i], v));
            const nums: [string, number, number, number, number, (p: ComicPanel, v: number) => void, string?][] = [
              ["Seconds it plays", q.seconds, 0.5, 30, 0.1, (p, v) => (p.seconds = v), "Before it turns to ink: a video's length"],
              ["Seconds inked", q.after ?? 0, 0, 30, 0.1, (p, v) => { if (v > 0) p.after = v; else delete p.after; }, "How long it stays, inked, before the next panel comes"],
              ["Left", q.rect[0], -0.2, 1, 0.01, (p, v) => (p.rect[0] = v), "Shares of the screen's width"],
              ["Top", q.rect[1], -0.2, 1, 0.01, (p, v) => (p.rect[1] = v), "Shares of the screen's height"],
              ["Width", q.rect[2], 0.05, 1.2, 0.01, (p, v) => (p.rect[2] = v)],
              ["Height", q.rect[3], 0.05, 1.2, 0.01, (p, v) => (p.rect[3] = v)],
              ["Tilt", q.tilt ?? 0, -20, 20, 0.5, (p, v) => (p.tilt = v), "Degrees"],
            ];
            const still = !/\.ogv$/.test(q.file);
            const view = (k: "view" | "view_to", j: number) => (p: ComicPanel, v: number) => { const a = (p[k] ?? p.view ?? [0.5, 0.5, 1]).slice() as [number, number, number]; a[j] = v; p[k] = a; };
            const cut: [string, number, number, number, number, (p: ComicPanel, v: number) => void, string?][] = q.view ? [
              ["Cut: across", q.view[0], 0, 1, 0.01, view("view", 0), "The point of the picture at the panel's middle, as shares of it"],
              ["Cut: down", q.view[1], 0, 1, 0.01, view("view", 1)],
              ["Cut: width shown", q.view[2], 0.05, 1, 0.01, view("view", 2), "The share of the picture's width the panel shows: smaller is closer"],
              ["Ends: across", (q.view_to ?? q.view)[0], 0, 1, 0.01, view("view_to", 0), "Where the cut has moved by the end of its seconds: a pan, a zoom or both"],
              ["Ends: down", (q.view_to ?? q.view)[1], 0, 1, 0.01, view("view_to", 1)],
              ["Ends: width shown", (q.view_to ?? q.view)[2], 0.05, 1, 0.01, view("view_to", 2)],
            ] : [];
            return (
              <div key={i} id={`comic-panel-${i}`} onClick={() => setComicSel(i)}
                className={i === comicSel ? "ring-1 ring-amber-500/60" : ""}>
              <Section icon={Hash} title={`Panel ${i + 1}${i === comicSel ? " (picked)" : ""}`}
                actions={(c.panels!.length > 1) && <button className="text-[11px] text-zinc-400 hover:text-zinc-200" onClick={() => put<CinematicDef>((d) => d.panels!.splice(i, 1))}>Remove</button>}>
                <Select label="File (assets/scenes)" value={q.file} options={[...(!media.scenes.includes(q.file) ? [{ v: q.file, label: `${q.file} (missing)` }] : []), ...media.scenes.map((f) => ({ v: f }))]}
                  onChange={P((p, v) => (p.file = v))} />
                <Select label="Comes in from" value={q.from ?? "right"} options={COMIC_FROM.map((f) => ({ v: f }))} onChange={P((p, v) => (p.from = v))} />
                {i > 0 && <Toggle label="Starts a new page" tip="The panels before it leave as it comes" value={!!q.page} onChange={P((p, v) => (v ? (p.page = true) : delete p.page))} />}
                {still && <Toggle label="Cut to part of the picture" tip="The panel fills its box with part of the picture, panning or zooming while it plays (D-229)" value={!!q.view}
                  onChange={P((p, v) => { if (v) p.view = [0.5, 0.5, 0.6]; else { delete p.view; delete p.view_to; } })} />}
                {[...nums, ...cut].map(([label, value, min, max, step, set, tip]) => (
                  <Slider key={label} label={label} tip={tip} min={min} max={max} step={step} value={value} onChange={P(set)} />
                ))}
              </Section>
              </div>
            );
          })}
          {c.kind === "comic" && <button className="btn m-2 self-start" disabled={(c.panels ?? []).length >= 12}
            onClick={() => put<CinematicDef>((d) => d.panels!.push({ file: media.scenes[0] ?? "", seconds: 5, rect: [0.3, 0.2, 0.4, 0.6] }))}>Add a panel</button>}
          {c.kind === "comic" && <Section icon={Hash} title="Settings">
            {num<CinematicDef>("Seconds the whole page stays", c.hold, 2, 0, 30, 0.5, (d, v) => (d.hold = v), "After the last panel has played", " s")}
            <Toggle label="Panels turn to ink" tip="When a panel has played, its last frame turns to a black-and-white comic drawing" value={c.ink ?? true}
              onChange={(v) => put<CinematicDef>((d) => (v ? delete d.ink : (d.ink = false)))} />
            <Toggle label="X skips it" value={c.skip ?? true} onChange={(v) => put<CinematicDef>((d) => (d.skip = v))} />
          </Section>}
          {c.kind !== "comic" && <><Section icon={Hash} title="Picture">
            <Select label="File (assets/scenes)" value={c.file} options={[...(!files.includes(c.file) ? [{ v: c.file, label: `${c.file} (${media.scenes.includes(c.file) ? "wrong kind" : "missing"})` }] : []), ...files.map((f) => ({ v: f }))]}
              onChange={(v) => put<CinematicDef>((d) => (d.file = v))} />
            <button className="btn self-start" onClick={() => upload.current?.click()}><Upload size={12} /> Upload a picture or a video</button>
            {!video && media.scenes.includes(c.file) && <img src={assetUrl(`assets/scenes/${c.file}`)} alt="" className="max-h-56 self-start rounded border border-zinc-800" />}
            {video && media.scenes.includes(c.file) && <video src={assetUrl(`assets/scenes/${c.file}`)} controls muted className="max-h-56 self-start rounded border border-zinc-800" />}
            {c.kind === "scroll" && <Select label="Then changes to (assets/scenes)" tip="After the pan up the picture blurs out, changes to this one, sharpens and pans back down" value={c.then ?? ""}
              options={[{ v: "", label: "nothing: it stays" }, ...(c.then && !files.includes(c.then) ? [{ v: c.then, label: `${c.then} (missing)` }] : []), ...files.map((f) => ({ v: f }))]}
              onChange={(v) => put<CinematicDef>((d) => { if (v) d.then = v; else { delete d.then; delete d.blur; delete d.down; } })} />}
            {c.kind === "scroll" && c.then && media.scenes.includes(c.then) && <img src={assetUrl(`assets/scenes/${c.then}`)} alt="" className="max-h-56 self-start rounded border border-zinc-800" />}
            <Hint>{c.kind === "scroll" ? (c.then ? "A tall picture across the whole screen, panned from its foot to its top. It blurs out, changes to the second picture, sharpens and pans back down, then holds until X." : "A tall picture (the director's are 2160 × 3840) across the whole screen, panned from its foot to its top, then held until X.") : video ? "An Ogg Theora video (.ogv): the only kind the engine plays. Not yet tried in the browser build." : "A picture that stays for its seconds."}</Hint>
          </Section>
          <Section icon={Hash} title="Settings">
            {!video && num<CinematicDef>(c.kind === "scroll" ? "Seconds the pan takes" : "Seconds it stays", c.seconds, c.kind === "scroll" ? 7 : 4, 0.5, 60, 0.5, (d, v) => (d.seconds = v), undefined, " s")}
            {c.kind === "scroll" && c.then && num<CinematicDef>("Seconds of each blur", c.blur, 0.35, 0.05, 5, 0.05, (d, v) => (d.blur = v), "Blurring out, and as long again sharpening on the second picture", " s")}
            {c.kind === "scroll" && c.then && num<CinematicDef>("Seconds the pan down takes", c.down, 1.5, 0.1, 60, 0.1, (d, v) => (d.down = v), undefined, " s")}
            {c.kind !== "scroll" && num<CinematicDef>("Width on the screen", c.w, 1, 0.05, 1, 0.05, (d, v) => (d.w = v), "1 = as wide as the screen")}
            {c.kind !== "scroll" && num<CinematicDef>("Middle: across", c.x, 0.5, 0, 1, 0.05, (d, v) => (d.x = v), "0 = the left edge, 1 = the right edge")}
            {c.kind !== "scroll" && num<CinematicDef>("Middle: down", c.y, 0.5, 0, 1, 0.05, (d, v) => (d.y = v), "0 = the top, 1 = the foot")}
            {c.kind !== "scroll" && num<CinematicDef>("Room behind it", c.back, 1, 0, 1, 0.05, (d, v) => (d.back = v), "1 = black, 0 = the room shows around it")}
            {c.kind !== "scroll" && <Toggle label={video ? "Starts again when it ends" : "Stays until X"} value={c.loop} onChange={(v) => put<CinematicDef>((d) => (v ? (d.loop = true) : delete d.loop))} />}
            <Toggle label="X closes it" tip={c.kind === "scroll" ? "While it moves X jumps to its end; there X closes it" : "Off: it can't be skipped (a looping one can always be closed)"} value={c.skip ?? true}
              onChange={(v) => put<CinematicDef>((d) => (d.skip = v))} />
            <Select label="Sound as it opens (assets/sfx)" value={c.sound ?? ""} options={[{ v: "", label: "none" }, ...media.sounds.map((f) => ({ v: f }))]}
              onChange={(v) => { put<CinematicDef>((d) => (v ? (d.sound = v) : delete d.sound)); if (v) listen(`assets/sfx/${v}`); }} />
            <Hint>Whether it plays once or every time is the event's choice (“Only once in a game”).</Hint>
          </Section></>}
        </>
      );
    }
    if (tab === "programs") {   // D-257
      const g = lib.programs[cur];
      const numIn = (label: string, v: number, set: (n: number) => void) => (
        <input className="field !w-16 !py-[2px]" type="number" step={0.1} aria-label={label} title={label} value={v}
          onChange={(ev) => { const n = Number(ev.target.value); if (Number.isFinite(n)) set(n); }} />
      );
      const kinds = (sec: "enemies" | "items") => Object.keys(lib[sec]).map((k) => ({ v: k }));
      return (
        <Section icon={Glasses} title={`Program ${cur}`}>
          <TextField label="Name" tip="Shown in the menu: a translation key or plain text" value={g.name} onChange={(v) => put<ProgramDef>((d) => (d.name = v))} />
          <Select label="Room" value={g.room} options={(rooms.includes(g.room) ? rooms : [g.room, ...rooms]).map((r) => ({ v: r }))} onChange={(v) => put<ProgramDef>((d) => (d.room = v))} />
          <Select label="Spawn" value={g.spawn} options={[...new Set([g.spawn, ...Object.keys(specs.find((s) => s.id === g.room)?.spawns ?? {})])].map((v) => ({ v }))} onChange={(v) => put<ProgramDef>((d) => (d.spawn = v))} />
          <label><input type="checkbox" checked={!!g.choose_enemy} onChange={(ev) => { const checked = ev.target.checked; put<ProgramDef>((d) => { d.choose_enemy = checked; }); }} /> Let the player choose the opponent (single enemy only)</label>
          <Select label="Fight music" value={g.music ?? ""} options={[{ v: "", label: "The combat themes" }, ...(g.music && !media.music.includes(g.music) ? [{ v: g.music, label: `${g.music} (missing)` }] : []), ...media.music.map((f) => ({ v: f }))]} onChange={(v) => put<ProgramDef>((d) => { if (v) d.music = v; else delete d.music; })} />
          <Select label="Offered" tip="Shown in the menu from the start, or only once another program has been beaten: its first wave cleared (D-347)" value={g.after ?? ""}
            options={[{ v: "", label: "From the start" }, ...Object.keys(lib.programs).filter((k) => k !== cur).map((k) => ({ v: k, label: `After ${k} is beaten` })), ...(g.after && !lib.programs[g.after] ? [{ v: g.after, label: `After ${g.after} (missing)` }] : [])]}
            onChange={(v) => put<ProgramDef>((d) => { if (v) d.after = v; else delete d.after; })} />
          {(["enemies", "items"] as const).map((sec) => (
            <div key={sec} className="px-3 py-1.5 flex flex-col gap-1">
              <div className="text-zinc-400">{sec === "enemies" ? "Enemies (x, z m; facing °)" : "Items (x, y, z m; facing °)"}</div>
              {(g[sec] as { kind: string; pos: number[]; yaw?: number }[]).map((row, i) => (
                <div key={i} className="flex items-center gap-1">
                  <select className="field !w-36 !py-[2px]" aria-label={`${sec} ${i + 1} type`} value={row.kind} onChange={(ev) => put<ProgramDef>((d) => { (d[sec][i] as { kind: string }).kind = ev.target.value; })}>
                    {[...new Set([row.kind, ...kinds(sec).map((k) => k.v)])].map((k) => <option key={k} value={k}>{k}</option>)}
                  </select>
                  {row.pos.map((v, a) => <span key={a}>{numIn(`${sec} ${i + 1} ${"xyz"[sec === "enemies" && a === 1 ? 2 : a]}`, v, (n) => put<ProgramDef>((d) => { (d[sec][i] as { pos: number[] }).pos[a] = n; }))}</span>)}
                  {numIn(`${sec} ${i + 1} facing`, row.yaw ?? 0, (n) => put<ProgramDef>((d) => { (d[sec][i] as { yaw?: number }).yaw = n; }))}
                  <button className="btn" aria-label={`Remove ${sec} ${i + 1}`} onClick={() => put<ProgramDef>((d) => { d[sec].splice(i, 1); })}><Trash2 size={12} /></button>
                </div>
              ))}
              <button className="btn self-start" onClick={() => put<ProgramDef>((d) => {
                if (sec === "enemies") d.enemies.push({ kind: Object.keys(lib.enemies).find((k) => lib.enemies[k].look === "hologram") ?? Object.keys(lib.enemies)[0] ?? "zombie", pos: [0, -2], yaw: 0 });
                else d.items.push({ kind: Object.keys(lib.items)[0] ?? "blodex", pos: [0, 0, 0], yaw: 0 });
              })}><Plus size={12} /> Add {sec === "enemies" ? "an enemy" : "an item"}</button>
            </div>
          ))}
          <Hint>Positions are in the program's room. The room editor shows the room; the items lie on the floor at y 0.</Hint>
        </Section>
      );
    }
    if (tab === "panels") {
      const p = lib.panels[cur];
      return (
        <Section icon={Hash} title={`Panel ${cur}`}>
          <Select label="Type" tip="A new type of puzzle screen is code; its settings are edited here" value={p.type} options={[{ v: "keypad", label: "Keypad (a code)" }]} onChange={() => {}} />
          <TextField label="Code" tip="1 to 8 keypad characters: digits, * and #" value={p.code}
            onChange={(v) => (/^[0-9*#]{1,8}$/.test(v) ? put<{ code: string }>((d) => (d.code = v)) : setStatus("A code is 1 to 8 digits, * or #."))} />
          <Hint>OK with the right code: solved (the panel closes). A wrong code: failed (it clears and stays). CANCEL or B: cancelled.</Hint>
        </Section>
      );
    }
    return null;
  };

  return (
    <div className="h-full flex flex-col">
      <div className="flex items-center gap-1 px-2 h-10 border-b border-zinc-800 bg-zinc-900 shrink-0">
        <button className={`btn ${dirty ? "btn-on" : ""}`} disabled={!dirty || busy} onClick={save} title="Save (Ctrl+S)"><Save size={14} /> Save</button>
        <span className="w-2" />
        {TABS.map((t) => (
          <button key={t.k} role="tab" aria-selected={tab === t.k} className={`btn ${tab === t.k ? "btn-on" : ""}`} onClick={() => { setTab(t.k); setStatus(""); }}>
            <t.icon size={14} /> {t.label} <span className="text-[10px] opacity-60">{t.k === "events" ? lib.events.length : Object.keys(lib[t.k]).length}</span>
          </button>
        ))}
        <span className="flex-1" />
        <span className="text-[11px] text-zinc-400 truncate" role="status">{status}</span>
      </div>
      <input ref={glb} type="file" accept=".glb" className="hidden" aria-label="glb file" onChange={(e) => {
        const f = e.target.files?.[0];
        e.target.value = "";
        if (f) uploadModel(f);
      }} />
      <input ref={upload} type="file" accept=".png,.jpg,.jpeg,.ogv" className="hidden" onChange={(e) => {
        const f = e.target.files?.[0];
        e.target.value = "";
        if (f) uploadScene(f);
      }} />
      <div className="flex-1 min-h-0 flex text-xs">
        {tab !== "events" && (
          <aside className="w-60 border-r border-zinc-800 bg-zinc-900 overflow-auto shrink-0 flex flex-col">
            {ids.map((id) => (
              <button key={id} className={`flex items-center gap-1.5 px-3 h-7 text-left shrink-0 ${id === cur ? "bg-cyan-900/70 text-white" : "hover:bg-zinc-800 text-zinc-300"}`} onClick={() => setAt({ ...at, [tab]: id })}>
                <info.icon size={12} className="text-zinc-500 shrink-0" /> <span className="truncate">{id}</span>
              </button>
            ))}
            <div className="flex items-center gap-1 p-2 border-t border-zinc-800 mt-auto">
              <input className="field !py-[3px]" aria-label={`New ${info.one} id`} placeholder={`new ${info.one} id`} value={newId} onChange={(e) => setNewId(e.target.value)} onKeyDown={(e) => e.key === "Enter" && add()} />
              <button className="btn" aria-label={`Add ${info.one}`} title={`Add a ${info.one}`} onClick={add}><Plus size={13} /></button>
            </div>
          </aside>
        )}
        <section className="flex-1 min-w-0 overflow-auto">
          <div className="max-w-2xl">
            <p className="px-3 py-2 text-[11px] leading-snug text-zinc-400 border-b border-zinc-800">{info.about}</p>
            {tab === "events" ? (
              <div className="p-2">
                <EventsEditor value={lib.events} refs={refsFor(lib, media, rooms)} onChange={(v) => setLib({ ...lib, events: v })} />
              </div>
            ) : (
              <>
                {form()}
                {cur && (
                  <div className="p-2 flex items-center gap-2">
                    <button className="btn btn-warn" disabled={uses.length > 0} onClick={remove} aria-label={`Delete ${info.one}`}><Trash2 size={12} /> Delete this {info.one}</button>
                    <span className="text-[11px] text-zinc-500">{uses.length ? `Used by ${[...new Set(uses)].join(", ")}: remove it there first.` : "Not used anywhere."} Its id can't be changed: rooms and events name it.</span>
                  </div>
                )}
              </>
            )}
          </div>
        </section>
      </div>
    </div>
  );
}
