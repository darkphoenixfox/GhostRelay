// The editor's controls (D-061): a 3D-tool look after HeroAR's editor kit
// (Card, Slider): collapsible icon sections, sliders for bounded values,
// drag-to-scrub number fields with axis colours, icon toggles and segmented
// buttons. Every value control has two callbacks: `onPreview` while it is
// being dragged (the view follows live, nothing enters the undo history) and
// `onChange` once, when it is let go or typed in.
import { useEffect, useRef, useState, type ReactNode } from "react";
import { ChevronDown, ChevronRight, type LucideIcon } from "lucide-react";

export type Icon = LucideIcon;

const AXIS: Record<string, string> = { x: "bg-rose-500", y: "bg-lime-500", z: "bg-sky-500" };

const digitsFor = (step: number) => (step >= 1 ? 0 : step >= 0.1 ? 1 : step >= 0.01 ? 2 : 3);
const clamp = (v: number, lo?: number, hi?: number) => Math.min(hi ?? Infinity, Math.max(lo ?? -Infinity, v));
const roundTo = (v: number, step: number) => Math.round(Math.round(v / step) * step * 1000) / 1000;

/** A titled, collapsible panel with an icon: the unit of layout of the side panels. */
export function Section({ icon: I, title, children, open: initial = true, actions, count }: {
  icon?: Icon; title: string; children: ReactNode; open?: boolean; actions?: ReactNode; count?: number;
}) {
  const [open, setOpen] = useState(initial);
  return (
    <section className="border-b border-zinc-800">
      <div className="flex items-center gap-1.5 h-7 px-2 bg-zinc-850 select-none">
        <button className="flex items-center gap-1.5 flex-1 min-w-0 text-left" onClick={() => setOpen(!open)}>
          {open ? <ChevronDown size={12} className="text-zinc-500" /> : <ChevronRight size={12} className="text-zinc-500" />}
          {I && <I size={13} className="text-cyan-400 shrink-0" />}
          <span className="text-[11px] font-semibold uppercase tracking-wider text-zinc-300 truncate">{title}</span>
          {count !== undefined && <span className="text-[10px] text-zinc-500">{count}</span>}
        </button>
        {actions}
      </div>
      {open && <div className="px-2 py-2 flex flex-col gap-2">{children}</div>}
    </section>
  );
}

/** A field's label row: icon, name, an optional "?" tip. */
export function Label({ icon: I, text, tip, right }: { icon?: Icon; text: string; tip?: string; right?: ReactNode }) {
  return (
    <div className="flex items-center gap-1.5 text-[11px] text-zinc-400" title={tip}>
      {I && <I size={12} className="text-zinc-500 shrink-0" />}
      <span className="truncate">{text}</span>
      {tip && <span className="w-3.5 h-3.5 text-[9px] leading-[14px] text-center rounded-full border border-zinc-600 text-zinc-500 cursor-help shrink-0">?</span>}
      <span className="flex-1" />
      {right}
    </div>
  );
}

/** A number you drag sideways to change (Shift for fine steps) or click to
 *  type, like Blender's fields. `axis` colours its left edge. */
export function Scrub({ value, onChange, onPreview, step = 0.05, min, max, unit = "", axis, label, pxPerStep = 4 }: {
  value: number; onChange: (v: number) => void; onPreview?: (v: number) => void; step?: number; min?: number; max?: number;
  unit?: string; axis?: string; label?: string; pxPerStep?: number;
}) {
  const [typing, setTyping] = useState(false);
  const [text, setText] = useState("");
  const [live, setLive] = useState<number | null>(null);
  const drag = useRef<{ x: number; v0: number; moved: boolean; last: number } | null>(null);
  const shown = live ?? value;
  const digits = digitsFor(step);

  if (typing) {
    return (
      <input
        autoFocus
        className="field font-mono !py-[3px]"
        value={text}
        onChange={(e) => setText(e.target.value)}
        onFocus={(e) => e.target.select()}
        onBlur={() => {
          setTyping(false);
          let v: number;
          try {
            // Simple arithmetic is allowed (e.g. 2.4+0.3), numbers and + - * / ( ) . only.
            v = /^[\d\s.+\-*/()eE]+$/.test(text) ? Number(Function(`"use strict";return (${text})`)()) : NaN;
          } catch {
            v = NaN;
          }
          if (Number.isFinite(v)) {
            const c = clamp(Math.round(v * 1000) / 1000, min, max);
            if (c !== value) onChange(c);
          }
        }}
        onKeyDown={(e) => {
          if (e.key === "Enter") (e.target as HTMLInputElement).blur();
          if (e.key === "Escape") {
            setText(String(value));
            setTyping(false);
          }
        }}
      />
    );
  }
  return (
    <div
      role="spinbutton"
      aria-valuenow={shown}
      aria-label={label ?? axis}
      tabIndex={0}
      title="Drag sideways to change (Shift: fine) · click to type"
      className="relative flex items-center h-[22px] rounded bg-zinc-950 border border-zinc-700 hover:border-zinc-500 focus:border-cyan-500 outline-none cursor-ew-resize overflow-hidden text-[11px] font-mono"
      onPointerDown={(e) => {
        (e.target as Element).setPointerCapture(e.pointerId);
        drag.current = { x: e.clientX, v0: value, moved: false, last: value };
      }}
      onPointerMove={(e) => {
        const d = drag.current;
        if (!d) return;
        const dx = e.clientX - d.x;
        if (!d.moved && Math.abs(dx) < 3) return;
        d.moved = true;
        const v = clamp(roundTo(d.v0 + (dx / pxPerStep) * step * (e.shiftKey ? 0.1 : 1), e.shiftKey ? step / 10 : step), min, max);
        if (v !== d.last) {
          d.last = v;
          setLive(v);
          onPreview?.(v);
        }
      }}
      onPointerUp={() => {
        const d = drag.current;
        drag.current = null;
        if (!d) return;
        if (!d.moved) {
          setText(String(value));
          setTyping(true);
        } else {
          // `value` already shows the previewed number: compare with where the drag began.
          setLive(null);
          if (d.last !== d.v0) onChange(d.last);
        }
      }}
      onKeyDown={(e) => {
        if (e.key === "Enter") {
          setText(String(value));
          setTyping(true);
        } else if (e.key === "ArrowUp" || e.key === "ArrowRight") onChange(clamp(roundTo(value + step, step), min, max));
        else if (e.key === "ArrowDown" || e.key === "ArrowLeft") onChange(clamp(roundTo(value - step, step), min, max));
        else return;
        e.preventDefault();
      }}
    >
      {axis && <span className={`absolute left-0 top-0 bottom-0 w-[3px] ${AXIS[axis] ?? "bg-zinc-500"}`} />}
      {(label ?? axis) && <span className="pl-2 text-zinc-500 uppercase text-[10px]">{label ?? axis}</span>}
      <span className="flex-1 text-right pr-1.5 text-zinc-100">{shown.toFixed(digits)}{unit}</span>
    </div>
  );
}

/** A labelled row of scrub fields: positions, sizes. */
export function VecField({ icon, label, tip, value, axes = ["x", "y", "z"], onChange, onPreview, step = 0.05, min, unit }: {
  icon?: Icon; label: string; tip?: string; value: number[]; axes?: string[]; onChange: (v: number[]) => void;
  onPreview?: (v: number[]) => void; step?: number; min?: number; unit?: string;
}) {
  const at = (i: number, n: number) => value.map((x, j) => (j === i ? n : x));
  return (
    <div className="flex flex-col gap-1">
      <Label icon={icon} text={label} tip={tip} />
      <div className="grid gap-1" style={{ gridTemplateColumns: `repeat(${value.length}, minmax(0, 1fr))` }}>
        {value.map((v, i) => (
          <Scrub key={i} axis={axes[i]} value={v} step={step} min={min} unit={unit}
            onChange={(n) => onChange(at(i, n))} onPreview={onPreview && ((n) => onPreview(at(i, n)))} />
        ))}
      </div>
    </div>
  );
}

/** A bounded value: a slider and its number, with optional words for both ends. */
export function Slider({ icon, label, tip, value, min, max, step = 0.01, unit = "", onChange, onPreview, lo, hi }: {
  icon?: Icon; label: string; tip?: string; value: number; min: number; max: number; step?: number; unit?: string;
  onChange: (v: number) => void; onPreview?: (v: number) => void; lo?: string; hi?: string;
}) {
  const [live, setLive] = useState<number | null>(null);
  const start = useRef<number | null>(null);   // the value when this drag began
  const v = live ?? value;
  const end = () => {
    // `value` already shows the previewed number: compare with where the drag began.
    if (live !== null && live !== start.current) onChange(live);
    setLive(null);
    start.current = null;
  };
  const pct = ((clamp(v, min, max) - min) / (max - min)) * 100;
  return (
    <div className="flex flex-col gap-1">
      <Label icon={icon} text={label} tip={tip} />
      <div className="flex items-center gap-2">
        <input
          type="range" min={min} max={max} step={step} value={clamp(v, min, max)} aria-label={label}
          className="gr-range flex-1 min-w-0"
          style={{ background: `linear-gradient(to right, #0891b2 ${pct}%, #3f3f46 ${pct}%)` }}
          onChange={(e) => {
            const n = Number(e.target.value);
            start.current ??= value;
            setLive(n);
            onPreview?.(n);
          }}
          onPointerUp={end}
          onKeyUp={end}
          onBlur={end}
        />
        <div className="w-[74px] shrink-0">
          <Scrub value={v} step={step} min={min} unit={unit} onChange={onChange} onPreview={onPreview} />
        </div>
      </div>
      {(lo || hi) && (
        <div className="flex justify-between text-[9px] text-zinc-600 -mt-0.5 pr-[82px]">
          <span>{lo}</span>
          <span>{hi}</span>
        </div>
      )}
    </div>
  );
}

/** An on/off with an icon, shown as a pressable pill. */
export function Toggle({ icon: I, label, tip, value, onChange }: { icon?: Icon; label: string; tip?: string; value: boolean | undefined; onChange: (v: boolean) => void }) {
  return (
    <button
      role="switch" aria-checked={!!value} title={tip}
      className={`flex items-center gap-1.5 h-[24px] px-2 rounded border text-[11px] ${value ? "bg-cyan-900/60 border-cyan-600 text-cyan-100" : "bg-zinc-950 border-zinc-700 text-zinc-400 hover:border-zinc-500"}`}
      onClick={() => onChange(!value)}
    >
      {I && <I size={12} />}
      <span>{label}</span>
      <span className={`ml-auto w-6 h-3 rounded-full relative ${value ? "bg-cyan-500" : "bg-zinc-700"}`}>
        <span className={`absolute top-0.5 w-2 h-2 rounded-full bg-white transition-all ${value ? "left-3.5" : "left-0.5"}`} />
      </span>
    </button>
  );
}

/** A choice from a few options, each a button with an icon. */
export function Segmented<T extends string>({ value, options, onChange, size = "md" }: {
  value: T; options: { v: T; icon?: Icon; label?: string; tip?: string }[]; onChange: (v: T) => void; size?: "sm" | "md";
}) {
  return (
    <div className="inline-flex rounded border border-zinc-700 overflow-hidden shrink-0">
      {options.map(({ v, icon: I, label, tip }) => (
        <button key={v} title={tip ?? label} aria-pressed={value === v}
          className={`flex items-center gap-1 ${size === "sm" ? "h-[22px] px-1.5" : "h-7 px-2"} text-[11px] border-r border-zinc-700 last:border-r-0 ${value === v ? "bg-cyan-700 text-white" : "bg-zinc-900 text-zinc-300 hover:bg-zinc-800"}`}
          onClick={() => onChange(v)}>
          {I && <I size={13} />}
          {label && <span>{label}</span>}
        </button>
      ))}
    </div>
  );
}

/** A labelled dropdown. */
export function Select({ icon, label, tip, value, options, onChange }: {
  icon?: Icon; label: string; tip?: string; value: string; options: { v: string; label?: string }[]; onChange: (v: string) => void;
}) {
  return (
    <div className="flex flex-col gap-1">
      <Label icon={icon} text={label} tip={tip} />
      <select className="field !py-[3px]" value={value} aria-label={label} onChange={(e) => onChange(e.target.value)}>
        {options.map((o) => <option key={o.v} value={o.v}>{o.label ?? o.v}</option>)}
      </select>
    </div>
  );
}

/** A labelled text field, applied when left or on Enter. */
export function TextField({ icon, label, tip, value, placeholder, onChange }: {
  icon?: Icon; label: string; tip?: string; value: string | undefined; placeholder?: string; onChange: (v: string) => void;
}) {
  const [t, setT] = useState(value ?? "");
  useEffect(() => setT(value ?? ""), [value]);
  return (
    <div className="flex flex-col gap-1">
      <Label icon={icon} text={label} tip={tip} />
      <input className="field !py-[3px]" aria-label={label} value={t} placeholder={placeholder} onChange={(e) => setT(e.target.value)}
        onBlur={() => t !== (value ?? "") && onChange(t)} onKeyDown={(e) => e.key === "Enter" && (e.target as HTMLInputElement).blur()} />
    </div>
  );
}

// Colours: the spec keeps linear RGB (Blender's); the picker shows sRGB.
type RGB = [number, number, number];
export const toHex = (c: RGB) =>
  "#" + c.map((v) => Math.round(Math.min(1, Math.max(0, v <= 0.0031308 ? v * 12.92 : 1.055 * Math.pow(v, 1 / 2.4) - 0.055)) * 255).toString(16).padStart(2, "0")).join("");
export const fromHex = (h: string): RGB =>
  [1, 3, 5].map((i) => {
    const s = parseInt(h.slice(i, i + 2), 16) / 255;
    return Math.round((s <= 0.04045 ? s / 12.92 : Math.pow((s + 0.055) / 1.055, 2.4)) * 1000) / 1000;
  }) as RGB;

/** A colour swatch that opens the picker, with its hex. */
export function ColorField({ icon, label, tip, value, onChange, onPreview }: {
  icon?: Icon; label: string; tip?: string; value: RGB | undefined; onChange: (v: RGB) => void; onPreview?: (v: RGB) => void;
}) {
  const v = value ?? [0.3, 0.3, 0.3];
  const [live, setLive] = useState<string | null>(null);
  const hex = live ?? toHex(v);
  return (
    <div className="flex flex-col gap-1">
      <Label icon={icon} text={label} tip={tip} />
      <label className="flex items-center gap-2 h-[22px] rounded bg-zinc-950 border border-zinc-700 hover:border-zinc-500 pr-2 cursor-pointer overflow-hidden">
        <span className="h-full w-10 shrink-0 border-r border-zinc-700" style={{ background: hex }} />
        <span className="font-mono text-[11px] text-zinc-300 uppercase">{hex}</span>
        <input type="color" className="sr-only" value={hex}
          onInput={(e) => {
            const h = (e.target as HTMLInputElement).value;
            setLive(h);
            onPreview?.(fromHex(h));
          }}
          onChange={(e) => {
            setLive(null);
            onChange(fromHex(e.target.value));
          }}
          onBlur={() => setLive(null)} />
      </label>
    </div>
  );
}

/** A toolbar button: an icon, an optional word, a tooltip with its key. */
export function ToolButton({ icon: I, label, tip, on, disabled, onClick, warn }: {
  icon?: Icon; label?: string; tip: string; on?: boolean; disabled?: boolean; onClick: () => void; warn?: boolean;
}) {
  return (
    <button title={tip} aria-label={tip} aria-pressed={on} disabled={disabled} onClick={onClick}
      className={`inline-flex items-center gap-1 h-7 ${label ? "px-2" : "w-7 justify-center"} rounded text-[11px] shrink-0 disabled:opacity-35 disabled:cursor-not-allowed ${
        warn ? "bg-rose-800 hover:bg-rose-700 text-white" : on ? "bg-cyan-700 text-white hover:bg-cyan-600" : "text-zinc-300 hover:bg-zinc-800"}`}>
      {I && <I size={15} />}
      {label && <span>{label}</span>}
    </button>
  );
}

export const Divider = () => <span className="w-px h-5 bg-zinc-700 mx-1 shrink-0" />;

/** A muted explanation under a group of fields. */
export const Hint = ({ children }: { children: ReactNode }) => <p className="text-[10px] leading-snug text-zinc-500">{children}</p>;
