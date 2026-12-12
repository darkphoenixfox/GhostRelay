// A door's sequence (D-053, D-075): its frame and door paintings, how it opens,
// and a visual fitter: drag the door onto the frame, drag the hinge line, and
// scrub "Open" to preview the movement as the game plays it.
import { useEffect, useRef, useState } from "react";
import { ClipboardPaste, DoorClosed, Film, Frame, Move, Upload } from "lucide-react";
import { api, assetUrl, pastedImage, type Files } from "../api";
import { keyWhite } from "./keyWhite";
import { DOOR_TYPES, doorImages, type DoorLook, type DoorType, type Vec2 } from "../../../shared/schema.ts";
import { Hint, Label, Scrub, Section, Segmented, Select, Slider } from "../ui";

interface Props {
  room: string;
  index: number;            // the door's place in the list (for paintings from before D-075)
  doorId: string;
  look: DoorLook | undefined;
  files: Files;
  setFiles: (f: Files) => void;
  onStatus: (msg: string) => void;
  /** Commits (or with preview, only shows) the door's new look. */
  setLook: (look: DoorLook, preview?: boolean) => void;
}

const OPEN_DEG = 100;   // as game/view/door_scene.gd

/** The image as a PNG of its own size; a fully opaque one on white gets its
 *  white background back as see-through (D-079: Photoshop's clipboard). */
async function asPng(f: Blob, frame: boolean): Promise<{ blob: Blob; note: string }> {
  const k = await keyWhite(f, frame);
  return { blob: k.blob, note: k.keyed ? " Its white background was made see-through (the clipboard drops transparency)." : "" };
}

function useSize(url: string | null): { w: number; h: number } | null {
  const [s, setS] = useState<{ w: number; h: number } | null>(null);
  useEffect(() => {
    setS(null);
    if (!url) return;
    const i = new Image();
    i.onload = () => setS({ w: i.naturalWidth, h: i.naturalHeight });
    i.src = url;
  }, [url]);
  return s;
}

export default function DoorFitter({ room, index, doorId, look, files, setFiles, onStatus, setLook }: Props) {
  const names = doorImages(doorId);
  const old = { door: `${room}_door_${index + 1}.png`, frame: `${room}_door_${index + 1}_frame.png` };
  const useOld = !(names.door in files && names.frame in files) && old.door in files && old.frame in files;
  const src = useOld ? old : names;
  const url = (n: string) => (n in files ? assetUrl(`assets/rooms/${room}/${n}`, files[n]) : null);
  const doorUrl = url(src.door);
  const frameUrl = url(src.frame);
  const ds = useSize(doorUrl);
  const fs = useSize(frameUrl);

  // A door painted before D-075 keeps its fit in <room>_door_<n>.json until it is set here.
  const [oldFit, setOldFit] = useState<Partial<DoorLook> | null>(null);
  useEffect(() => {
    setOldFit(null);
    if (!useOld || look) return;
    fetch(assetUrl(`assets/rooms/${room}/${room}_door_${index + 1}.json`)).then((r) => (r.ok ? r.json() : null)).then(setOldFit).catch(() => {});
  }, [room, index, useOld, !!look]);
  const L: DoorLook = look ?? { type: "swing", ...(oldFit ?? {}) };
  const off: Vec2 = L.offset ?? [0, 0];
  const hinge = L.hinge ?? 0;
  const set = (patch: Partial<DoorLook>, preview = false) => {
    const n: DoorLook = { ...L, ...patch };
    if (n.offset && !n.offset[0] && !n.offset[1]) delete n.offset;
    if (n.type !== "swing" || !n.hinge) delete n.hinge;
    setLook(n, preview);
  };

  const [open, setOpen] = useState(0);
  const upload = async (which: "door" | "frame", f: File) => {
    try {
      const { blob, note } = await asPng(f, which === "frame");
      setFiles((await api.putFile(room, names[which], blob)).files);
      onStatus(`${which === "door" ? "Door" : "Frame"} painting saved as ${names[which]}.${note}`);
    } catch (e) {
      onStatus((e as Error).message);
    }
  };
  // Ctrl+V with an image (D-078) goes to the frame or the door: whichever is
  // still missing, or the one picked here.
  const [pasteTo, setPasteTo] = useState<"frame" | "door">(names.frame in files && !(names.door in files) ? "door" : "frame");
  useEffect(() => setPasteTo(names.frame in files && !(names.door in files) ? "door" : "frame"), [doorId]);
  const pasteRef = useRef<(e: ClipboardEvent) => void>(() => {});
  pasteRef.current = (e) => {
    const f = pastedImage(e);
    if (!f) return;
    e.preventDefault();
    upload(pasteTo, f);
    if (pasteTo === "frame" && !(names.door in files)) setPasteTo("door");   // the next paste fills the other
  };
  useEffect(() => {
    const h = (e: ClipboardEvent) => pasteRef.current(e);
    window.addEventListener("paste", h);
    return () => window.removeEventListener("paste", h);
  }, []);
  // A PNG file dropped on a button, or on the fitter (D-079): keeps its transparency.
  const drop = (which: "frame" | "door") => (e: React.DragEvent) => {
    const f = Array.from(e.dataTransfer.files).find((x) => x.type.startsWith("image/"));
    if (!f) return;
    e.preventDefault();
    e.stopPropagation();
    upload(which, f);
  };
  const doorIn = useRef<HTMLInputElement>(null);
  const frameIn = useRef<HTMLInputElement>(null);

  // Dragging in the fitter: the door (offset) or the hinge line, in door pixels.
  const box = useRef<HTMLDivElement>(null);
  const drag = (what: "door" | "hinge") => (e: React.PointerEvent) => {
    if (!fs || !box.current) return;
    e.preventDefault();
    e.stopPropagation();
    const scale = fs.w / box.current.clientWidth;   // frame pixels per screen pixel
    const x0 = e.clientX, y0 = e.clientY;
    const start = { off, hinge };
    let last: Partial<DoorLook> = {};
    const move = (ev: PointerEvent) => {
      const dx = Math.round((ev.clientX - x0) * scale), dy = Math.round((ev.clientY - y0) * scale);
      last = what === "door" ? { offset: [start.off[0] + dx, start.off[1] + dy] } : { hinge: Math.max(0, Math.min(ds?.w ?? 1e4, start.hinge + dx)) };
      set(last, true);
    };
    const up = () => {
      window.removeEventListener("pointermove", move);
      window.removeEventListener("pointerup", up);
      set(last);
    };
    window.addEventListener("pointermove", move);
    window.addEventListener("pointerup", up);
  };

  // The door's place and movement, as percentages of the frame.
  let doorStyle: React.CSSProperties = {};
  let hingeLeft = 0;
  if (fs && ds) {
    const pc = (v: number, of: number) => `${(v / of) * 100}%`;
    hingeLeft = ((off[0] + hinge) / fs.w) * 100;
    const right = hinge > ds.w / 2;
    let transform = "";
    if (L.type === "swing") transform = `rotateY(${(right ? 1 : -1) * OPEN_DEG * open}deg)`;
    else {
      const d = { slide_up: [0, -1], slide_down: [0, 1], slide_left: [-1, 0], slide_right: [1, 0] }[L.type as Exclude<DoorType, "swing">];
      transform = `translate(${d[0] * 102 * open}%, ${d[1] * 102 * open}%)`;
    }
    doorStyle = {
      left: pc(off[0], fs.w), top: pc(off[1], fs.h), width: pc(ds.w, fs.w), height: pc(ds.h, fs.h),
      transform, transformOrigin: `${(hinge / ds.w) * 100}% 50%`,
      zIndex: L.type === "swing" ? 2 : 0,
      filter: L.type === "swing" ? `brightness(${1 - 0.65 * open})` : undefined,
    };
  }

  return (
    <Section icon={Film} title="Door sequence">
      <Select icon={DoorClosed} label="How it opens" value={L.type} options={DOOR_TYPES.map((t) => ({ v: t.v, label: t.label }))}
        onChange={(v) => set({ type: v as DoorType })} />
      <div className="grid grid-cols-2 gap-1.5">
        <button className="btn h-7 justify-center" onDragOver={(e) => e.preventDefault()} onDrop={drop("frame")} onClick={() => frameIn.current?.click()} title="Upload the frame painting (PNG with a see-through opening)"><Frame size={13} /> Frame…</button>
        <button className="btn h-7 justify-center" onDragOver={(e) => e.preventDefault()} onDrop={drop("door")} onClick={() => doorIn.current?.click()} title="Upload the door painting"><Upload size={13} /> Door…</button>
      </div>
      <div className="flex items-center gap-2">
        <Label icon={ClipboardPaste} text="Ctrl+V / drop into" tip="Copy an image and press Ctrl+V, or drop a PNG file on the fitter. Photoshop's clipboard loses transparency: white around the edges (and a frame's white opening) is made see-through again. Dropped PNG files keep their own." />
        <Segmented size="sm" value={pasteTo} onChange={setPasteTo} options={[{ v: "frame", label: "Frame" }, { v: "door", label: "Door" }]} />
      </div>
      <input ref={frameIn} type="file" accept="image/png,image/webp,image/jpeg" className="hidden" aria-label="Frame painting"
        onChange={(e) => { const f = e.target.files?.[0]; if (f) upload("frame", f); e.target.value = ""; }} />
      <input ref={doorIn} type="file" accept="image/png,image/webp,image/jpeg" className="hidden" aria-label="Door painting"
        onChange={(e) => { const f = e.target.files?.[0]; if (f) upload("door", f); e.target.value = ""; }} />
      {frameUrl && doorUrl && fs && ds ? (
        <>
          <Label icon={Move} text="Fit" tip="Drag the door onto the frame. Swinging: drag the cyan line onto the hinge barrel." />
          <div ref={box} onDragOver={(e) => e.preventDefault()} onDrop={drop(pasteTo)} className="relative w-full overflow-hidden rounded bg-black select-none" style={{ aspectRatio: `${fs.w} / ${fs.h}`, perspective: "900px" }} aria-label="Door fitter">
            <img src={frameUrl} className="absolute inset-0 w-full h-full pointer-events-none" style={{ zIndex: 1 }} draggable={false} alt="frame" />
            <img src={doorUrl} className="absolute cursor-move" style={doorStyle} draggable={false} onPointerDown={drag("door")} alt="door" aria-label="Door painting in the fitter" />
            {L.type === "swing" && (
              <div className="absolute top-0 bottom-0 w-3 -ml-1.5 cursor-ew-resize flex justify-center" style={{ left: `${hingeLeft}%`, zIndex: 3 }}
                onPointerDown={drag("hinge")} title="The hinge: drag it onto the barrel" aria-label="Hinge line">
                <div className="w-px h-full bg-cyan-400 shadow-[0_0_4px_#22d3ee]" />
              </div>
            )}
          </div>
          <Slider icon={Film} label="Open (preview)" min={0} max={1} step={0.01} value={open} onChange={setOpen} onPreview={setOpen} lo="shut" hi="open" />
          <div className="grid grid-cols-3 gap-1">
            <Scrub axis="x" label="X" step={1} pxPerStep={2} value={off[0]} onPreview={(v) => set({ offset: [v, off[1]] }, true)} onChange={(v) => set({ offset: [v, off[1]] })} />
            <Scrub axis="y" label="Y" step={1} pxPerStep={2} value={off[1]} onPreview={(v) => set({ offset: [off[0], v] }, true)} onChange={(v) => set({ offset: [off[0], v] })} />
            {L.type === "swing" && <Scrub label="Hinge" step={1} pxPerStep={2} min={0} max={ds.w} value={hinge} onPreview={(v) => set({ hinge: v }, true)} onChange={(v) => set({ hinge: v })} />}
          </div>
          <Hint>
            {useOld ? `Showing the older paintings ${src.door} and ${src.frame}; uploads are saved as ${names.door} and ${names.frame}. ` : ""}
            Offsets and hinge are in the door painting's pixels. {L.type === "swing" ? `Hinged ${hinge > ds.w / 2 ? "right" : "left"}: it swings toward the camera.` : "It slides behind the frame and out of sight."}
          </Hint>
        </>
      ) : (
        <Hint>Upload a frame painting (with a see-through opening) and a door painting, the same size and in register, to fit and preview the door. Saved as {names.frame} and {names.door}. Without them the game just fades.</Hint>
      )}
    </Section>
  );
}
