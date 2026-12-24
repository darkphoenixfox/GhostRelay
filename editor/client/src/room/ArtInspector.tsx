import { api, type ArtProfiles } from "../api";
import { useEffect, useState } from "react";
import { Boxes, Check, RotateCcw, Search, Sun } from "lucide-react";
import { assets, finishes, type Art, type Asset, type Environment } from "../../../shared/roomArt";
import type { Prop, RoomSpec, Vec3 } from "../../../shared/schema";
import { ColorField, Hint, Section, Select, Slider, Toggle } from "../ui";

let request: Promise<ArtProfiles> | undefined;
function useProfiles() {
  const [profiles, load] = useState<ArtProfiles>();
  useEffect(() => {
    request ??= api.artProfiles();
    request.then(load).catch(() => {
      request = undefined;
    });
  }, []);
  return profiles;
}
const materials = Object.entries(finishes).map(([v, label]) => ({ v, label }));
const entries = Object.keys(assets) as Asset[];
const thumbBase = ((import.meta as { env?: { BASE_URL?: string } }).env?.BASE_URL ?? "/") + "room-art/";
const defaults = { v: "", label: "Use preset" };
const sizes: Partial<Record<Asset, Vec3>> = {
  medlock: [1.4, 1.9, 0.4],
  triage: [2.2, 1.05, 0.8],
  pharmacy: [3.7, 1.22, 0.6],
  servers: [2.4, 2.4, 0.7],
  files: [2.2, 2, 0.6],
  service: [4.14, 2, 0.6],
  hood: [2.6, 2.3, 0.8],
  chiller: [2.2, 2, 0.7],
  freezer: [2.96, 2.3, 0.8],
  arms: [3.6, 2, 0.4],
  bunks: [2, 1.8, 1],
  dress_charts: [0.4, 0.01, 0.4],
  dress_kidney: [0.35, 0.05, 0.246],
  dress_specimens: [0.387, 0.156, 0.18],
  dress_hoses: [0.94, 0.04, 0.5],
  dress_soup: [1.47, 0.23, 0.34],
  dress_board: [0.38, 0.043, 0.26],
  dress_mug: [0.35, 0.105, 0.32],
  dress_ceramics: [0.8, 0.145, 0.264],
  bench: [1, 0.9, 2],
  cold: [0.9, 0.85, 0.3],
  clipboard: [0.4, 0.56, 0.05],
  banner: [3, 1.5, 0.15],
  counter: [2, 1.25, 2],
  flood: [0.56, 0.62, 0.44],
  sandbags: [2.8, 1.35, 0.65],
  vent: [2, 0.25, 1],
  console: [0.6, 1.2, 0.46],
  turnstile: [0.34, 1.1, 1.2],
  vending: [0.97, 2.1, 1],
  tickets: [0.97, 2.1, 1],
};
function Reset({ run }: { run: () => void }) {
  return (
    <button className="btn h-6" onClick={run}>
      <RotateCcw size={12} /> Restore defaults
    </button>
  );
}
export function ArtInspector({
  room,
  prop,
  onChange,
  onSize,
}: {
  room: string;
  prop: Prop;
  onChange: (art?: Art) => void;
  onSize: (v: Vec3) => void;
}) {
  const preset = useProfiles()?.rooms[room];
  const automatic = preset?.props?.[prop.name] ?? prop.relief;
  const [query, search] = useState("");
  const [expanded, expand] = useState(!prop.art);
  const a = prop.art;
  const resolved = a?.asset ?? entries.find((k) => k === automatic);
  const set = (patch: Partial<Art>) => onChange({ ...a!, ...patch });
  if (Object.values(preset?.sets ?? {}).some((names) => names.includes(prop.name)))
    return (
      <Section icon={Boxes} title="Blender Art">
        <Hint>This prop has scripted open and closed states. The room preset supplies its geometry.</Hint>
      </Section>
    );
  const options = entries.filter((k) =>
    [k, ...assets[k]].join(" ").toLowerCase().includes(query.trim().toLowerCase()),
  );
  const size = a && sizes[a.asset];
  return (
    <Section icon={Boxes} title="Blender Art">
      <button
        className="flex items-center gap-2 text-left rounded bg-zinc-900 border border-zinc-700 p-1 hover:border-cyan-500"
        aria-expanded={expanded}
        aria-label="Choose Blender asset"
        onClick={() => expand(!expanded)}
      >
        {resolved && resolved !== "omit" ? (
          <img className="w-16" alt="" src={thumbBase + resolved + ".png"} />
        ) : (
          <Boxes className="m-2 text-cyan-300" size={20} />
        )}
        <span className="flex-1">
          <strong className="block text-cyan-300">{a ? assets[a.asset][0] : "Automatic"}</strong>
          <span className="text-zinc-400">
            {a ? assets[a.asset][1] : resolved ? assets[resolved][0] : automatic ? "Room detail · " + automatic : "Editor shape"}
          </span>
        </span>
        <Search size={14} className="mr-1" />
      </button>
      {expanded && (
        <>
          <input
            aria-label="Search Blender assets"
            className="field text-xs"
            type="search"
            value={query}
            onChange={(e) => search(e.target.value)}
            placeholder="Search assets or rooms"
          />
          <div className="grid grid-cols-3 gap-1 max-h-64 overflow-y-auto">
            {options.map((k) => (
              <button
                key={k}
                type="button"
                aria-label={assets[k][0]}
                title={assets[k][1]}
                aria-pressed={a?.asset === k}
                className={
                  "relative rounded border text-[10px] leading-tight p-1 hover:border-cyan-400 " +
                  (a?.asset === k ? "border-cyan-400 bg-cyan-950" : "bg-zinc-900 border-zinc-800")
                }
                onClick={() => {
                  onChange({ asset: k });
                  expand(false);
                  search("");
                }}
              >
                {a?.asset === k && <Check className="absolute right-0 top-0 text-cyan-300" size={13} />}
                {k !== "omit" ? (
                  <img src={thumbBase + k + ".png"} className="w-full h-12 object-contain" alt="" />
                ) : (
                  <div className="h-12 flex items-center justify-center">—</div>
                )}
                {assets[k][0]}
              </button>
            ))}
          </div>
          {!options.length && <Hint>No matching assets. Try “subway” or “bench”.</Hint>}
        </>
      )}
      {a && a.asset !== "omit" && (
        <>
          {size && (
            <>
              <Select
                label="Fit"
                value={a.fit ?? "stretch"}
                options={[
                  { v: "stretch", label: "Stretch to bounds" },
                  { v: "contain", label: "Keep proportions" },
                  { v: "repeat", label: "Repeat across width" },
                ]}
                onChange={(v) => set({ fit: v as Art["fit"] })}
              />
              {a.fit === "repeat" && (
                <Slider
                  label="Copies"
                  min={1}
                  max={12}
                  step={1}
                  value={a.count ?? 2}
                  onChange={(count) => set({ count })}
                />
              )}
              {!prop.parts && (!prop.shape || prop.shape === "box") && (
                <button
                  className="btn"
                  onClick={() =>
                    onSize([size[0] * (a.fit === "repeat" ? (a.count ?? 2) : 1), size[1], size[2]])
                  }
                >
                  Resize prop to asset
                </button>
              )}
            </>
          )}
          <Select
            label="Body material"
            value={a.material ?? ""}
            options={[
              { v: "", label: "Original finish" },
              ...materials,
              { v: "colour", label: "Use prop colour" },
            ]}
            onChange={(v) => set({ material: (v || undefined) as Art["material"] })}
          />
          <Select
            label="Wear"
            value={a.wear ?? ""}
            options={[defaults, { v: "clean", label: "Polished" }, { v: "worn", label: "Weathered" }]}
            onChange={(v) => set({ wear: (v || undefined) as Art["wear"] })}
          />
          <Toggle
            label="Override glow"
            value={a.glow !== undefined}
            onChange={(v) => set({ glow: v ? 1 : undefined })}
          />
          {a.glow !== undefined && (
            <>
              <ColorField
                label="Glow colour"
                value={a.tint ?? [0.08, 0.72, 1]}
                onChange={(tint) => set({ tint })}
              />
              <Slider
                label="Emission"
                min={0}
                max={10}
                step={0.1}
                value={a.glow}
                onChange={(glow) => set({ glow })}
              />
              <Hint>Applies to built-in lights or the main surface on an unlit prop.</Hint>
            </>
          )}
        </>
      )}
      {a && (
        <Reset
          run={() => {
            onChange();
            expand(true);
          }}
        />
      )}
      <Hint>Save and preview in Backdrops. Collision follows the editor prop.</Hint>
    </Section>
  );
}
export function EnvironmentInspector({
  spec,
  onChange,
}: {
  spec: RoomSpec;
  onChange: (settings?: Environment) => void;
}) {
  const profiles = useProfiles();
  const e = spec.environment ?? {};
  const set = (patch: Partial<Environment>) => onChange({ ...e, ...patch });
  const lt = (e.building ?? spec.id.split("_")[0]) === "lt";
  const colours: Record<"key" | "accent" | "lamp", Vec3> = lt
    ? { key: [0.72, 0.86, 1], accent: [1, 0.32, 0.04], lamp: [1, 0.43, 0.055] }
    : { key: [1, 0.904, 0.806], accent: [0.55, 0.29, 1], lamp: [0.04, 0.79, 1] };
  const building = profiles?.buildings[lt ? "lt" : "lz"];
  const room = profiles?.rooms[spec.id];
  colours.key = room?.key ?? building?.key ?? colours.key;
  colours.accent = room?.accent ?? building?.accent ?? colours.accent;
  colours.lamp = building?.door?.lamp ?? colours.lamp;
  const orthogonal = spec.floor.every(([x, z], i, floor) => {
    const next = floor[(i + 1) % floor.length];
    return (x === next[0]) !== (z === next[1]);
  });
  return (
    <Section icon={Sun} title="Environment" open={false}>
      {!orthogonal && (
        <p className="text-amber-300">The industrial kit requires floor edges aligned to the grid.</p>
      )}
      <Hint>Blender render settings for this room. Use the same building preset for matching doors.</Hint>
      <Select
        label="Building"
        value={e.building ?? ""}
        options={[
          { v: "", label: "Automatic · " + (spec.id.startsWith("lt_") ? "Lowtide" : "Lazaret") },
          { v: "lz", label: "Lazaret" },
          { v: "lt", label: "Lowtide" },
        ]}
        onChange={(v) => set({ building: (v || undefined) as Environment["building"] })}
      />
      {(["wall", "floor", "ceiling"] as const).map((k) => (
        <Select
          key={k}
          label={k[0].toUpperCase() + k.slice(1) + " finish"}
          value={e[k] ?? ""}
          options={[defaults, ...materials]}
          onChange={(v) => set({ [k]: v || undefined })}
        />
      ))}
      <Select
        label="Door model"
        value={e.door ?? ""}
        options={[
          defaults,
          { v: "pressure", label: "Lazaret · pressure door" },
          { v: "steel", label: "Lowtide · steel door" },
        ]}
        onChange={(v) => set({ door: (v || undefined) as Environment["door"] })}
      />
      <Select
        label="Lighting"
        value={e.lights === "sync" ? "sync" : e.lights ? "extra" : "preset"}
        options={[
          { v: "sync", label: "Sync with game" },
          { v: "preset", label: "Kit lighting" },
          { v: "extra", label: "Kit + Blender watts" },
        ]}
        onChange={(v) => set({ lights: v === "sync" ? "sync" : v === "extra" })}
      />
      {e.lights === "sync" ? (
        <>
          <Slider
            label="Room brightness"
            min={0}
            max={2}
            step={0.05}
            value={e.brightness ?? 1}
            unit="×"
            onChange={(brightness) => set({ brightness })}
          />
          <Hint>
            1× is normal. Lower it for a darker room. Position, colour, energy and range drive the backdrop
            and live objects. Rebuild after lighting changes.
          </Hint>
          {!spec.lights?.length && <p className="text-amber-300">Add a light to this room.</p>}
        </>
      ) : (
        <Hint>
          {e.lights
            ? "Adds Blender watts to kit lighting."
            : "Only the kit lights the backdrop. Editor lights affect live objects."}
        </Hint>
      )}
      {(["lamp", "key", "accent"] as const)
        .filter((k) => k !== "key" || e.lights !== "sync")
        .map((k) => (
          <ColorField
            key={k}
            label={{ lamp: "Door light", key: "Ceiling light", accent: "Accent light" }[k]}
            value={e[k] ?? colours[k]}
            onChange={(v) => set({ [k]: v })}
          />
        ))}
      {e.lights !== "sync" && (
        <Slider
          label="Ceiling intensity"
          min={0}
          max={3}
          step={0.05}
          value={e.intensity ?? 1}
          onChange={(intensity) => set({ intensity })}
        />
      )}
      <Slider
        label="Backdrop exposure"
        min={-3}
        max={3}
        step={0.05}
        unit=" EV"
        value={e.exposure ?? room?.exposure ?? building?.exposure ?? (lt ? 0 : -0.08)}
        onChange={(exposure) => set({ exposure })}
      />
      {spec.environment && <Reset run={() => onChange()} />}
    </Section>
  );
}
