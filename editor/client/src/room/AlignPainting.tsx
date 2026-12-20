import { useEffect, useRef, useState, type MouseEvent } from "react";
import { registerPainting, type Pin } from "./registration";

type Point = [number, number];
interface Props {
  camera: string;
  greybox: string;
  onClose: () => void;
  onConfirm: (file: File) => Promise<boolean>;
}

function useLocalImage(blob?: Blob) {
  const [url, setUrl] = useState("");
  useEffect(() => {
    if (!blob) { setUrl(""); return; }
    const local = URL.createObjectURL(blob);
    setUrl(local);
    return () => URL.revokeObjectURL(local);
  }, [blob]);
  return url;
}

export default function AlignPainting({ camera, greybox, onClose, onConfirm }: Props) {
  const dialog = useRef<HTMLDialogElement>(null);
  const [file, setFile] = useState<File>();
  const [pins, setPins] = useState<Pin[]>([]);
  const [pending, setPending] = useState<Point>();
  const [result, setResult] = useState<Blob>();
  const [opacity, setOpacity] = useState(35);
  const [busy, setBusy] = useState("");
  const [error, setError] = useState("");
  const source = useLocalImage(file);
  const preview = useLocalImage(result);

  useEffect(() => {
    const el = dialog.current!;
    el.showModal();
    return () => el.close();
  }, []);

  function undo() {
    if (busy) return;
    setError("");
    setResult(undefined);
    if (pending) setPending(undefined);
    else setPins(pins.slice(0, -1));
  }

  function place(e: MouseEvent<HTMLDivElement>) {
    const r = e.currentTarget.getBoundingClientRect();
    const point: Point = [(e.clientX - r.left) / r.width, (e.clientY - r.top) / r.height];
    setError("");
    if (pending) {
      setPins([...pins, [...pending, ...point]]);
      setPending(undefined);
    } else setPending(point);
  }

  async function render() {
    if (!file) return;
    setBusy("Aligning…");
    setError("");
    try {
      const bitmap = await createImageBitmap(file);
      try { setResult(await registerPainting(bitmap, pins)); }
      finally { bitmap.close(); }
    } catch (e) {
      setError((e as Error).message);
    } finally { setBusy(""); }
  }

  async function save() {
    if (!result) return;
    setBusy("Uploading…");
    setError("");
    try {
      if (await onConfirm(new File([result], `cam_${camera}_paint.png`, { type: "image/png" }))) onClose();
      else setError("Upload failed. Your preview is still available to retry.");
    } finally { setBusy(""); }
  }

  return <dialog ref={dialog} aria-label={`Align painting for camera ${camera}`}
    className="m-auto w-[96vw] max-h-[94vh] overflow-auto rounded-lg bg-zinc-900 text-zinc-200 p-4 border border-zinc-700 backdrop:bg-black/80 text-sm"
    onCancel={e => { e.preventDefault(); if (!busy) onClose(); }}
    onKeyDown={e => {
      e.stopPropagation();
      if ((e.ctrlKey || e.metaKey) && e.key.toLowerCase() === "z") { e.preventDefault(); undo(); }
    }}>
    <div className="flex items-center flex-wrap gap-3">
      <h2 className="font-semibold">Align painting · Camera {camera}</h2>
      <input type="file" aria-label="Choose local painting" accept="image/png,image/jpeg,image/webp" disabled={!!busy}
        className="text-xs file:mr-2 file:px-3 file:py-1 file:bg-zinc-700 file:rounded file:cursor-pointer"
        onChange={e => {
          const next = e.target.files?.[0];
          if (!next) return;
          setFile(next); setPins([]); setPending(undefined); setResult(undefined); setError("");
        }} />
      <button className="btn ml-auto" disabled={!!busy} onClick={onClose}>Cancel</button>
    </div>
    <p className="my-3 text-xs text-zinc-400">Generate final paintings with AI using the greybox framing. Keep walkable space clear and match every edge that can hide a character. Landmarks shift the whole painting together to keep straight edges straight. Regenerate if different areas need different corrections.</p>
    {result ? <>
      <div className="relative mx-auto aspect-video max-w-[115vh] bg-black">
        <img src={preview} alt="Aligned preview" className="absolute inset-0 w-full h-full" />
        <img src={greybox} alt="Greybox overlay" className="absolute inset-0 w-full h-full" style={{ opacity: opacity / 100 }} />
      </div>
      <div className="flex items-center gap-3 flex-wrap mt-3">
        <label className="flex items-center gap-2">Greybox overlay
          <input type="range" min={0} max={100} value={opacity} onChange={e => setOpacity(+e.target.value)} />
          {opacity}%
        </label>
        <button className="btn ml-auto" disabled={!!busy} onClick={() => { setResult(undefined); setError(""); }}>Edit points</button>
        <button className="btn btn-on" disabled={!!busy} onClick={save}>Upload aligned painting · 2560×1440</button>
      </div>
    </> : <>
      <div className="grid gap-3 grid-cols-2">
        {[source, greybox].map((src, side) => {
          const active = !!file && !!pending === !!side && !busy;
          const points: Point[] = pins.map(p => side ? [p[2], p[3]] : [p[0], p[1]]);
          if (!side && pending) points.push(pending);
          return <div key={side}>
            <h3 className={active ? "text-cyan-300" : "text-zinc-400"}>{side ? "2 · Greybox" : "1 · Painting"}</h3>
            <div className={`relative mt-2 aspect-video bg-black rounded ${active ? "cursor-crosshair ring-1 ring-cyan-400" : ""}`}
              onClick={active ? place : undefined}>
              {src && <img src={src} draggable={false} alt={side ? "Target greybox" : "Source painting"}
                className="absolute inset-0 w-full h-full" />}
              {points.map(([x, y], i) => <span key={i} style={{ left: x*100+"%", top: y*100+"%" }}
                className="absolute pointer-events-none -translate-x-1/2 -translate-y-1/2 rounded-full border border-white bg-cyan-950/85 text-white text-[10px] w-4 h-4 grid place-content-center">{i+1}</span>)}
            </div>
          </div>;
        })}
      </div>
      <div className="mt-3 flex gap-2 items-center flex-wrap">
        <span aria-live="polite">{!file ? "Choose a painting to start." : pending ? "Click the same landmark on the greybox." : "Click a corner or edge on the painting. Spread pairs across the frame."}</span>
        <span className="ml-auto">{pins.length} pairs</span>
        <button className="btn" disabled={!!busy || (!pins.length && !pending)} onClick={undo}>Undo</button>
        <button className="btn btn-on" disabled={!!busy || !pins.length || !!pending} onClick={render}>Preview</button>
      </div>
    </>}
    {busy && <p role="status" className="mt-2 text-cyan-300">{busy}</p>}
    {error && <p role="alert" className="mt-2 text-amber-300">{error}</p>}
  </dialog>;
}
