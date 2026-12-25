// The Library (D-152): everything the rooms place, defined once for the whole
// game in assets/library.json. The game's side is game/rooms/library.gd.
import { arr, bool, fail, ID_RE, int, num, obj, oneOf, opt, text, vec, type Vec2, type Vec3 } from "./check.ts";
import { sanitizeEvents, type GameEvent } from "./events.ts";

export const ITEM_TYPES = [
  { v: "ranged", label: "Ranged weapon", where: "its weapon slot" },
  { v: "melee", label: "Melee weapon", where: "the melee slot" },
  { v: "armor", label: "Armor", where: "worn, never carried" },
  { v: "single_use", label: "Single use", where: "the belt" },
  { v: "key", label: "Key", where: "belt" },
  { v: "ammo", label: "Ammo", where: "the player's spare rounds" },
  { v: "document", label: "Document", where: "NOTES" },
] as const;
export type ItemType = (typeof ITEM_TYPES)[number]["v"];

/** How a model is shown in one of the game's windows (D-196), on top of the
 *  automatic fit: turned about the vertical (turn), tipped toward the viewer
 *  (tilt), rolled (roll), in degrees; zoomed; and whether a flat thing lying
 *  down is stood up ("auto": when it is flat, "stand": always, "keep": never). */
export interface ShowSet { turn?: number; tilt?: number; roll?: number; zoom?: number; flat?: "auto" | "stand" | "keep" }
/** Where a model is shown: the pickup, examine and read window, and the inventory's icon (items only). */
export interface Show { dialog?: ShowSet; inventory?: ShowSet }
export const SHOW_WHERE = ["dialog", "inventory"] as const;

function sanitizeShow(x: unknown, p: string): Show | undefined {
  const v = obj(x, p);
  const out: Show = {};
  for (const w of SHOW_WHERE) {
    if (v[w] === undefined) continue;
    const q = obj(v[w], `${p}.${w}`);
    const o: ShowSet = {};
    for (const k of ["turn", "tilt", "roll"] as const) opt(o, q, k, (y) => num(y, `${p}.${w}.${k}`, -360, 360));
    opt(o, q, "zoom", (y) => num(y, `${p}.${w}.zoom`, 0.2, 5));
    opt(o, q, "flat", (y) => oneOf(y, `${p}.${w}.flat`, ["auto", "stand", "keep"] as const));
    for (const k of ["turn", "tilt", "roll"] as const) if (o[k] === 0) delete o[k];
    if (o.zoom === 1) delete o.zoom;
    if (o.flat === "auto") delete o.flat;
    if (Object.keys(o).length) out[w] = o;
  }
  return Object.keys(out).length ? out : undefined;
}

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
  ammo_family?: "slug"; // absent = handgun magazine
  rounds?: number;      // ranged: its magazine; ammo: rounds a pickup gives
  damage?: number;      // ranged, melee: life a hit takes
  text?: string;        // document: what it says
  show?: Show;          // how its model is shown in windows (D-196)
}

/** How a mesh looks in a state: as it is, its glass gone dark, hidden, or as another mesh type's model. */
export const LOOKS = ["same", "dark_glass", "hidden"];
export interface MeshState { id: string; passable?: boolean; look?: string; anim?: string; loop?: boolean }
export interface MeshDef {
  impact_sound?: "office_chair" | "plastic_chair" | "range_target" | "flesh";
  ragdoll?: boolean;
  name: string;
  desc?: string;
  model: string;
  block?: Vec2;         // the floor it stands on and blocks: wide, deep (m)
  tint?: Vec3;          // its model's colour times this (D-323), to sit with the paintings
  blocks?: Vec2[][];    // more floor it blocks (D-322): outlines [x, z] in metres at yaw 0, e.g. a door swung open
  lay?: boolean;
  states?: MeshState[]; // the first is how it starts
  show?: Show;          // how its model is shown when looked at (D-196)
}

export const ENEMY_BASES = [{ v: "zombie", label: "Cyber zombie" }, { v: "ninja", label: "Termininja" }, { v: "tenant", label: "Tenant (her own body, D-289)" }, { v: "boxer", label: "Axel (Boxer)" }, { v: "capoeira", label: "Luzia (Capoeira)" }, { v: "containment_officer", label: "Containment Officer" }, { v: "alter_ego", label: "AlterEgo (her body in blue, her moves, D-325)" }] as const;
/** Each base's awareness when its type doesn't set its own: the same as AWARE in game/rooms/zombie.gd (D-301). */
export const ENEMY_AWARE: Record<string, { sight: number; view: number; hear: number }> = {
  zombie: { sight: 7, view: 110, hear: 3 },
  ninja: { sight: 12, view: 150, hear: 5 },
  tenant: { sight: 9, view: 130, hear: 4 },
  boxer: { sight: 10, view: 140, hear: 5 },
  capoeira: { sight: 10, view: 140, hear: 5 },
  containment_officer: { sight: 10, view: 140, hear: 5 },
  alter_ego: { sight: 10, view: 140, hear: 5 },
};
export interface EnemyDef {
  base: string;         // its body and behaviour (code)
  name: string;
  hp?: number;          // blows to drop it
  damage?: number;      // life one of its blows takes
  getups?: number;      // times it gets back up
  ground_hp?: number;   // 1 makes a grounded hit fatal. Higher legacy values trigger recovery.
  speed?: number;       // times its walk's own pace
  voice?: number;       // its sounds' speed and pitch, times its base's (D-335)
  tempo?: number;       // times the player's pace it lives at, everything: walk, moves, dodges (D-333)
  wake_kick?: boolean;
  evade?: number;       // 0 to 1, her body's: the chance it dodges the player's first blow (D-325, D-333)
  body?: string;        // her body's: its model folder under models/characters, its own colours (D-333)
  shadow?: Vec3;        // her body's: its shadow step's afterimage colour, 0 to 1 (D-333)
  eager?: number;       // 0 to 1: the chance a swipe comes at once, with no hesitation (D-158; 0.4 unless set, D-210)
  alert_pause?: number; // seconds spent turning or calling out on first alert
  delay?: number;       // s: the most it hesitates before reacting, setting off or swiping (D-157)
  sight?: number;       // m: how far it sees the player before it is aggroed (D-301)
  view?: number;        // degrees across: its field of view, round the way it faces (D-301)
  hear?: number;        // m: it hears the player running this close, walking half as close, whichever way it faces (D-301)
  look?: "hologram" | "greywire"; // a neural training hologram (D-257): blue light, no blood; Greywire (D-289): veined, flickering; absent = as built
}
export const ENEMY_LOOKS = [{ v: "", label: "As built" }, { v: "hologram", label: "Training hologram" }, { v: "greywire", label: "Greywire (corrupted)" }] as const;

/** A neural training program (D-257), offered by the action "programs" in the
 *  Library's order: the player goes to `room` at `spawn` with nothing, and the
 *  room holds these enemies and items instead of its own. */
export interface ProgramEnemy { kind: string; pos: [number, number]; yaw?: number }
export interface ProgramItem { kind: string; pos: [number, number, number]; yaw?: number }
/** `music`: a file in assets/music played in the program's fights instead of the combat themes (D-281).
 *  `after`: another program's id; this one is offered only once that one has been beaten (its first wave cleared, D-347). */
export interface ProgramDef { name: string; room: string; spawn: string; enemies: ProgramEnemy[]; items: ProgramItem[]; choose_enemy?: boolean; music?: string; after?: string }

export const CINEMATIC_KINDS = [
  { v: "scroll", label: "Scrolling picture" },
  { v: "still", label: "Still picture" },
  { v: "video", label: "Video" },
  { v: "comic", label: "Comic page" },
] as const;
export const COMIC_FROM = ["left", "right", "top", "bottom"] as const;
/** A comic page's panel (D-227): a video or a picture in assets/scenes, placed
 *  on the screen as shares of it, coming in from one side. */
export interface ComicPanel {
  file: string;
  seconds: number;                       // how long it plays before the next comes
  rect: [number, number, number, number]; // x, y, width, height: the box its whole picture fits in, centred
  tilt?: number;                         // degrees
  from?: (typeof COMIC_FROM)[number];
  view?: [number, number, number];        // a picture cut to part of it (D-229): its point at the panel's middle, x and y as shares, and the share of its width shown
  view_to?: [number, number, number];     // where that view has moved by the end of its seconds: a pan, a zoom or both
  page?: boolean;                         // it starts a new page: the earlier panels leave
  after?: number;                         // seconds it stays, inked, before the next comes (D-249)
  at?: number;                            // seconds from the start it comes, at the video's own time (D-327)
  ink_still?: string;                     // a video's: the picture that turns to ink in place of its last frame (D-327)
  ink_over?: string;                      // a picture (with transparency) laid over the panel as it inks, never inked: words that must read (D-327)
}
export interface CinematicDef {
  kind: "scroll" | "still" | "video" | "comic";
  file: string;         // in assets/scenes ("" for a comic page)
  panels?: ComicPanel[];   // a comic page's, in the order they come
  hold?: number;        // a comic page: seconds the whole page stays after the last
  ink?: boolean;        // a comic page (D-228): false keeps each panel's last frame in colour instead of turning it to ink
  seconds?: number;
  x?: number; y?: number; w?: number;   // a still's or video's middle and width, as shares of the screen
  back?: number;        // how dark the room behind is
  line?: string;        // a comic page: a line said first over the dimmed room; X starts the page (D-327)
  loop?: boolean;
  skip?: boolean;
  sound?: string;       // in assets/sfx
  then?: string;        // D-226, a scroll only: after the pan up it blurs out, changes to this picture, sharpens and pans down
  blur?: number;        // seconds each way of that blur
  down?: number;        // seconds of the pan down
}

/** A particle preset (D-202): how an emitter's particles look and move.
 *  sprite: the soft texture each particle is drawn with; blend "mix" for smoke and
 *  gas, "add" for fire (it glows). amount: particles alive at once; lifetime (s);
 *  speed (m/s) out along the surface's normal, spread (degrees) about it; rise
 *  (m/s², + up, − sinks); drag slows them; size [start, end] (m); colors: 2 to 4
 *  RGBA stops over a particle's life (alpha 0 at the start fades it in); turn
 *  (degrees/s, at most) spins them; area (m): the disc they leave from;
 *  light: a flickering light of that strength and colour (fire); with: another
 *  preset that comes out of the same spot (fire's smoke).
 *  burst [min, max]: instead of a steady stream, groups of that many at once,
 *  gap [min, max] seconds apart (sparks, D-205); amount is then unused and a
 *  light flashes with each burst. soft (m): how far from a surface a particle
 *  fades into it (0.35 unless set; sparks, which are born on it, almost 0). */
export const SPRITES = [{ v: "smoke", label: "Smoke (soft puffs)" }, { v: "flame", label: "Flame (licks)" }, { v: "spark", label: "Spark (a hot dot)" }] as const;
export interface ParticleDef {
  name: string;
  sprite: "smoke" | "flame" | "spark";
  blend?: "mix" | "add";
  amount: number;
  lifetime: number;
  speed?: number;
  spread?: number;
  rise?: number;
  drag?: number;
  size: [number, number];
  colors: [number, number, number, number][];
  turn?: number;
  area?: number;
  light?: number;
  light_color?: [number, number, number];
  with?: string;
  burst?: [number, number];
  gap?: [number, number];
  soft?: number;
}
/** The presets a new Library starts with, and that the editor can put back (D-202). */
export const PARTICLE_PRESETS: Record<string, ParticleDef> = {
  smoke: { name: "Smoke", sprite: "smoke", amount: 40, lifetime: 6, speed: 0.25, spread: 14, rise: 0.12, drag: 0.35, size: [0.3, 1.7],
    colors: [[0.45, 0.45, 0.47, 0], [0.5, 0.5, 0.52, 0.5], [0.58, 0.58, 0.6, 0]], turn: 25, area: 0.08 },
  gas: { name: "Gas", sprite: "smoke", amount: 32, lifetime: 7, speed: 0.18, spread: 75, rise: -0.015, drag: 0.55, size: [0.35, 2.2],
    colors: [[0.5, 0.54, 0.42, 0], [0.5, 0.54, 0.42, 0.3], [0.48, 0.5, 0.4, 0]], turn: 12, area: 0.1 },
  fire: { name: "Fire", sprite: "flame", blend: "add", amount: 80, lifetime: 1, speed: 0.55, spread: 10, rise: 1.8, drag: 1.2, size: [0.5, 0.12],
    colors: [[1, 0.8, 0.45, 0], [1, 0.55, 0.18, 0.95], [0.85, 0.25, 0.06, 0.65], [0.3, 0.05, 0.02, 0]], turn: 40, area: 0.16, light: 1.6, light_color: [1, 0.55, 0.22], with: "fire_smoke" },
  fire_smoke: { name: "Fire's smoke", sprite: "smoke", amount: 30, lifetime: 4, speed: 0.7, spread: 12, rise: 0.5, drag: 0.6, size: [0.35, 1.6],
    colors: [[0.06, 0.055, 0.055, 0], [0.08, 0.075, 0.075, 0.65], [0.16, 0.16, 0.17, 0]], turn: 25, area: 0.14 },
  sparks: { name: "Sparks", sprite: "spark", blend: "add", amount: 10, lifetime: 0.8, speed: 2.4, spread: 70, rise: -9.8, drag: 0.4, size: [0.024, 0.016],
    colors: [[1, 1, 0.96, 1], [1, 0.9, 0.42, 1], [1, 0.5, 0.1, 0.9], [0.75, 0.16, 0.02, 0]], area: 0.03, light: 1.2, light_color: [1, 0.85, 0.6],
    burst: [5, 10], gap: [0.25, 2.2], soft: 0.01 },
};

export const PANEL_TYPES = [{ v: "keypad", label: "Keypad (a code)" }] as const;
export interface PanelDef { type: "keypad"; code: string }

export interface Library {
  items: Record<string, ItemDef>;
  meshes: Record<string, MeshDef>;
  enemies: Record<string, EnemyDef>;
  cinematics: Record<string, CinematicDef>;
  panels: Record<string, PanelDef>;
  programs: Record<string, ProgramDef>;
  particles: Record<string, ParticleDef>;
  events: GameEvent[];
}

export const emptyLibrary = (): Library => ({ items: {}, meshes: {}, enemies: {}, cinematics: {}, panels: {}, programs: {}, particles: {}, events: [] });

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
    opt(o, v, "ammo_family", (x) => oneOf(x, `${p}.ammo_family`, ["slug"] as const));
    opt(o, v, "rounds", (x) => int(x, `${p}.rounds`, 0, 999));
    opt(o, v, "damage", (x) => int(x, `${p}.damage`, 0, 999));
    opt(o, v, "text", (x) => text(x, `${p}.text`, 4000));
    if (v.show !== undefined) { const sh = sanitizeShow(v.show, `${p}.show`); if (sh) o.show = sh; }
    for (const k of ["desc", "found", "text"] as const) if (o[k] === "") delete o[k];
    if (o.lay === false) delete o.lay;
    return o;
  });
  out.meshes = section(l.meshes, "meshes", (v, p) => {
    const o: MeshDef = { name: text(v.name ?? "", `${p}.name`, 80), model: "" };
    opt(o, v, "desc", (x) => text(x, `${p}.desc`, 300));
    o.model = model(v.model, `${p}.model`);
    opt(o, v, "ragdoll", bool(`${p}.ragdoll`));
    opt(o, v, "impact_sound", (x) => oneOf(x, p + ".impact_sound", ["office_chair", "plastic_chair", "range_target", "flesh"] as const));
    opt(o, v, "block", (x) => vec(x, 2, `${p}.block`, 0.05, 50));
    opt(o, v, "tint", (x) => vec(x, 3, `${p}.tint`, 0, 4) as Vec3);
    opt(o, v, "blocks", (x) => {
      if (!Array.isArray(x) || x.length > 8) fail(`${p}.blocks`, "expected up to 8 outlines");
      return (x as unknown[]).map((poly, i) => {
        if (!Array.isArray(poly) || poly.length < 3 || poly.length > 16) fail(`${p}.blocks[${i}]`, "an outline has 3 to 16 points");
        return (poly as unknown[]).map((pt, j) => vec(pt, 2, `${p}.blocks[${i}][${j}]`, -50, 50) as Vec2);
      });
    });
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
        if (st.passable === true) q.passable = true;
        if (st.loop === true && q.anim) q.loop = true;
        return q;
      });
      if (new Set(states.map((s) => s.id)).size !== states.length) fail(`${p}.states`, "two states share a name");
      if (states.length) o.states = states;
    }
    if (v.show !== undefined) { const sh = sanitizeShow(v.show, `${p}.show`); if (sh) o.show = sh; }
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
    opt(o, v, "tempo", (x) => num(x, `${p}.tempo`, 0.25, 3));
    opt(o, v, "voice", (x) => num(x, `${p}.voice`, 0.5, 2));
    if (o.base === "alter_ego" && v.wake_kick === true) o.wake_kick = true;
    opt(o, v, "evade", (x) => num(x, `${p}.evade`, 0, 1));
    opt(o, v, "body", (x) => {
      if (typeof x !== "string" || !/^[a-z0-9_]+$/.test(x)) fail(`${p}.body`, "expected a model folder under models/characters");
      return x as string;
    });
    opt(o, v, "shadow", (x) => {
      if (!Array.isArray(x) || x.length !== 3) fail(`${p}.shadow`, "expected [r, g, b]");
      return (x as unknown[]).map((c, i) => num(c, `${p}.shadow[${i}]`, 0, 1)) as Vec3;
    });
    opt(o, v, "alert_pause", (x) => num(x, `${p}.alert_pause`, 0, 3));
    opt(o, v, "delay", (x) => num(x, `${p}.delay`, 0, 10));
    opt(o, v, "eager", (x) => num(x, `${p}.eager`, 0, 1));
    opt(o, v, "sight", (x) => num(x, `${p}.sight`, 0, 100));
    opt(o, v, "view", (x) => num(x, `${p}.view`, 0, 360));
    opt(o, v, "hear", (x) => num(x, `${p}.hear`, 0, 100));
    if (v.look !== undefined && v.look !== "") o.look = oneOf(v.look, `${p}.look`, ["hologram", "greywire"] as const);
    return o;
  });
  out.cinematics = section(l.cinematics, "cinematics", (v, p) => {
    const o: CinematicDef = { kind: oneOf(v.kind ?? "scroll", `${p}.kind`, CINEMATIC_KINDS.map((k) => k.v)), file: "" };
    if (o.kind === "comic") {
      const panels = Array.isArray(v.panels) ? v.panels : fail(`${p}.panels`, "a comic page needs its panels");
      if (panels.length === 0 || panels.length > 12) fail(`${p}.panels`, "a comic page has 1 to 12 panels");
      const comic: Record<string, unknown> = { kind: "comic" };
      comic.panels = panels.map((raw: unknown, i: number) => {
        const q = `${p}.panels[${i}]`;
        const c = (raw && typeof raw === "object" ? raw : fail(q, "expected a panel")) as Record<string, unknown>;
        if (typeof c.file !== "string" || !SCENE_RE.test(c.file)) fail(`${q}.file`, "expected a .png, .jpg or .ogv in assets/scenes");
        const out: ComicPanel = { file: c.file as string, seconds: num(c.seconds ?? 5, `${q}.seconds`, 0.5, 120), rect: [0, 0, 1, 1] };
        if (!Array.isArray(c.rect) || c.rect.length !== 4) fail(`${q}.rect`, "expected [x, y, width, height]");
        out.rect = (c.rect as unknown[]).map((n, j) => num(n, `${q}.rect[${j}]`, j < 2 ? -0.5 : 0.05, j < 2 ? 1.5 : 1.5)) as ComicPanel["rect"];
        opt(out, c, "tilt", (x) => num(x, `${q}.tilt`, -20, 20));
        opt(out, c, "from", (x) => oneOf(x, `${q}.from`, COMIC_FROM));
        const view = (k: "view" | "view_to") => (x: unknown) => {
          if (!Array.isArray(x) || x.length !== 3) fail(`${q}.${k}`, "expected [x, y, width]");
          return (x as unknown[]).map((n, j) => num(n, `${q}.${k}[${j}]`, j < 2 ? 0 : 0.05, 1)) as [number, number, number];
        };
        opt(out, c, "view", view("view"));
        if (c.view_to !== undefined && out.view === undefined) fail(`${q}.view_to`, "a view_to needs a view to start from");
        opt(out, c, "view_to", view("view_to"));
        opt(out, c, "after", (x) => num(x, `${q}.after`, 0, 30));
        opt(out, c, "at", (x) => num(x, `${q}.at`, 0, 600));
        if (out.view && /\.ogv$/.test(out.file)) fail(`${q}.view`, "a video is always shown whole");
        opt(out, c, "page", bool(`${q}.page`));
        opt(out, c, "ink_still", (x) => {
          if (typeof x !== "string" || !SCENE_RE.test(x) || x.endsWith(".ogv")) fail(`${q}.ink_still`, "expected a .png or .jpg in assets/scenes");
          if (!/\.ogv$/.test(out.file)) fail(`${q}.ink_still`, "only a video panel has an ink still");
          return x as string;
        });
        opt(out, c, "ink_over", (x) => {
          if (typeof x !== "string" || !SCENE_RE.test(x) || !x.endsWith(".png")) fail(`${q}.ink_over`, "expected a .png in assets/scenes");
          return x as string;
        });
        return out;
      });
      opt(comic, v, "hold", (x) => num(x, `${p}.hold`, 0, 30));
      opt(comic, v, "line", (x) => {
        if (typeof x !== "string" || !/^[A-Z][A-Z0-9_]*$/.test(x)) fail(`${p}.line`, "expected a translation key");
        return x as string;
      });
      opt(comic, v, "ink", bool(`${p}.ink`));
      opt(comic, v, "skip", bool(`${p}.skip`));
      opt(comic, v, "back", (x) => num(x, `${p}.back`, 0, 1));   // how dark the screen behind the page is (D-327)
      opt(comic, v, "sound", (x) => {   // the whole soundtrack, through the page (D-327)
        if (typeof x !== "string" || (x !== "" && (!SOUND_RE.test(x) || x.includes("..")))) fail(`${p}.sound`, "expected a sound file under assets/sfx");
        return x;
      });
      if (comic.sound === "") delete comic.sound;
      return comic as unknown as CinematicDef;
    }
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
    if (v.then !== undefined && v.then !== "") {
      if (o.kind !== "scroll") fail(`${p}.then`, "only a scrolling picture changes to a second one");
      if (typeof v.then !== "string" || !SCENE_RE.test(v.then) || v.then.endsWith(".ogv")) fail(`${p}.then`, "expected a .png or .jpg in assets/scenes");
      o.then = v.then as string;
      opt(o, v, "blur", (x) => num(x, `${p}.blur`, 0.05, 5));
      opt(o, v, "down", (x) => num(x, `${p}.down`, 0.1, 60));
    }
    return o;
  });
  out.panels = section(l.panels, "panels", (v, p) => sanitizePanel(v, p));
  out.programs = section(l.programs, "programs", (v, p) => {
    const room = text(v.room ?? "", `${p}.room`, 64), spawn = text(v.spawn ?? "", `${p}.spawn`, 64);
    if (!ID_RE.test(room)) fail(`${p}.room`, "expected a room's id");
    if (!ID_RE.test(spawn)) fail(`${p}.spawn`, "expected a spawn's id");
    const yaw = (o: Record<string, unknown>, q: string) => (o.yaw !== undefined ? { yaw: num(o.yaw, `${q}.yaw`, -360, 360) } : {});
    const enemies = arr(v.enemies ?? [], `${p}.enemies`).map((x, i) => {
      const e = obj(x, `${p}.enemies[${i}]`);
      if (typeof e.kind !== "string" || !ID_RE.test(e.kind)) fail(`${p}.enemies[${i}].kind`, "expected an enemy type");
      return { kind: e.kind as string, pos: vec(e.pos, 2, `${p}.enemies[${i}].pos`) as [number, number], ...yaw(e, `${p}.enemies[${i}]`) };
    });
    const items = arr(v.items ?? [], `${p}.items`).map((x, i) => {
      const it = obj(x, `${p}.items[${i}]`);
      if (typeof it.kind !== "string" || !ID_RE.test(it.kind)) fail(`${p}.items[${i}].kind`, "expected an item type");
      return { kind: it.kind as string, pos: vec(it.pos, 3, `${p}.items[${i}].pos`) as [number, number, number], ...yaw(it, `${p}.items[${i}]`) };
    });
    if (enemies.length > 16 || items.length > 16) fail(p, "at most 16 enemies and 16 items");
    const music = v.music !== undefined && v.music !== "" ? { music: text(v.music, `${p}.music`, 120) } : {};
    let after: { after?: string } = {};
    if (v.after !== undefined && v.after !== "") {
      const a = text(v.after, `${p}.after`, 64);
      if (!ID_RE.test(a)) fail(`${p}.after`, "expected a program's id");
      after = { after: a };
    }
    return { name: text(v.name ?? "", `${p}.name`, 80), room, spawn, enemies, items, ...(v.choose_enemy === undefined ? {} : { choose_enemy: bool(`${p}.choose_enemy`)(v.choose_enemy) }), ...music, ...after };
  });
  // Particle presets (D-202): a Library without any starts with smoke, gas and fire.
  out.particles = section(l.particles ?? structuredClone(PARTICLE_PRESETS), "particles", (v, p) => {
    const o: ParticleDef = {
      name: text(v.name ?? "", `${p}.name`, 80), sprite: oneOf(v.sprite ?? "smoke", `${p}.sprite`, SPRITES.map((x) => x.v)),
      amount: int(v.amount ?? 30, `${p}.amount`, 1, 500), lifetime: num(v.lifetime ?? 3, `${p}.lifetime`, 0.1, 30),
      size: vec(v.size ?? [0.3, 1], 2, `${p}.size`, 0.005, 20) as [number, number], colors: [],
    };
    opt(o, v, "blend", (x) => oneOf(x, `${p}.blend`, ["mix", "add"] as const));
    opt(o, v, "speed", (x) => num(x, `${p}.speed`, 0, 30));
    opt(o, v, "spread", (x) => num(x, `${p}.spread`, 0, 180));
    opt(o, v, "rise", (x) => num(x, `${p}.rise`, -20, 20));
    opt(o, v, "drag", (x) => num(x, `${p}.drag`, 0, 20));
    opt(o, v, "turn", (x) => num(x, `${p}.turn`, 0, 720));
    opt(o, v, "area", (x) => num(x, `${p}.area`, 0, 10));
    opt(o, v, "light", (x) => num(x, `${p}.light`, 0, 16));
    opt(o, v, "light_color", (x) => vec(x, 3, `${p}.light_color`, 0, 1) as [number, number, number]);
    opt(o, v, "burst", (x) => {
      const b = vec(x, 2, `${p}.burst`, 1, 100).map(Math.round) as [number, number];
      if (b[1] < b[0]) fail(`${p}.burst`, "expected [fewest, most]");
      return b;
    });
    opt(o, v, "gap", (x) => {
      const g = vec(x, 2, `${p}.gap`, 0.02, 30) as [number, number];
      if (g[1] < g[0]) fail(`${p}.gap`, "expected [shortest, longest]");
      return g;
    });
    opt(o, v, "soft", (x) => num(x, `${p}.soft`, 0, 2));
    if (!Array.isArray(v.colors) || v.colors.length < 2 || v.colors.length > 4) fail(`${p}.colors`, "expected 2 to 4 colours");
    o.colors = (v.colors as unknown[]).map((c, i) => {
      if (!Array.isArray(c) || c.length !== 4) fail(`${p}.colors[${i}]`, "expected 4 numbers: red, green, blue, opacity");
      return (c as unknown[]).map((x, k) => num(x, `${p}.colors[${i}][${k}]`, 0, 1)) as [number, number, number, number];
    });
    if (typeof v.with === "string" && v.with !== "") {
      if (!ID_RE.test(v.with)) fail(`${p}.with`, "expected a preset's id");
      o.with = v.with;
    }
    if (o.blend === "mix") delete o.blend;
    if (!o.light) { delete o.light; delete o.light_color; }
    if (!o.burst) delete o.gap;
    return o;
  });
  for (const [id, d] of Object.entries(out.particles)) {
    if (d.with && (!out.particles[d.with] || d.with === id || out.particles[d.with].with)) fail(`particles.${id}.with`, "expected another preset, itself without a “with”");
  }
  out.events = sanitizeEvents(l.events, "events");
  return out;
}
