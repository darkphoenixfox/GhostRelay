// A door's sequence (D-053, D-075): its frame and door paintings, how it opens,
// and a visual fitter: drag the door onto the frame, drag the hinge line, and
// scrub "Open" to preview the movement as the game plays it.
import { useEffect, useRef, useState } from "react";
import { ClipboardPaste, DoorClosed, Film, Frame, Move, Scaling, Upload } from "lucide-react";
import { api, assetUrl, pastedImage, type Files } from "../api";
import { ProjectDoor } from "./ProjectDoor";
import { keyWhite } from "./keyWhite";
import { DOOR_TYPES, doorImages, type DoorLook, type DoorType, type Vec2 } from "../../../shared/schema.ts";
import { Hint, Label, Scrub, Section, Segmented, Select, Slider, Toggle } from "../ui";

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
/** A handle's place, kept inside the fitter even when the door's corner is off the frame. */
const pin = (pc: number) => Math.min(100, Math.max(0, pc));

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
  const sc = L.scale ?? 1;   // the door's size over the frame (D-080)
  const set = (patch: Partial<DoorLook>, preview = false) => {
    const n: DoorLook = { ...L, ...patch };
    if (n.offset && !n.offset[0] && !n.offset[1]) delete n.offset;
    if (n.type !== "swing" || !n.push) delete n.push;
    if (n.type !== "swing" || !n.hinge) delete n.hinge;
    if (n.scale === undefined || Math.abs(n.scale - 1) < 1e-4) delete n.scale;
    setLook(n, preview);
  };

  const [open, setOpen] = useState(0);
  // Sizing (D-080) keeps the hinge where it is on the frame (a swinging door
  // grows from its hinge); a sliding door keeps its top-left.
  const hingedRight = !!ds && L.type === "swing" && hinge > ds.w / 2;
  const sizeTo = (to: number, from = { off, sc }): Partial<DoorLook> => {
    const s2 = Math.round(Math.min(10, Math.max(0.1, to)) * 1000) / 1000;
    if (L.type !== "swing") return { scale: s2 };
    const hx = from.off[0] + hinge * from.sc;   // the hinge on the frame, in frame pixels
    return { scale: s2, offset: [Math.round(hx - hinge * s2), from.off[1]] };
  };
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
    if (document.querySelector("[data-paint-cam]:hover")) return;   // pointing at a camera's Paint button: its painting (D-094)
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

  // Dragging in the fitter: the door (offset, frame pixels), the hinge line
  // (door painting pixels) or the door's corner (its size, D-080).
  const box = useRef<HTMLDivElement>(null);
  const drag = (what: "door" | "hinge" | "size") => (e: React.PointerEvent) => {
    if (!fs || !box.current) return;
    e.preventDefault();
    e.stopPropagation();
    const scale = fs.w / box.current.clientWidth;   // frame pixels per screen pixel
    const x0 = e.clientX, y0 = e.clientY;
    const start = { off, hinge, sc };
    let last: Partial<DoorLook> = {};
    const move = (ev: PointerEvent) => {
      const dx = Math.round((ev.clientX - x0) * scale), dy = Math.round((ev.clientY - y0) * scale);
      if (what === "door") last = { offset: [start.off[0] + dx, start.off[1] + dy] };
      else if (what === "hinge") last = { hinge: Math.max(0, Math.min(ds?.w ?? 1e4, Math.round(start.hinge + dx / start.sc))) };
      else if (ds) {
        // The corner along the door's own diagonal: its top-left stays, its proportions too.
        const w0 = ds.w * start.sc;
        const grow = ((hingedRight ? -dx : dx) + dy * (ds.w / ds.h)) / 2;
        last = sizeTo((start.sc * (w0 + grow)) / w0, { off: start.off, sc: start.sc });
      }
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
    hingeLeft = ((off[0] + hinge * sc) / fs.w) * 100;
    const right = hinge > ds.w / 2;
    let transform = "";
    if (L.type === "swing") transform = `rotateY(${(right ? 1 : -1) * (L.push ? -1 : 1) * OPEN_DEG * open}deg)`;
    else if (L.type !== "video") {
      const d = { slide_up: [0, -1], slide_down: [0, 1], slide_left: [-1, 0], slide_right: [1, 0] }[L.type as Exclude<DoorType, "swing" | "video">];
      transform = `translate(${d[0] * 102 * open}%, ${d[1] * 102 * open}%)`;
    }
    doorStyle = {
      left: pc(off[0], fs.w), top: pc(off[1], fs.h), width: pc(ds.w * sc, fs.w), height: pc(ds.h * sc, fs.h),
      transform, transformOrigin: `${(hinge / ds.w) * 100}% 50%`,
      zIndex: L.type === "swing" ? 2 : 0,
      filter: L.type === "swing" ? `brightness(${1 - 0.65 * open})` : undefined,
    };
  }

  return (
    <Section icon={Film} title="Door sequence">
      <Select icon={DoorClosed} label="How it opens" value={L.type} options={DOOR_TYPES.map((t) => ({ v: t.v, label: t.label }))}
        onChange={(v) => set({ type: v as DoorType })} />
      {L.type === "swing" && <Toggle label="Push away from camera" tip="On the return side, reverse the hinge side and switch between push and pull." value={L.push} onChange={(push) => set({ push })} />}
      {L.type === "video" && <VideoDoor room={room} name={names.video} has={names.video in files} length={L.length} onFiles={setFiles} onStatus={onStatus}
        onLength={(length) => set({ length })} />}
      {L.type !== "video" && <>
      {L.type === "swing" && <ProjectDoor key={room+":"+doorId} room={room} id={doorId} files={files} saved={f => {
        setFiles(f);
        set({ offset: [0,0], scale: 1, hinge: hingedRight ? 625 : 95 });
        onStatus("Fitted both layers from the room painting.");
      }} />}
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
          <Label icon={Move} text="Fit" tip="Drag the door onto the frame, and its corner square to size it. Swinging: drag the cyan line onto the hinge barrel." />
          <div className="p-2 rounded bg-zinc-950">
          {/* Images clipped to the frame; handles above, unclipped, so a corner on the edge can be grabbed. */}
          <div ref={box} onDragOver={(e) => e.preventDefault()} onDrop={drop(pasteTo)} className="relative w-full select-none" style={{ aspectRatio: `${fs.w} / ${fs.h}` }} aria-label="Door fitter">
            <div className="absolute inset-0 overflow-hidden bg-black" style={{ perspective: "900px" }}>
              <img src={frameUrl} className="absolute inset-0 w-full h-full pointer-events-none" style={{ zIndex: 1 }} draggable={false} alt="frame" />
              <img src={doorUrl} className="absolute cursor-move" style={doorStyle} draggable={false} onPointerDown={drag("door")} alt="door" aria-label="Door painting in the fitter" />
            </div>
            {open === 0 && (
              <div className={`absolute w-3 h-3 -ml-1.5 -mt-1.5 rounded-sm border border-cyan-300 bg-cyan-500/70 ${hingedRight ? "cursor-nesw-resize" : "cursor-nwse-resize"}`}
                style={{ left: `${pin(((off[0] + (hingedRight ? 0 : ds.w * sc)) / fs.w) * 100)}%`, top: `${pin(((off[1] + ds.h * sc) / fs.h) * 100)}%`, zIndex: 4 }}
                onPointerDown={drag("size")} title="Drag to size the door on the frame" aria-label="Door size handle" />
            )}
            {L.type === "swing" && (
              <div className="absolute top-0 bottom-0 w-3 -ml-1.5 cursor-ew-resize flex justify-center" style={{ left: `${hingeLeft}%`, zIndex: 3 }}
                onPointerDown={drag("hinge")} title="The hinge: drag it onto the barrel" aria-label="Hinge line">
                <div className="w-px h-full bg-cyan-400 shadow-[0_0_4px_#22d3ee]" />
              </div>
            )}
          </div>
          </div>
          <Slider icon={Scaling} label="Door size" tip="The door's size on the frame; 100% is as painted. Or drag the door's corner." min={25} max={200} step={0.5} unit="%"
            value={Math.round(sc * 1000) / 10} onPreview={(v) => set(sizeTo(v / 100), true)} onChange={(v) => set(sizeTo(v / 100))} />
          <Slider icon={Film} label="Open (preview)" min={0} max={1} step={0.01} value={open} onChange={setOpen} onPreview={setOpen} lo="shut" hi="open" />
          <div className="grid grid-cols-3 gap-1">
            <Scrub axis="x" label="X" step={1} pxPerStep={2} value={off[0]} onPreview={(v) => set({ offset: [v, off[1]] }, true)} onChange={(v) => set({ offset: [v, off[1]] })} />
            <Scrub axis="y" label="Y" step={1} pxPerStep={2} value={off[1]} onPreview={(v) => set({ offset: [off[0], v] }, true)} onChange={(v) => set({ offset: [off[0], v] })} />
            {L.type === "swing" && <Scrub label="Hinge" step={1} pxPerStep={2} min={0} max={ds.w} value={hinge} onPreview={(v) => set({ hinge: v }, true)} onChange={(v) => set({ hinge: v })} />}
          </div>
          <Hint>
            {useOld ? `Showing the older paintings ${src.door} and ${src.frame}; uploads are saved as ${names.door} and ${names.frame}. ` : ""}
            X and Y are in the frame painting's pixels, the hinge in the door painting's. {L.type === "swing" ? `Hinged ${hinge > ds.w / 2 ? "right" : "left"}: it swings ${L.push ? "away from" : "toward"} the camera.` : "It slides behind the frame and out of sight."}
          </Hint>
        </>
      ) : (
        <Hint>Upload a frame painting (with a see-through opening) and a door painting, the same size and in register, to fit and preview the door. Saved as {names.frame} and {names.door}. Without them the game just fades.</Hint>
      )}
      </>}
    </Section>
  );
}


/** A filmed door (D-300): door_<id>.ogv, played full screen as you go through this side. */
function VideoDoor({ room, name, has, length, onFiles, onStatus, onLength }: { room: string; name: string; has: boolean; length?: number; onFiles: (f: Files) => void; onStatus: (s: string) => void; onLength: (s: number) => void }) {
  const input = useRef<HTMLInputElement>(null);
  const put = async (f: File) => {
    try {
      onStatus(`Converting the video…`);
      const r = await api.putFile(room, name, f);
      onFiles(r.files);
      if (r.length) onLength(r.length);
      onStatus(`Door video saved as ${name}${r.length ? `, ${r.length} s` : ""}.`);
    } catch (e) {
      onStatus((e as Error).message);
    }
  };
  return (
    <div className="flex flex-col gap-1.5">
      <div className="text-[11px] text-zinc-400">Plays full screen going through this side of the door, its own sound included, as long as it runs ({length ? `${length} s` : "length not known yet: upload it again"}); then the next room. A cinematic on the way in works the same way. The other side has its own video. Any video (MP4, MOV, WebM...): it is converted to Ogg Theora, saved as {name}.</div>
      <button className="btn h-7 justify-center" onClick={() => input.current?.click()}
        onDragOver={(e) => e.preventDefault()} onDrop={(e) => { e.preventDefault(); const f = e.dataTransfer.files[0]; if (f) put(f); }}>
        <Upload size={13} /> {has ? "Replace video…" : "Upload video…"}</button>
      <input ref={input} type="file" accept="video/*,.ogv" className="hidden" aria-label="Door video"
        onChange={(e) => { const f = e.target.files?.[0]; if (f) put(f); e.target.value = ""; }} />
      {has && <video key={name} src={assetUrl(`assets/rooms/${room}/${name}`)} controls className="w-full rounded bg-black" />}
    </div>
  );
}
