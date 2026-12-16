// A comic page cinematic (D-227, D-229), drawn as the game draws it: a 16:9
// screen with each panel in its box, its picture fitted or cut. In Layout the
// panels stand where they settle and can be dragged to move them and pulled by
// the corner to resize them. Play or the time slider runs the page as the game
// does: panels slide in, cut pictures pan and zoom, played panels go to ink
// (roughly), and a new page fades the one before.
import { useEffect, useRef, useState } from "react";
import { Pause, Play } from "lucide-react";
import type { CinematicDef, ComicPanel } from "../../shared/library.ts";
import { assetUrl } from "./api";

// The game's timing (game/rooms/library.gd, game/view/comic_page.gd).
const SLIDE = 0.7, FLIP = 0.5, INKED = 2.3, HOLD = 2, INK = 0.8, SPIN = 9, BORDER = 7 / 1080;
const backOut = (k: number) => { const u = k - 1; return 1 + 2.2 * u * u * u + 1.2 * u * u; };
const smooth = (k: number) => k * k * (3 - 2 * k);
const clamp = (v: number, lo: number, hi: number) => Math.min(hi, Math.max(lo, v));

/** Seconds each panel comes in, then the end. */
export function comicTimes(def: CinematicDef): number[] {
  const out: number[] = [];
  let t = 0;
  (def.panels ?? []).forEach((p, i) => {
    if (p.page && i > 0) t += INKED + FLIP;
    out.push(t);
    t += SLIDE + p.seconds + (p.after ?? 0);
  });
  out.push(t + (def.hold ?? HOLD));
  return out;
}

type Rect = [number, number, number, number];

export default function ComicPreview({ def, selected, onSelect, onRect }: {
  def: CinematicDef;
  selected: number;
  onSelect: (i: number) => void;
  onRect: (i: number, r: Rect) => void;
}) {
  const panels = def.panels ?? [];
  const times = comicTimes(def);
  const end = times[times.length - 1];
  const box = useRef<HTMLDivElement>(null);
  const [W, setW] = useState(640);
  const [t, setT] = useState<number | null>(null);   // null: Layout
  const [playing, setPlaying] = useState(false);
  const [sizes, setSizes] = useState<Record<string, [number, number]>>({});
  const [drag, setDrag] = useState<{ i: number; r: Rect } | null>(null);
  const H = (W * 9) / 16;

  useEffect(() => {
    const el = box.current;
    if (!el) return;
    const ro = new ResizeObserver(() => setW(el.clientWidth));
    ro.observe(el);
    return () => ro.disconnect();
  }, []);
  useEffect(() => {
    if (!playing) return;
    let last = performance.now(), id = 0;
    const tick = (now: number) => {
      setT((v) => {
        const n = (v ?? 0) + (now - last) / 1000;
        if (n >= end) { setPlaying(false); return end; }
        return n;
      });
      last = now;
      id = requestAnimationFrame(tick);
    };
    id = requestAnimationFrame(tick);
    return () => cancelAnimationFrame(id);
  }, [playing, end]);

  // Which page each panel is on: the panel that began it.
  const pageOf: number[] = [];
  panels.forEach((p, i) => pageOf.push(i > 0 && p.page ? i : i > 0 ? pageOf[i - 1] : 0));
  const firsts = [...new Set(pageOf)];

  const start = (e: React.PointerEvent, i: number, corner: boolean) => {
    if (t !== null) return;
    e.stopPropagation();
    e.preventDefault();
    onSelect(i);
    const r0 = [...panels[i].rect] as Rect;
    const x0 = e.clientX, y0 = e.clientY;
    const move = (ev: PointerEvent) => {
      const dx = (ev.clientX - x0) / W, dy = (ev.clientY - y0) / H;
      const r = [...r0] as Rect;
      if (corner) { r[2] = clamp(r0[2] + dx, 0.05, 1.2); r[3] = clamp(r0[3] + dy, 0.05, 1.2); }
      else { r[0] = clamp(r0[0] + dx, -0.2, 1); r[1] = clamp(r0[1] + dy, -0.2, 1); }
      setDrag({ i, r: r.map((v) => Math.round(v * 1000) / 1000) as Rect });
    };
    const up = () => {
      window.removeEventListener("pointermove", move);
      window.removeEventListener("pointerup", up);
      setDrag((d) => { if (d) onRect(d.i, d.r); return null; });
    };
    window.addEventListener("pointermove", move);
    window.addEventListener("pointerup", up);
  };

  const panel = (p: ComicPanel, i: number) => {
    const rect = drag?.i === i ? drag.r : p.rect;
    const video = p.file.endsWith(".ogv");
    const cut = !!p.view && !video;
    const size = sizes[p.file];
    const b = BORDER * H;
    // Its frame: the whole box for a cut, else the picture's shape fitted in it.
    let fx = rect[0] * W, fy = rect[1] * H, fw = rect[2] * W, fh = rect[3] * H;
    if (!cut && size) {
      const iw = fw - 2 * b, ih = fh - 2 * b, a = size[0] / size[1];
      const w = Math.min(iw, ih * a), h = w / a;
      fx += (fw - w - 2 * b) / 2; fy += (fh - h - 2 * b) / 2; fw = w + 2 * b; fh = h + 2 * b;
    }
    let shift = 0, spin = 0, opacity = 1, ink = 0, m = 0;
    const from = p.from ?? "right";
    if (t !== null) {
      const k = (t - times[i]) / SLIDE;
      if (k < 0) return null;
      const e = backOut(Math.min(k, 1));
      shift = 1 - e;
      spin = SPIN * (1 - e) * (from === "left" || from === "top" ? -1 : 1);
      m = smooth(clamp((t - times[i]) / p.seconds, 0, 1));
      if (def.ink !== false) ink = smooth(clamp((t - times[i] - p.seconds) / INK, 0, 1));
      const k2 = firsts.indexOf(pageOf[i]) + 1;
      if (k2 < firsts.length) opacity = 1 - clamp((t - (times[firsts[k2]] - FLIP)) / FLIP, 0, 1);
      if (opacity <= 0) return null;
    } else if (pageOf[i] !== pageOf[selected]) {
      opacity = 0.12;   // another page: faint, for reference, and not in the way
    }
    const away = { left: [-(fx + fw) - 20, 0], right: [W - fx + 20, 0], top: [0, -(fy + fh) - 20], bottom: [0, H - fy + 20] }[from];
    const iw = fw - 2 * b, ih = fh - 2 * b;
    let media: React.ReactNode;
    const url = assetUrl(`assets/scenes/${p.file}`);
    const learn = (w: number, h: number) => !sizes[p.file] && w > 0 && setSizes((s) => ({ ...s, [p.file]: [w, h] }));
    const style: React.CSSProperties = { filter: ink > 0 ? `grayscale(${ink}) contrast(${1 + 2.5 * ink}) brightness(${1 + 0.25 * ink})` : undefined };
    if (cut && size) {
      const v0 = p.view!, v1 = p.view_to ?? v0;
      const v = t === null ? v0 : v0.map((x, j) => x + (v1[j] - x) * m);
      const scale = Math.max(iw / (v[2] * size[0]), ih / size[1]);
      const sw = size[0] * scale, sh = size[1] * scale;
      const px = clamp(iw / 2 - v[0] * size[0] * scale, iw - sw, 0), py = clamp(ih / 2 - v[1] * size[1] * scale, ih - sh, 0);
      media = <img src={url} alt="" draggable={false} style={{ ...style, position: "absolute", left: px, top: py, width: sw, height: sh, maxWidth: "none" }} />;
    } else if (video) {
      media = <video src={url} muted preload="metadata" onLoadedMetadata={(e) => learn(e.currentTarget.videoWidth, e.currentTarget.videoHeight)}
        style={{ ...style, width: "100%", height: "100%", objectFit: "cover" }} />;
    } else {
      media = <img src={url} alt="" draggable={false} onLoad={(e) => learn(e.currentTarget.naturalWidth, e.currentTarget.naturalHeight)}
        style={{ ...style, width: "100%", height: "100%", objectFit: "cover" }} />;
    }
    if (cut && !size) media = <img src={url} alt="" className="hidden" onLoad={(e) => learn(e.currentTarget.naturalWidth, e.currentTarget.naturalHeight)} />;
    const chosen = t === null && i === selected;
    const here = t === null && pageOf[i] === pageOf[selected];   // on the page being laid out
    return (
      <div key={i} onPointerDown={(e) => start(e, i, false)}
        style={{ position: "absolute", left: fx + away[0] * shift, top: fy + away[1] * shift, width: fw, height: fh, opacity,
          transform: `rotate(${(p.tilt ?? 0) + spin}deg)`, background: "#ebe6d9", padding: b, boxShadow: "8px 11px 0 rgba(0,0,0,0.6)",
          outline: chosen ? "2px solid #f59e0b" : undefined, cursor: here ? "move" : undefined, zIndex: i,
          pointerEvents: t === null && !here ? "none" : undefined }}>
        <div style={{ position: "relative", width: "100%", height: "100%", overflow: "hidden", background: "#000" }}>
          {media}
          <span className="absolute left-1 top-0.5 text-[10px] font-bold text-amber-300 drop-shadow">{i + 1}{video ? " ▶" : ""}</span>
        </div>
        {here && <div onPointerDown={(e) => start(e, i, true)} title="Drag to resize its box"
          className="absolute -right-1.5 -bottom-1.5 h-3 w-3 cursor-nwse-resize rounded-sm border border-zinc-900 bg-amber-400" />}
      </div>
    );
  };

  return (
    <div className="flex flex-col gap-1">
      <div ref={box} className="relative w-full overflow-hidden rounded border border-zinc-800 bg-black select-none" style={{ height: H }}
        onPointerDown={() => t !== null && setPlaying(false)}>
        {panels.map(panel)}
        {t === null && <span className="absolute right-1 bottom-0.5 text-[10px] text-zinc-500">Layout: drag a panel to move it, its corner to resize. Pick a panel below for another page</span>}
      </div>
      <div className="flex items-center gap-2 text-[11px] text-zinc-400">
        <button className="btn !px-1.5" title={playing ? "Pause" : "Play"} onClick={() => {
          if (playing) return setPlaying(false);
          if (t === null || t >= end) setT(0);
          setPlaying(true);
        }}>{playing ? <Pause size={12} /> : <Play size={12} />}</button>
        <input type="range" className="flex-1" min={0} max={end} step={0.01} value={t ?? end}
          onChange={(e) => { setPlaying(false); setT(Number(e.target.value)); }} />
        <span className="w-16 tabular-nums">{t === null ? "Layout" : `${t.toFixed(1)} / ${end.toFixed(1)} s`}</span>
        <button className="btn !px-1.5" disabled={t === null} onClick={() => { setPlaying(false); setT(null); }}>Layout</button>
      </div>
    </div>
  );
}
