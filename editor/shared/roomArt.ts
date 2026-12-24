import { bool, int, num, obj, oneOf, opt, vec, type Vec3 } from "./check.ts";

export const assets = {
  primitive: ["Editor shape", "Use the primitive or joined parts"],
  bench: ["Autopsy bench", "Morgue · steel worktop"],
  cold: ["Cold drawer", "Morgue · refrigerated cabinet"],
  clipboard: ["Clipboard", "Morgue · wall fixture"],
  console: ["Control terminal", "Checkpoint · console"],
  counter: ["Service counter", "Checkpoint · cabinets"],
  sandbags: ["Sandbag wall", "Checkpoint · barricade"],
  vent: ["Floor vent", "Checkpoint · grille"],
  worklight: ["Twin work light", "Portable tripod · add a point light at lens height"],
  flood: ["Floodlight", "Checkpoint · lamp"],
  banner: ["Orison sign", "Checkpoint · banner"],
  turnstile: ["Fare reader", "Subway · gate pedestal"],
  vending: ["Med-Dose", "Subway · vending machine"],
  tickets: ["Ticket machine", "Subway · kiosk"],
  medlock: ["Locked meds", "Medbay · glazed drug cabinet with keypad"],
  triage: ["Triage counter", "Medbay · nursing station"],
  pharmacy: ["Medicine island", "Pharmacy · two glazed faces"],
  servers: ["Server rack", "Office · drive banks"],
  files: ["Archive shelves", "Office · files and lockers"],
  service: ["Service rack", "Service · electrical equipment"],
  hood: ["Fume hood", "Research · twin glazed hoods"],
  chiller: ["Lab fridge", "Research · cold storage"],
  freezer: ["Freezer", "Kitchen · frosted glass"],
  arms: ["Gun lockers", "Armory · weapon clips"],
  bunks: ["Bunk unit", "Dorms · slatted bunk front"],
  dress_charts: ["Chart stack", "Loose forms"],
  dress_kidney: ["Instrument tray", "Morgue · clinical tools"],
  dress_specimens: ["Sample rack", "Medbay · capped specimens"],
  dress_hoses: ["Hose coil", "Maintenance · loose rubber hose"],
  dress_soup: ["Stock pots", "Kitchen · three covered pans"],
  dress_board: ["Cutting board", "Kitchen · prep knife"],
  dress_mug: ["Coffee break", "Cup and form"],
  dress_ceramics: ["Dishes", "Kitchen · stacked plates"],
  omit: ["Skip in render", "Keep gameplay placement"],
} as const;
export type Asset = keyof typeof assets;
export const finishes = {
  steel: "Brushed steel",
  dark: "Gunmetal",
  blue: "Blue steel",
  wall: "Aged enamel",
  concrete: "Worn concrete",
  teal: "Petrol glaze",
  canvas: "Canvas",
  stainless: "Mottled stainless",
} as const;
export type Finish = keyof typeof finishes;
export type Art = {
  asset: Asset;
  material?: Finish | "colour";
  fit?: "stretch" | "contain" | "repeat";
  count?: number;
  wear?: "clean" | "worn";
  glow?: number;
  tint?: Vec3;
};
export type Environment = {
  building?: "lz" | "lt";
  floor?: Finish;
  wall?: Finish;
  ceiling?: Finish;
  door?: "pressure" | "steel";
  lamp?: Vec3;
  accent?: Vec3;
  key?: Vec3;
  exposure?: number;
  intensity?: number;
  lights?: boolean | "sync";
  brightness?: number;
};

export function lightEnergy(e: Environment | undefined, energy = 1): number {
  return e?.lights === "sync" ? energy * (e.brightness ?? 1) : energy;
}

const rgb = (v: unknown) => vec(v, 3, "lighting colour", 0, 1);
export function readArt(value: unknown): Art {
  const a = obj(value, "art");
  const out: Art = { asset: oneOf(a.asset, "art.asset", Object.keys(assets) as Asset[]) };
  opt(out, a, "material", (v) => oneOf(v, "art.material", [...Object.keys(finishes), "colour"]));
  opt(out, a, "fit", (v) => oneOf(v, "art.fit", ["stretch", "contain", "repeat"]));
  opt(out, a, "count", (v) => int(v, "art.count", 1, 12));
  opt(out, a, "wear", (v) => oneOf(v, "art.wear", ["clean", "worn"]));
  opt(out, a, "glow", (v) => num(v, "art.glow", 0, 10));
  opt(out, a, "tint", rgb);
  return out;
}
export function readEnvironment(value: unknown): Environment {
  const e = obj(value, "environment");
  const out: Environment = {};
  opt(out, e, "building", (v) => oneOf(v, "environment.building", ["lz", "lt"]));
  for (const k of ["floor", "wall", "ceiling"]) opt(out, e, k, (v) => oneOf(v, k, Object.keys(finishes)));
  opt(out, e, "door", (v) => oneOf(v, "environment.door", ["pressure", "steel"]));
  for (const k of ["lamp", "key", "accent"]) opt(out, e, k, rgb);
  opt(out, e, "exposure", (v) => num(v, "environment.exposure", -3, 3));
  opt(out, e, "brightness", (v) => num(v, "environment.brightness", 0, 2));
  opt(out, e, "intensity", (v) => num(v, "environment.intensity", 0, 3));
  opt(out, e, "lights", (v) => (v === "sync" ? v : bool("environment.lights")(v)));
  return out;
}
