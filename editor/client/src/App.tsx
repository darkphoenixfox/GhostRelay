import { useCallback, useEffect, useRef, useState } from "react";
import { BrickWall, ChevronDown, Library as LibraryIcon, LogOut, Map as MapIcon, Save, TriangleAlert } from "lucide-react";
import CombatView from "./CombatView";
import LibraryView from "./LibraryView";
import { api, type Me } from "./api";
import Login from "./Login";
import WorldMapView from "./WorldMap";
import RoomEditor from "./room/RoomEditor";
import SyncBar from "./SyncBar";
import { loadAutoSave, storeAutoSave, type Guard } from "./nav";
import { Toggle } from "./ui";

/** The Library screen's place in the room state and in the address (#library). */
const COMBAT = "@combat";
const LIBRARY = "@library";
const roomInHash = () => (location.hash === "#combat" ? COMBAT : location.hash === "#library" ? LIBRARY : new URLSearchParams(location.hash.slice(1)).get("room"));
const hashOf = (room: string | null) => (room === COMBAT ? "#combat" : room === LIBRARY ? "#library" : room ? `#room=${room}` : "");

/** The page: sign-in gate, then the world map or one room's editor. The room
 *  open is in the URL hash (#room=office) so a reload stays put. Switching
 *  between the map and rooms saves first (auto-save, D-062), or asks. */
export default function App() {
  const [me, setMe] = useState<Me | null>(null);
  const [room, setRoom] = useState<string | null>(roomInHash);
  const [syncTick, setSyncTick] = useState(0);
  const [autoSave, setAutoSave] = useState(loadAutoSave);
  const [ask, setAsk] = useState<{ to: string | null; what: string; failed?: boolean } | null>(null);
  const [busy, setBusy] = useState(false);
  const [rooms, setRooms] = useState<string[]>([]);
  const guard = useRef<Guard | null>(null);
  // A second navigation click during a slow save changes the destination,
  // without starting another write or discarding edits.
  const pending = useRef<{ to: string | null } | null>(null);
  const roomRef = useRef(room);
  roomRef.current = room;

  useEffect(() => {
    api.me().then(setMe).catch(() => setMe({ user: null, local: false, clientId: "" }));
  }, []);

  /** Opens a room (or the map, null), saving or asking about unsaved changes first. */
  const navigate = useCallback(async (to: string | null, confirmed = false) => {
    if (pending.current) {
      pending.current.to = to;
      return;
    }
    const from = roomRef.current;
    const putBack = () => history.replaceState(null, "", hashOf(from) || location.pathname);
    if (to === from) return putBack();
    const what = guard.current?.unsaved() ?? "";
    if (what) {
      if (!confirmed && !loadAutoSave()) {
        putBack();
        setAsk({ to, what });
        return;
      }
      const request = { to };
      pending.current = request;
      setBusy(true);
      setAsk(null);
      let ok = false;
      try {
        ok = await guard.current!.save();
      } catch (error) {
        console.error("Navigation save failed", error);
      } finally {
        pending.current = null;
        setBusy(false);
      }
      to = request.to;
      if (to === from) return putBack();
      if (!ok) {   // the view says why it couldn't save; the click must not just do nothing
        putBack();
        setAsk({ to, what, failed: true });
        return;
      }
    }
    setAsk(null);
    setRoom(to);
  }, []);

  const go = useCallback((to: string | null) => navigate(to), [navigate]);

  useEffect(() => {
    const onHash = () => go(roomInHash());   // back/forward, or a typed URL
    window.addEventListener("hashchange", onHash);
    return () => window.removeEventListener("hashchange", onHash);
  }, [go]);

  useEffect(() => {
    const h = hashOf(room);
    if (location.hash !== h) history.replaceState(null, "", h || location.pathname);
  }, [room]);

  const changed = useCallback(() => setSyncTick((t) => t + 1), []);

  // The rooms for the header's room picker: reloaded when something is saved (rooms come and go on the map).
  useEffect(() => {
    if (me?.user) api.rooms().then(setRooms).catch(() => {});
  }, [me?.user, syncTick, room]);

  if (!me) return <div className="p-6 text-sm text-zinc-500">Loading…</div>;
  if (!me.user) return <Login clientId={me.clientId} onIn={(user) => setMe({ ...me, user })} />;

  return (
    <div className="h-full flex flex-col">
      <header className="relative z-30 flex items-center gap-3 px-3 h-10 border-b border-zinc-800 bg-zinc-900 shrink-0">
        <span className="font-bold tracking-widest text-cyan-400 text-sm">GHOST RELAY</span>
        <span className="text-xs text-zinc-500">design editor</span>
        <nav aria-label="Editor views" className="flex shrink-0 gap-0.5">
        <button className={`btn ${room ? "" : "btn-on"}`} onClick={() => go(null)}>
          <MapIcon size={14} /> Map
        </button>
        <button className={`btn ${room === LIBRARY ? "btn-on" : ""}`} onClick={() => go(LIBRARY)} title="Item, mesh and enemy types, cinematics, panels and the game's global events">
          <LibraryIcon size={14} /> Library
        </button>
        <button className={`btn ${room === COMBAT ? "btn-on" : ""}`} onClick={() => go(COMBAT)}>Combat</button>
        </nav>
        <label className="relative flex items-center gap-1.5 h-7 pl-2 pr-6 rounded border border-zinc-700 bg-zinc-950 hover:border-zinc-500 text-xs text-zinc-300 focus-within:border-cyan-500" title="Open a room">
          <BrickWall size={13} className="text-cyan-400" />
          <span className="text-zinc-500">Room</span>
          <select aria-label="Room" disabled={busy} className="appearance-none bg-transparent font-semibold text-zinc-100 outline-none cursor-pointer pr-1"
            value={room === COMBAT || room === LIBRARY ? "" : room ?? ""} onChange={(e) => go(e.target.value || null)}>
            {(!room || room === COMBAT || room === LIBRARY) && <option value="">choose…</option>}
            {room && room !== COMBAT && room !== LIBRARY && !rooms.includes(room) && <option value={room}>{room}</option>}
            {rooms.map((r) => <option key={r} value={r} className="bg-zinc-900">{r}</option>)}
          </select>
          <ChevronDown size={12} className="absolute right-1.5 text-zinc-500 pointer-events-none" />
        </label>
        {busy && <span role="status" className="text-xs text-cyan-300">Saving…</span>}
        <div className="flex-1" />
        <Toggle icon={Save} label="Auto-save" tip="Save changes when switching between the map and rooms" value={autoSave}
          onChange={(on) => {
            storeAutoSave(on);
            setAutoSave(on);
          }} />
        <SyncBar tick={syncTick} />
        <span className="text-xs text-zinc-500">{me.user === "local" ? "this PC" : me.user}</span>
        {me.user !== "local" && (
          <button className="btn" title="Sign out" onClick={() => api.logout().then(() => setMe({ ...me, user: null }))}>
            <LogOut size={14} />
          </button>
        )}
      </header>
      <main aria-busy={busy} className={`flex-1 min-h-0 relative ${busy ? "pointer-events-none" : ""}`}>
        {room === COMBAT ? (
          <CombatView guard={guard} />
        ) : room === LIBRARY ? (
          <LibraryView guard={guard} onSaved={changed} />
        ) : room ? (
          <RoomEditor key={room} id={room} onSaved={changed} onOpenRoom={go} guard={guard} />
        ) : (
          <WorldMapView onOpen={go} onChanged={changed} guard={guard} autoSave={autoSave} />
        )}
        {ask && (
          <div className="absolute inset-0 bg-black/50 flex items-center justify-center z-20">
            <div role="dialog" aria-label="Unsaved changes" className="w-96 rounded-lg border border-zinc-700 bg-zinc-900 shadow-2xl p-4 text-sm">
              <div className="flex items-center gap-2 font-semibold text-zinc-100">
                <TriangleAlert size={16} className="text-amber-400" /> Unsaved changes
              </div>
              <p className="mt-2 text-zinc-400 text-xs">
                {ask.what[0].toUpperCase() + ask.what.slice(1)} has changes that {ask.failed ? "could not be saved: the message in the view says why. Stay to fix them, or discard them and open" : "aren't saved. Save them before opening"} {ask.to === LIBRARY ? "the Library" : ask.to === COMBAT ? "Combat" : ask.to ? `room ${ask.to}` : "the map"}{ask.failed ? "." : "?"}
              </p>
              <div className="mt-4 flex justify-end gap-2">
                <button className="btn" onClick={() => setAsk(null)}>Stay</button>
                <button className="btn btn-warn" onClick={() => {
                  setAsk(null);
                  setRoom(ask.to);
                }}>Discard</button>
                {!ask.failed && <button className="btn btn-on" disabled={busy} onClick={() => navigate(ask.to, true)}>Save</button>}
              </div>
            </div>
          </div>
        )}
      </main>
    </div>
  );
}
