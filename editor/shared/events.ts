// Events (D-152): what happens in a room, as data. WHEN a trigger, IF
// conditions, DO actions. The game's side is game/rooms/room_sim.gd (_trigger,
// _ok, _do); the tables here say which fields each kind has, for the checks
// and for the editor's forms, so a new kind is added in one place on each side.
import { arr, fail, ID_RE, obj, SpecError, text } from "./check.ts";

/** How a field is checked and edited. `ref` says what the editor offers for it. */
export interface Field {
  k: string;
  label: string;
  t: "id" | "name" | "int" | "num" | "text" | "long" | "bool" | "enum" | "file";
  /** An id that may be left empty ("any", "this room", "none"). */
  optional?: boolean;
  options?: { v: string; label: string }[];
  ref?: "item" | "door" | "mesh" | "prop" | "area" | "enemy" | "emitter" | "panel" | "cinematic" | "room" | "spawn" | "camera" | "var" | "timer" | "state" | "target" | "sound" | "music";
  def?: string | number | boolean;
  min?: number;
  max?: number;
  tip?: string;
}
export interface Kind { v: string; label: string; fields: Field[]; group?: string; tip?: string }

const OPS = ["==", "!=", "<", "<=", ">", ">="].map((v) => ({ v, label: v }));
const op: Field = { k: "op", label: "Compare", t: "enum", options: OPS, def: "==" };
const value = (def: number, label = "Value"): Field => ({ k: "value", label, t: "int", def, min: -99999, max: 99999 });
const what = (...kinds: string[]): Field => ({
  k: "what", label: "What", t: "enum", def: kinds[0],
  options: kinds.map((v) => ({ v, label: { door: "Door", mesh: "3D mesh", prop: "Static mesh", item: "Item" }[v] ?? v })),
});
const target: Field = { k: "id", label: "Which", t: "name", ref: "target" };
const room: Field = { k: "room", label: "In room", t: "id", optional: true, ref: "room", tip: "Empty = this room" };

export const TRIGGERS: Kind[] = [
  { v: "interact", label: "Player presses X at…", group: "Player", fields: [what("door", "mesh", "prop", "item"), target] },
  { v: "hit", label: "A blow or a shot lands on…", group: "Player", fields: [what("mesh", "prop"), target] },
  { v: "pickup", label: "Player takes an item", group: "Player", fields: [{ k: "item", label: "Item", t: "id", optional: true, ref: "item", tip: "An item type, or a placed item's id. Empty = any" }] },
  { v: "use", label: "Player uses an item (terminal)", group: "Player", fields: [{ k: "item", label: "Item", t: "id", optional: true, ref: "item", tip: "Empty = any" }] },
  { v: "enter_room", label: "Player comes into the room", group: "Places", fields: [{ ...room, tip: "Empty = this room (any room, for a Library event)" }] },
  { v: "leave_room", label: "Player leaves the room", group: "Places", fields: [{ ...room, tip: "Empty = this room (any room, for a Library event)" }] },
  { v: "enter_area", label: "Player walks into an area", group: "Places", fields: [{ k: "area", label: "Area", t: "id", ref: "area" }] },
  { v: "leave_area", label: "Player walks out of an area", group: "Places", fields: [{ k: "area", label: "Area", t: "id", ref: "area" }] },
  { v: "spawn_in_view", label: "Camera reveals an enemy spawn", group: "Enemies", fields: [{ k: "enemy", label: "Enemy", t: "id", ref: "enemy" }], tip: "On room entry or a camera cut, when the spawn position comes into frame. Works with switched-off spawns. Ignores walls." },
  { v: "enemy_sees", label: "An enemy sees the player", group: "Enemies", fields: [{ k: "enemy", label: "Enemy", t: "id", optional: true, ref: "enemy", tip: "Empty = any" }] },
  { v: "inspect_body", label: "Player presses X near a defeated enemy", group: "Enemies", fields: [{ k: "enemy", label: "Enemy", t: "id", ref: "enemy", tip: "Select one or more enemy spawns. Uses the body's final position." }] },
  { v: "enemy_dead", label: "An enemy dies", group: "Enemies", fields: [{ k: "enemy", label: "Enemy", t: "id", optional: true, ref: "enemy", tip: "Empty = any" }] },
  { v: "room_clear", label: "The last enemy in the room dies", group: "Enemies", fields: [] },
  { v: "panel_solved", label: "A panel is solved", group: "Results", fields: [{ k: "panel", label: "Panel", t: "id", ref: "panel" }] },
  { v: "panel_failed", label: "A wrong answer on a panel", group: "Results", fields: [{ k: "panel", label: "Panel", t: "id", ref: "panel" }], tip: "What it does happens once the panel is closed" },
  { v: "panel_cancelled", label: "Player leaves a panel", group: "Results", fields: [{ k: "panel", label: "Panel", t: "id", ref: "panel" }] },
  { v: "cinematic_end", label: "A cinematic ends", group: "Results", fields: [{ k: "cinematic", label: "Cinematic", t: "id", optional: true, ref: "cinematic", tip: "Empty = any" }] },
  { v: "timer", label: "A timer runs out", group: "State", fields: [{ k: "timer", label: "Timer", t: "id", ref: "timer" }] },
  { v: "var", label: "A variable changes", group: "State", fields: [{ k: "var", label: "Variable", t: "id", ref: "var" }] },
  { v: "hp_below", label: "Player's life falls below…", group: "State", fields: [{ k: "hp", label: "Life points", t: "int", def: 25, min: 1, max: 100 }] },
  { v: "death", label: "Player dies", group: "State", fields: [] },
  { v: "signal_lost", label: "Death fade reaches black", group: "State", fields: [], tip: "After the fall, before waking at a relay. Excludes training programs." },
  { v: "relay", label: "Player wakes in a new body", group: "State", fields: [], tip: "After a death: at the relay node last synced (D-288)" },
  { v: "start", label: "A new game starts", group: "State", fields: [] },
];

export const CONDITIONS: Kind[] = [
  { v: "has", label: "Player has an item", fields: [{ k: "item", label: "Item", t: "id", ref: "item" }, { k: "count", label: "How many", t: "int", def: 1, min: 1, max: 99 }], tip: "Armor: the player is wearing it" },
  { v: "equipped", label: "A weapon is in the player's hand", fields: [{ k: "item", label: "Item", t: "id", ref: "item" }] },
  { v: "var", label: "A variable is…", fields: [{ k: "var", label: "Variable", t: "id", ref: "var" }, op, value(1)], tip: "A variable never set is 0" },
  { v: "state", label: "A door or a mesh is in a state", fields: [what("door", "mesh"), { ...target }, { k: "state", label: "State", t: "id", ref: "state", def: "locked" }] },
  { v: "enemies", label: "Enemies alive in the room", fields: [op, value(0, "Number")] },
  { v: "visits", label: "Times the player has come into the room", fields: [op, value(1, "Number")], tip: "The visit under way counts" },
  { v: "hp", label: "Player's life is…", fields: [{ ...op, def: "<" }, value(25, "Life points")] },
  { v: "relays", label: "Bodies the player has lost", fields: [{ ...op, def: ">=" }, value(1, "Bodies")], tip: "Every death relays the mind to a new body: corruption builds with it (D-288)" },
];

const seconds = (def: number): Field => ({ k: "seconds", label: "Seconds", t: "num", def, min: 0.02, max: 3600 });
export const ACTIONS: Kind[] = [
  { v: "message", label: "Show a message", group: "Show", fields: [{ k: "text", label: "Text", t: "text" }, { k: "arg", label: "Names the item", t: "id", optional: true, ref: "item", tip: "Its name replaces %s in the text" }] },
  { v: "read", label: "Look at it and read", group: "Show", fields: [
    { k: "text", label: "What it shows", t: "long", tip: "_between underscores_ = written on it, in cyan" },
    { k: "note", label: "Keep it in NOTES", t: "bool", def: true },
    { k: "sender", label: "Tablet sender", t: "text", optional: true, max: 32 },
    { k: "subject", label: "Tablet subject", t: "text", optional: true, max: 48, tip: "Shown on the display and in Notes" },
    { k: "summary", label: "Tablet preview", t: "text", optional: true, max: 64 },
    { k: "preview", label: "Preview", t: "id", optional: true, tip: "Item or mesh ID, PNG name in assets/scenes without extension, or paper, sticky, card, clipboard, screen, diagram, map, plaque. Leave blank for the original object." },
  ], tip: "Show the subject of a clue beside its text" },
  { v: "fade_out", label: "Fade to black", group: "Show", fields: [], tip: "Freeze the room and fade to black for 0.4 seconds. The following actions start under black, then fade into view." },
  { v: "cinematic", label: "Play a cinematic", group: "Show", fields: [{ k: "cinematic", label: "Cinematic", t: "id", ref: "cinematic" }, { k: "default_only", label: "Only in original outfit", t: "bool", def: false }] },
  { v: "panel", label: "Open a panel", group: "Show", fields: [{ k: "panel", label: "Panel", t: "id", ref: "panel" }] },
  { v: "sound", label: "Play a sound", group: "Show", fields: [{ k: "file", label: "Sound", t: "file", ref: "sound" }] },
  { v: "music", label: "Change the music", group: "Show", fields: [
    { k: "track", label: "Track", t: "file", optional: true, ref: "music", tip: "Empty = back to the usual music" },
    { k: "cue", label: "Play once, then resume", t: "bool", def: false },
    { k: "relay_hold", label: "Signal Lost cue length (seconds)", t: "num", min: 0, max: 300, def: 0, tip: "For a one-shot cue started at Signal Lost. Time includes the cinematic. Zero uses the default relay timing." },
  ] },
  { v: "camera", label: "Hold the picture on a camera", group: "Show", fields: [{ k: "cam", label: "Camera", t: "id", optional: true, ref: "camera", tip: "Empty = let go. It also lets go when the player leaves the room" }] },
  { v: "backdrop", label: "Switch the room's paintings", group: "Show", fields: [{ k: "set", label: "Painting set", t: "id", optional: true, tip: "Its pictures are cam_<camera>_paint_<set>.png. Empty = the usual paintings" }] },
  { v: "ask", label: "Ask a question (YES / NO)", group: "Show", fields: [{ k: "text", label: "Question", t: "long", tip: "_between underscores_ = in cyan" }, { k: "no_var", label: "NO sets variable", t: "id", optional: true, ref: "var", tip: "Set to 1 when the player answers NO (empty = none)" }], tip: "YES goes on with this event's next actions; NO ends the event there. The thing it is about turns beside the question" },
  { v: "offer", label: "Offer an item", group: "Items", fields: [
    { k: "item", label: "Item", t: "id", ref: "item" },
    { k: "alternate", label: "Alternate armor folder", t: "id", optional: true, tip: "For armor, offer a second suit. Use a compatible character folder with full.gltf, e.g. noor_field. Empty keeps YES / NO." },
    { k: "third", label: "Third armor folder", t: "id", optional: true, tip: "Optional third suit, e.g. noor_third. Requires an alternate armor folder." }
  ], tip: "Declining ends the event. On an armor choice, Cancel leaves both in the locker." },
  { v: "give", label: "Give an item", group: "Items", fields: [{ k: "item", label: "Item", t: "id", ref: "item" }, { k: "count", label: "How many", t: "int", def: 1, min: 1, max: 99 }] },
  { v: "take", label: "Take an item away", group: "Items", fields: [{ k: "item", label: "Item", t: "id", ref: "item" }, { k: "count", label: "How many", t: "int", def: 1, min: 1, max: 99 }] },
  { v: "unlock", label: "Unlock a door", group: "World", fields: [{ k: "door", label: "Door", t: "id", ref: "door" }, room] },
  { v: "lock", label: "Lock a door", group: "World", fields: [{ k: "door", label: "Door", t: "id", ref: "door" }, room] },
  { v: "emitter_on", label: "Switch a particle emitter on", group: "World", fields: [{ k: "emitter", label: "Emitter", t: "id", ref: "emitter" }, room] },
  { v: "emitter_off", label: "Switch a particle emitter off", group: "World", fields: [{ k: "emitter", label: "Emitter", t: "id", ref: "emitter" }, room], tip: "The particles in the air finish their lives" },
  { v: "state", label: "Put a mesh in a state", group: "World", fields: [{ k: "mesh", label: "Mesh", t: "id", ref: "mesh" }, { k: "state", label: "State", t: "id", ref: "state" }, room] },
  { v: "spawn", label: "Switch an enemy spawn on", group: "World", fields: [{ k: "enemy", label: "Enemy", t: "id", ref: "enemy" }] },
  { v: "wake", label: "Wake an enemy lying in wait", group: "World", fields: [{ k: "enemy", label: "Enemy", t: "id", ref: "enemy", tip: "One whose spawn starts lying down: it gets up and hunts" }, { k: "rise_skip", label: "Skip rise (%)", t: "int", min: 0, max: 99, def: 0, tip: "For zombies after a cinematic. Zero plays the full rise." }] },
  { v: "remove", label: "Switch an enemy spawn off", group: "World", fields: [{ k: "enemy", label: "Enemy", t: "id", ref: "enemy" }] },
  { v: "move", label: "Move the player to a room", group: "Player", fields: [{ k: "room", label: "Room", t: "id", ref: "room" }, { k: "spawn", label: "Spawn", t: "id", ref: "spawn" }] },
  { v: "heal", label: "Give the player life", group: "Player", fields: [value(25, "Life points")] },
  { v: "place_player", label: "Position the player in this room", group: "Player", fields: [{ k: "spawn", label: "Position and facing", t: "id", ref: "spawn" }], tip: "Place the player at a local spawn without reloading the room. Use after a cinematic or under a fade." },
  { v: "turn_away", label: "Turn the player's back to it", group: "Player", fields: [], tip: "The player faces away from what the event is about: the thing used (D-339)" },
  { v: "hurt", label: "Take life from the player", group: "Player", fields: [value(10, "Life points")] },
  { v: "sync", label: "Sync with a relay node (save)", group: "Player", fields: [{ k: "spawn", label: "Wake at spawn", t: "id", ref: "spawn" }], tip: "From now on a new body wakes at this spawn of this room, and the game is saved (D-288). Not in a training program" },
  { v: "programs", label: "Open the training programs", group: "Player", fields: [], tip: "The neural training's menu (D-257): the Library's programs, then Quit simulation. A program moves the player into its room with only what it gives; dying there shows the menu again, and Quit brings the player back where they were, as they were" },
  { v: "costume", label: "Change armored outfit", group: "Player", fields: [{ k: "body", label: "Character folder", t: "id", optional: true, tip: "Six compatible parts in assets/models/characters, e.g. kunoichi_blue. Empty restores the original suit." }] },
  { v: "control", label: "Take or give back the pad", group: "Player", fields: [{ k: "on", label: "Player can move", t: "bool", def: false }], tip: "Give it back with a timer or after a wait, or the player is stuck" },
  { v: "set", label: "Set a variable", group: "Flow", fields: [{ k: "var", label: "Variable", t: "id", ref: "var" }, value(1)] },
  { v: "add", label: "Add to a variable", group: "Flow", fields: [{ k: "var", label: "Variable", t: "id", ref: "var" }, value(1, "Add")] },
  { v: "timer", label: "Start a timer", group: "Flow", fields: [{ k: "timer", label: "Timer", t: "id", ref: "timer" }, seconds(5)] },
  { v: "wait", label: "Wait", group: "Flow", fields: [seconds(1)], tip: "The room goes on; what follows happens after it" },
  { v: "stop", label: "Stop: nothing else happens", group: "Flow", fields: [], tip: "No later event answers, and the usual thing (going through the door, picking the item up) does not happen" },
  { v: "end", label: "End the game", group: "Flow", fields: [] },
];

export interface Trigger { on: string; [k: string]: unknown }
export interface Condition { is: string; not?: boolean; [k: string]: unknown }
export interface Action { do: string; [k: string]: unknown }
export interface GameEvent { name?: string; when: Trigger; if?: Condition[]; do: Action[]; once?: boolean }

export const kindOf = (table: Kind[], v: string) => table.find((k) => k.v === v);

/** Fields of a trigger or an action that may name several things (D-203): a list
 *  instead of one name. A trigger with a list goes off for any of them; an action
 *  is done to each, in order. Conditions name one thing. */
const MANY_REFS: ReadonlySet<string> = new Set(["item", "door", "mesh", "prop", "area", "enemy", "emitter", "panel", "cinematic", "timer", "target"]);
export const many = (f: Field, key: "on" | "is" | "do"): boolean => key !== "is" && !!f.ref && MANY_REFS.has(f.ref);
/** A field's value as a list of names (one name is a list of one). */
export const namesIn = (v: unknown): string[] => (Array.isArray(v) ? v.map(String) : v === undefined || v === "" ? [] : [String(v)]);

const FILE_RE = /^[A-Za-z0-9_\-/]{1,80}\.(wav|ogg|mp3)$/;

function field(f: Field, v: unknown, path: string): unknown {
  if (v === undefined || v === null) {
    if (f.def !== undefined) return f.def;
    if (f.optional) return "";
    return fail(path, "is missing");
  }
  switch (f.t) {
    case "id":
      if (typeof v !== "string" || !(ID_RE.test(v) || (f.optional && v === ""))) fail(path, "expected a name: small letters, digits and _");
      return v;
    case "name":
      if (typeof v !== "string" || v.length === 0 || v.length > 64) fail(path, "expected a name");
      return v;
    case "file":
      if (typeof v !== "string" || !((f.optional && v === "") || (FILE_RE.test(v) && !v.includes("..")))) fail(path, "expected a sound file's path");
      return v;
    case "int":
    case "num": {
      if (typeof v !== "number" || !Number.isFinite(v) || v < (f.min ?? -1e6) || v > (f.max ?? 1e6)) fail(path, `expected a number in ${f.min ?? -1e6}..${f.max ?? 1e6}`);
      return f.t === "int" ? Math.round(v) : v;
    }
    case "text": return text(v, path, f.max ?? 300);
    case "long": return text(v, path, 2000);
    case "bool":
      if (typeof v !== "boolean") fail(path, "expected true or false");
      return v;
    case "enum":
      if (typeof v !== "string" || !f.options!.some((o) => o.v === v)) fail(path, `expected one of ${f.options!.map((o) => o.v).join(", ")}`);
      return v;
  }
}

/** One trigger, condition or action, checked against its kind's fields; keys in a fixed order. */
function entry<T>(table: Kind[], key: "on" | "is" | "do", raw: unknown, path: string): T {
  const o = obj(raw, path);
  const kind = kindOf(table, String(o[key]));
  if (!kind) return fail(`${path}.${key}`, `expected one of ${table.map((k) => k.v).join(", ")}`);
  const out: Record<string, unknown> = { [key]: kind.v };
  for (const f of kind.fields) {
    const v = o[f.k];
    if (f.k === "rise_skip" && v == null) continue;
    if ((f.k === "default_only" || f.k === "cue") && (v == null || v === false)) continue;
    if (f.k === "relay_hold" && (v == null || v === 0)) continue;
    if (["preview", "alternate", "third", "sender", "subject", "summary"].includes(f.k) && (v == null || v === "")) continue;
    if (many(f, key) && Array.isArray(v)) {
      if (v.length > 32) fail(`${path}.${f.k}`, "at most 32 names");
      const list = [...new Set(v.map((x, i) => field({ ...f, optional: false }, x, `${path}.${f.k}[${i}]`) as string))];
      out[f.k] = list.length === 0 ? field(f, undefined, `${path}.${f.k}`) : list.length === 1 ? list[0] : list;
    } else out[f.k] = field(f, v, `${path}.${f.k}`);
  }
  if (key === "is" && o.not === true) out.not = true;
  return out as T;
}

export function sanitizeEvent(raw: unknown, path: string): GameEvent {
  const e = obj(raw, path);
  const out: GameEvent = { when: { on: "" }, do: [] };
  if (typeof e.name === "string" && e.name !== "") out.name = text(e.name, `${path}.name`, 80);
  out.when = entry<Trigger>(TRIGGERS, "on", e.when, `${path}.when`);
  const conds = arr(e.if, `${path}.if`).map((c, i) => entry<Condition>(CONDITIONS, "is", c, `${path}.if[${i}]`));
  if (conds.length) out.if = conds;
  out.do = arr(e.do, `${path}.do`).map((a, i) => entry<Action>(ACTIONS, "do", a, `${path}.do[${i}]`));
  if (e.once === true) out.once = true;
  // key order: name, when, if, do, once
  return { ...(out.name ? { name: out.name } : {}), when: out.when, ...(out.if ? { if: out.if } : {}), do: out.do, ...(out.once ? { once: true } : {}) };
}

export function sanitizeEvents(raw: unknown, path: string): GameEvent[] {
  const list = arr(raw, path);
  if (list.length > 400) throw new SpecError(`${path}: at most 400 events`);
  return list.map((e, i) => sanitizeEvent(e, `${path}[${i}]`));
}

/** A new trigger, condition or action of a kind, with its fields' starting values. */
export function fresh<T>(table: Kind[], key: "on" | "is" | "do", v: string, guess: (f: Field) => unknown = () => undefined): T {
  const kind = kindOf(table, v)!;
  const out: Record<string, unknown> = { [key]: v };
  for (const f of kind.fields) out[f.k] = guess(f) ?? f.def ?? (f.t === "bool" ? false : f.t === "int" || f.t === "num" ? 0 : "");
  return out as T;
}

/** An event in plain words, for lists: "WHEN the player presses X at door gate IF … DO …". */
export function describe(e: GameEvent): string {
  const part = (table: Kind[], key: string, o: Record<string, unknown>) => {
    const kind = kindOf(table, String(o[key]));
    if (!kind) return String(o[key]);
    const vals = kind.fields.map((f) => o[f.k]).filter((v) => v !== "" && v !== undefined && typeof v !== "boolean").map((v) => (Array.isArray(v) ? v.join(key === "on" ? " or " : " and ") : v)).map((v) => (typeof v === "string" && v.length > 24 ? `${v.slice(0, 24)}…` : String(v)));
    return `${kind.label.replace(/…$/, "")}${vals.length ? ` ${vals.join(" ")}` : ""}`;
  };
  const conds = (e.if ?? []).map((c) => (c.not ? "not " : "") + part(CONDITIONS, "is", c));
  return `${part(TRIGGERS, "on", e.when)}${conds.length ? ` · if ${conds.join(" and ")}` : ""} → ${e.do.map((a) => part(ACTIONS, "do", a)).join(", ") || "nothing"}`;
}

type RefKind = NonNullable<Field["ref"]>;
const rows = (e: GameEvent): [Kind[], "on" | "is" | "do", Record<string, unknown>][] =>
  [[TRIGGERS, "on", e.when], ...(e.if ?? []).map((c) => [CONDITIONS, "is", c] as [Kind[], "is", Record<string, unknown>]), ...e.do.map((a) => [ACTIONS, "do", a] as [Kind[], "do", Record<string, unknown>])];

/** Whether a row's field names the thing `id` of `kind` (a door, a mesh, a prop, a placed item, an area…). */
function names(f: Field, row: Record<string, unknown>, kind: RefKind, id: string): boolean {
  if (!namesIn(row[f.k]).includes(id)) return false;
  if (f.ref === "target") return row.what === kind;
  if (f.ref === "state") return false;
  // An action on another room's door or mesh is not about this room's.
  if ((kind === "door" || kind === "mesh" || kind === "emitter") && typeof row.room === "string" && row.room !== "") return false;
  return f.ref === kind;
}

/** Whether an event is about a thing: its trigger, a condition or an action names it. */
export function isAbout(e: GameEvent, kind: RefKind, id: string): boolean {
  return rows(e).some(([table, key, row]) => (kindOf(table, String(row[key]))?.fields ?? []).some((f) => names(f, row, kind, id)));
}

/** The events with every mention of a thing renamed (its id changed in the editor). */
export function renameInEvents(events: GameEvent[], kind: RefKind, from: string, to: string): GameEvent[] {
  const out: GameEvent[] = structuredClone(events);
  for (const e of out) {
    for (const [table, key, row] of rows(e)) {
      for (const f of kindOf(table, String(row[key]))?.fields ?? []) if (names(f, row, kind, from)) {
          const list = [...new Set(namesIn(row[f.k]).map((x) => (x === from ? to : x)))];
          row[f.k] = Array.isArray(row[f.k]) && list.length > 1 ? list : list[0];
        }
    }
  }
  return out;
}
