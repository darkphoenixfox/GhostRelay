import { useEffect, useState } from "react";
import { api, artUrl, assetUrl, type ArtJob, type Files } from "../api";

type Props = { onInstall: (files: Files) => void; id: string; cameras: { id: string }[]; disabled: boolean; files: Files };

export function RoomArt({ onInstall, id, cameras, disabled, files }: Props) {
  const [backup, setBackup] = useState("");
  const [job, setJob] = useState<ArtJob | null>(null);
  const [camera, setCamera] = useState("");
  const [error, setError] = useState("");
  const [local, setLocal] = useState(false);
  const [pending, setPending] = useState(false);
  const [selected, select] = useState("");
  const [split, setSplit] = useState(50);

  useEffect(() => {
    api.me().then(m => setLocal(m.local && !m.clientId)).catch(() => setLocal(false));
  }, []);
  useEffect(() => {
    if (!local || pending) return;
    let live = true;
    let timer: ReturnType<typeof setTimeout>;
    const poll = () => api.art(id).then(result => {
      if (!live) return;
      setJob(result);
      if (result?.running) timer = setTimeout(poll, 2000);
    }).catch(e => { if (live) setError(String(e)); });
    poll();
    return () => { live = false; clearTimeout(timer); };
  }, [local, pending, id, disabled]);

  async function run(mode: ArtJob["mode"]) {
    setPending(true);
    setError("");
    setBackup("");
    select("");
    try { setJob(await api.buildArt(id, mode, camera || undefined)); }
    catch (e) { setError(String(e)); }
    finally { setPending(false); }
  }
  async function install() {
    if (!job || !window.confirm("Replace the installed paintings, depth and doors for " + id + "? Existing files will be backed up.")) return;
    setPending(true);
    setError("");
    try {
      const result = await api.installArt(id,job.key);
      onInstall(result.files);
      setBackup(result.backup);
    } catch (e) { setError(String(e)); }
    finally { setPending(false); }
  }
  if (!local) return null;
  const outputs = job?.files ?? [];
  const file = outputs.includes(selected) ? selected : outputs[0];
  const url = (n: string) => artUrl(id,job!.key,n);
  const frame = file?.replace(/\.png$/, "_frame.png");
  const compare = file?.includes("_paint") && file in files;
  return <section className="rounded border border-zinc-700 bg-zinc-950 p-2 space-y-2">
    <div className="flex items-center gap-2">
      <strong className="text-cyan-300 mr-auto">Blender room art</strong>
      <select className="rounded border border-zinc-700 bg-zinc-900 text-zinc-100 px-1 h-6" aria-label="Build camera" value={camera} onChange={e => setCamera(e.target.value)}>
        <option value="">All cameras</option>
        {cameras.map(c => <option key={c.id} value={c.id}>Camera {c.id}</option>)}
      </select>
      {(["preview","final"] as const).map(mode =>
        <button key={mode} className="btn h-6" disabled={disabled || pending || job?.running}
          onClick={() => run(mode)}>{mode === "preview" ? "Preview" : "Render final"}</button>)}
    </div>
    <p className="text-zinc-400" role="status">{job?.running ? "Rendering " + job.mode + "… You can close this panel." :
      disabled ? "Save the room before rendering." : "Stages the saved room and door portraits. Finals include depth."}</p>
    {(error || job?.error) && <pre className="text-rose-300 whitespace-pre-wrap break-all">{error || job?.error}</pre>}
    {job?.stale && <p className="text-amber-300">Inputs changed. Rebuild before using these files.</p>}
    {job?.warnings.map((w,i) => <p key={i} className="text-amber-300">{w}</p>)}
    {file && <>
      <div className="flex items-center gap-2">
        <select className="min-w-0 flex-1 rounded border border-zinc-700 bg-zinc-900 text-zinc-100 px-1 h-6" aria-label="Build output" value={file} onChange={e => select(e.target.value)}>
          {outputs.filter(n => n.endsWith(".png")).map(n => <option key={n}>{n}</option>)}
        </select>
        <a className="text-cyan-300" href={url(file)} download={file}>PNG</a>
        <a className="text-cyan-300" href={url("room.blend")} download>Blender file</a>
      </div>
      <div className="relative bg-black">
        <img className="w-full max-h-60 object-contain" src={url(file)} alt={file} />
        {outputs.includes(frame) && <img className="absolute inset-0 w-full h-full object-contain" src={url(frame)} alt="" />}
        {compare && <img className="absolute inset-0 w-full h-full object-contain" alt="Current painting"
          style={{clipPath: "inset(0 " + (100-split) + "% 0 0)"}} src={assetUrl("assets/rooms/"+id+"/"+file, files[file])}/>}
      </div>
      {compare && <label className="flex gap-2 items-center">Current<input type="range" min="0" max="100" className="flex-1"
        value={split} onChange={e => setSplit(Number(e.target.value))}/>Build</label>}
      {job?.mode === "final" && cameras.every(c => outputs.includes("cam_"+c.id+"_art_depth.png")) &&
        <button className="btn btn-on h-6" disabled={pending || disabled || job.stale || !!backup} onClick={install}>Install in game</button>}
      {backup && <p className="text-emerald-300 break-all">Installed. Backup saved in {backup}</p>}
      <p className="text-zinc-500 break-all">temp/room-art/{id}/{job?.key}</p>
    </>}
  </section>;
}
