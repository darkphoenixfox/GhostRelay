// The Library (D-152): everything the rooms place, defined once for the whole
// game in assets/library.json. The game's side is game/rooms/library.gd.
import { bool, fail, ID_RE, int, num, obj, oneOf, opt, text, vec, type Vec2 } from "./check.ts";
import { sanitizeEvents, type GameEvent } from "./events.ts";

export const ITEM_TYPES = [
  { v: "ranged", label: "Ranged weapon", where: "the handgun slot" },
  { v: "melee", label: "Melee weapon", where: "the melee slot" },
  { v: "armor", label: "Armor", where: "worn, never carried" },
  { v: "single_use", label: "Single use", where: "the belt" },
  { v: "key", label: "Key", where: "the belt" },
  { v: "ammo", label: "Ammo", where: "the player's spare rounds" },
  { v: "document", label: "Document", where: "NOTES" },
] as const;
export type ItemType = (typeof ITEM_TYPES)[number]["v"];

export interface ItemDef {
  type: ItemType;
  name: string;         // a translation key, or the name itself
  desc?: string;
  found?: string;       // the pickup window's own line for it
  model?: string;       // assets/models/….glb
  picture?: string;     // a .png or .jpg in assets/scenes: shown in its window when it has no model (D-156)
  lay?: boolean;        // its model lies on its side in a room
  size?: number;        // belt units, 1 or 2
  stack?: number;       // most per stack
  heal?: number;        // single use: life points it gives back
  rounds?: number;      // ranged: its magazine; ammo: rounds a pickup gives
  damage?: number;      // ranged, melee: life a hit takes
  text?: string;        // document: what it says
}

/** How a mesh looks in a state: as it is, its glass gone dark, hidden, or as another mesh type's model. */
export const LOOKS = ["same", "dark_glass", "hidden"];
export interface MeshState { id: string; look?: string; anim?: string; loop?: boolean }
export interface MeshDef {
  name: string;
  desc?: string;
  model: string;
  block?: Vec2;         // the floor it stands on and blocks: wide, deep (m)
  lay?: boolean;
  states?: MeshState[]; // the first is how it starts
}

export const ENEMY_BASES = [{ v: "zombie", label: "Cyber zombie" }] as const;
export interface EnemyDef {
  base: string;         // its body and behaviour (code)
  name: string;
  hp?: number;          // blows to drop it
  damage?: number;      // life one of its blows takes
  getups?: number;      // times it gets back up
  ground_hp?: number;   // leg sweeps on the floor that finish it
  speed?: number;       // times its walk's own pace
  eager?: number;       // 0 to 1: the chance a swipe comes at once, with no hesitation (D-158)
  delay?: number;       // s: the most it hesitates before reacting, setting off or swiping (D-157)
}

export const CINEMATIC_KINDS = [
  { v: "scroll", label: "Scrolling picture" },
  { v: "still", label: "Still picture" },
  { v: "video", label: "Video" },
] as const;
export interface CinematicDef {
  kind: "scroll" | "still" | "video";
  file: string;         // in assets/scenes
  seconds?: number;
  x?: number; y?: number; w?: number;   // a still's or video's middle and width, as shares of the screen
  back?: number;        // how dark the room behind is
  loop?: boolean;
  skip?: boolean;
  sound?: string;       // in assets/sfx
}

export const PANEL_TYPES = [{ v: "keypad", label: "Keypad (a code)" }] as const;
export interface PanelDef { type: "keypad"; code: string }

export interface Library {
  items: Record<string, ItemDef>;
  meshes: Record<string, MeshDef>;
  enemies: Record<string, EnemyDef>;
  cinematics: Record<string, CinematicDef>;
  panels: Record<string, PanelDef>;
  events: GameEvent[];
}

export const emptyLibrary = (): Library => ({ items: {}, meshes: {}, enemies: {}, cinematics: {}, panels: {}, events: [] });

const MODEL_RE = /^assets\/models\/[A-Za-z0-9_\-/]+\.glb$/;
export const SCENE_RE = /^[a-z0-9_]{1,40}\.(png|jpg|jpeg|ogv)$/;
const SOUND_RE = /^[A-Za-z0-9_\-/]{1,80}\.(wav|ogg|mp3)$/;

function model(v: unknown, path: string): string {
  if (typeof v !== "string" || !MODEL_RE.test(v) || v.includes("..")) fail(path, "expected a .glb under assets/models");
  return v as string;
}

export function sanitizePanel(raw: unknown, path: string): PanelDef {
  const p = obj(raw, path);
  oneOf(p.type ?? "keypad", `${path}.type`, PANEL_TYPES.map((t) => t.v));
  if (typeof p.code !== "string" || !/^[0-9*#]{1,8}$/.test(p.code)) fail(`${path}.code`, "expected 1 to 8 keypad characters (digits, * and #)");
  return { type: "keypad", code: p.code as string };
}

function section<T>(raw: unknown, path: string, each: (v: Record<string, unknown>, path: string) => T): Record<string, T> {
  const out: Record<string, T> = {};
  if (raw === undefined) return out;
  const src = obj(raw, path);
  if (Object.keys(src).length > 500) fail(path, "at most 500 entries");
  for (const [id, v] of Object.entries(src)) {
    if (!ID_RE.test(id)) fail(`${path}.${id}`, "an id is small letters, digits and _");
    out[id] = each(obj(v, `${path}.${id}`), `${path}.${id}`);
  }
  return out;
}

export function sanitizeLibrary(raw: unknown): Library {
  const l = obj(raw, "library");
  const out = emptyLibrary();
  out.items = section(l.items, "items", (v, p) => {
    const o: ItemDef = { type: oneOf(v.type, `${p}.type`, ITEM_TYPES.map((t) => t.v)), name: text(v.name ?? "", `${p}.name`, 80) };
    opt(o, v, "desc", (x) => text(x, `${p}.desc`, 300));
    opt(o, v, "found", (x) => text(x, `${p}.found`, 200));
    opt(o, v, "model", (x) => model(x, `${p}.model`));
    opt(o, v, "picture", (x) => {
      if (typeof x !== "string" || !SCENE_RE.test(x) || x.endsWith(".ogv")) fail(`${p}.picture`, "expected a .png or .jpg in assets/scenes");
      return x as string;
    });
    opt(o, v, "lay", bool(`${p}.lay`));
    opt(o, v, "size", (x) => int(x, `${p}.size`, 1, 2));
    opt(o, v, "stack", (x) => int(x, `${p}.stack`, 1, 99));
    opt(o, v, "heal", (x) => int(x, `${p}.heal`, 0, 100));
    opt(o, v, "rounds", (x) => int(x, `${p}.rounds`, 0, 999));
    opt(o, v, "damage", (x) => int(x, `${p}.damage`, 0, 999));
    opt(o, v, "text", (x) => text(x, `${p}.text`, 4000));
    for (const k of ["desc", "found", "text"] as const) if (o[k] === "") delete o[k];
    if (o.lay === false) delete o.lay;
    return o;
  });
  out.meshes = section(l.meshes, "meshes", (v, p) => {
    const o: MeshDef = { name: text(v.name ?? "", `${p}.name`, 80), model: "" };
    opt(o, v, "desc", (x) => text(x, `${p}.desc`, 300));
    o.model = model(v.model, `${p}.model`);
    opt(o, v, "block", (x) => vec(x, 2, `${p}.block`, 0.05, 50));
    opt(o, v, "lay", bool(`${p}.lay`));
    if (v.states !== undefined) {
      if (!Array.isArray(v.states) || v.states.length > 16) fail(`${p}.states`, "expected up to 16 states");
      const states = (v.states as unknown[]).map((s, i) => {
        const st = obj(s, `${p}.states[${i}]`);
        const q: MeshState = { id: text(st.id, `${p}.states[${i}].id`, 32) };
        if (!ID_RE.test(q.id)) fail(`${p}.states[${i}].id`, "a state's name is small letters, digits and _");
        if (st.look !== undefined && st.look !== "same") {
          q.look = text(st.look, `${p}.states[${i}].look`, 32);
          if (!LOOKS.includes(q.look) && !ID_RE.test(q.look)) fail(`${p}.states[${i}].look`, "expected a look or a mesh type");
        }
        if (typeof st.anim === "string" && st.anim !== "") q.anim = text(st.anim, `${p}.states[${i}].anim`, 80);
        if (st.loop === true && q.anim) q.loop = true;
        return q;
      });
      if (new Set(states.map((s) => s.id)).size !== states.length) fail(`${p}.states`, "two states share a name");
      if (states.length) o.states = states;
    }
    if (o.desc === "") delete o.desc;
    if (o.lay === false) delete o.lay;
    return o;
  });
  out.enemies = section(l.enemies, "enemies", (v, p) => {
    const o: EnemyDef = { base: oneOf(v.base ?? "zombie", `${p}.base`, ENEMY_BASES.map((b) => b.v)), name: text(v.name ?? "", `${p}.name`, 80) };
    opt(o, v, "hp", (x) => int(x, `${p}.hp`, 1, 999));
    opt(o, v, "damage", (x) => int(x, `${p}.damage`, 0, 100));
    opt(o, v, "getups", (x) => int(x, `${p}.getups`, 0, 20));
    opt(o, v, "ground_hp", (x) => int(x, `${p}.ground_hp`, 1, 99));
    opt(o, v, "speed", (x) => num(x, `${p}.speed`, 0.1, 4));
    opt(o, v, "delay", (x) => num(x, `${p}.delay`, 0, 10));
    opt(o, v, "eager", (x) => num(x, `${p}.eager`, 0, 1));
    return o;
  });
  out.cinematics = section(l.cinematics, "cinematics", (v, p) => {
    const o: CinematicDef = { kind: oneOf(v.kind ?? "scroll", `${p}.kind`, CINEMATIC_KINDS.map((k) => k.v)), file: "" };
    if (typeof v.file !== "string" || !SCENE_RE.test(v.file)) fail(`${p}.file`, "expected a .png, .jpg or .ogv in assets/scenes");
    o.file = v.file as string;
    if ((o.kind === "video") !== o.file.endsWith(".ogv")) fail(`${p}.file`, o.kind === "video" ? "a video is an .ogv file" : "a picture is a .png or .jpg file");
    opt(o, v, "seconds", (x) => num(x, `${p}.seconds`, 0.1, 3600));
    for (const k of ["x", "y"] as const) opt(o, v, k, (x) => num(x, `${p}.${k}`, 0, 1));
    opt(o, v, "w", (x) => num(x, `${p}.w`, 0.05, 1));
    opt(o, v, "back", (x) => num(x, `${p}.back`, 0, 1));
    opt(o, v, "loop", bool(`${p}.loop`));
    opt(o, v, "skip", bool(`${p}.skip`));
    opt(o, v, "sound", (x) => {
      if (typeof x !== "string" || (x !== "" && (!SOUND_RE.test(x) || x.includes("..")))) fail(`${p}.sound`, "expected a sound file under assets/sfx");
      return x;
    });
    if (o.sound === "") delete o.sound;
    if (o.loop === false) delete o.loop;
    return o;
  });
  out.panels = section(l.panels, "panels", (v, p) => sanitizePanel(v, p));
  out.events = sanitizeEvents(l.events, "events");
  return out;
}
