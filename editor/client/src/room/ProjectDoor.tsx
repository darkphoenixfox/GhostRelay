import { useRef, useState } from "react";
import { api, assetUrl, type Files } from "../api";
import { doorImages, type Vec2 } from "../../../shared/schema.ts";
import { WIDTH, HEIGHT, projectDoor, type Quad } from "../../../shared/doorProjection.ts";

const parts = ["door leaf", "left jamb", "right jamb", "top bar"];
const corners = ["top left", "top right", "bottom right", "bottom left"];

function layer(pixels: Uint8ClampedArray) {
  const c = document.createElement("canvas");
  c.width = WIDTH;
  c.height = HEIGHT;
  const g = c.getContext("2d")!;
  const image = g.createImageData(WIDTH, HEIGHT);
  image.data.set(pixels);
  g.putImageData(image, 0, 0);
  return c;
}

const png = (c: HTMLCanvasElement) => new Promise<Blob>((ok, fail) =>
  c.toBlob(b => b ? ok(b) : fail(new Error("Cannot encode door painting")), "image/png"));

export function ProjectDoor({room, id, files, saved}: {
  room: string; id: string; files: Files; saved: (files: Files) => void;
}) {
  const paintings = Object.keys(files).filter(f => /^cam_\w+_paint\.png$/.test(f));
  const dialog = useRef<HTMLDialogElement>(null);
  const source = useRef<HTMLImageElement>(null);
  const [file, choose] = useState("");
  const [points, mark] = useState<Vec2[]>([]);
  const [preview, show] = useState("");
  const [error, report] = useState("");
  const [busy, saving] = useState(false);
  const layers = useRef<ReturnType<typeof projectDoor> | null>(null);
  if (!paintings.length) return null;

  function update(p: Vec2[]) {
    mark(p);
    show("");
    report("");
    if (p.length !== 16) return;
    try {
      const src = source.current!;
      const c = document.createElement("canvas");
      const w = c.width = src.naturalWidth, h = c.height = src.naturalHeight;
      const g = c.getContext("2d")!;
      g.drawImage(src, 0, 0);
      const quad = (start: number) => p.slice(start, start+4) as Quad;
      const result = projectDoor(g.getImageData(0,0,w,h).data,w,h,
        {leaf:quad(0), left:quad(4), right:quad(8), lamp:quad(12)});
      layers.current = result;
      const composite = layer(result.frame);
      composite.getContext("2d")!.drawImage(layer(result.door),0,0);
      show(composite.toDataURL());
    } catch (e) { report((e as Error).message); }
  }

  async function save() {
    if (!layers.current || !preview) return;
    saving(true);
    try {
      const names = doorImages(id);
      const {door,frame} = layers.current;
      const blobs = await Promise.all([png(layer(door)),png(layer(frame))]);
      await api.putFile(room,names.frame,blobs[1]);
      saved((await api.putFile(room,names.door,blobs[0])).files);
      dialog.current?.close();
    } catch (e) { report((e as Error).message); }
    finally { saving(false); }
  }

  return <>
    <button className="btn h-7 justify-center" onClick={() => {
      choose(paintings[0]); update([]); dialog.current?.showModal();
    }}>Fit from room painting…</button>
    <dialog ref={dialog} onCancel={e => { if (busy) e.preventDefault(); }}
      className="m-auto rounded-lg bg-zinc-900 text-zinc-100 p-4 backdrop:bg-black/75 w-[94vw]">
      <div className="flex items-center gap-3 mb-3 flex-wrap">
        <select aria-label="Source painting" className="bg-zinc-800 p-1" value={file} disabled={busy}
          onChange={e => { choose(e.target.value); update([]); }}>
          {paintings.map(f => <option key={f}>{f}</option>)}
        </select>
        <strong>{points.length < 16 ? `Click the ${corners[points.length%4]} of the ${parts[Math.floor(points.length/4)]} (${points.length+1}/16)` : "Check the door and frame"}</strong>
        <button className="btn" disabled={busy || !points.length} onClick={() => update(points.slice(0,-1))}>Undo point</button>
        <button className="btn" disabled={busy} onClick={() => update([])}>Reset</button>
        <button className="btn" disabled={busy || !preview} onClick={save}>Replace both paintings</button>
        <button className="btn" disabled={busy} onClick={() => dialog.current?.close()}>Cancel</button>
      </div>
      {error && <p role="alert" className="text-red-300">{error}</p>}
      <div className="overflow-auto max-h-[72vh] bg-black">
        {preview ? <img src={preview} alt="Fitted door" className="mx-auto max-h-[68vh]" /> :
          <div className="relative w-max">
            {file && <img key={file} ref={source} alt="Room painting" draggable={false}
              className="block max-w-none cursor-crosshair" src={assetUrl(`assets/rooms/${room}/${file}`,files[file])}
              onClick={e => {
                if (points.length >= 16) return;
                const r = e.currentTarget.getBoundingClientRect();
                update([...points,[Math.floor((e.clientX-r.left)*e.currentTarget.naturalWidth/r.width),
                  Math.floor((e.clientY-r.top)*e.currentTarget.naturalHeight/r.height)]]);
              }} />}
            {points.map(([x,y],i) => <span key={i} className="absolute pointer-events-none rounded-full border border-white h-2 w-2 -ml-1 -mt-1"
              style={{left:x,top:y,background:["cyan","orange","lime","violet"][Math.floor(i/4)]}} />)}
          </div>}
      </div>
    </dialog>
  </>;
}
