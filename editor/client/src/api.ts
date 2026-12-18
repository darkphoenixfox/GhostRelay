// The editor server's API (server/src/index.ts).
import type { RoomSpec, WorldMap } from "../../shared/schema.ts";
import type { Library } from "../../shared/library.ts";

const BASE = ((import.meta as { env?: { BASE_URL?: string } }).env?.BASE_URL ?? "/") + "api/";   // (no Vite under the tests)

async function call<T>(method: string, route: string, body?: unknown, raw?: Blob | ArrayBuffer): Promise<T> {
  const res = await fetch(BASE + route, {
    method,
    credentials: "same-origin",
    headers: raw ? { "Content-Type": "application/octet-stream" } : body !== undefined ? { "Content-Type": "application/json" } : {},
    body: raw ?? (body !== undefined ? JSON.stringify(body) : undefined),
  });
  const data = await res.json().catch(() => ({}));
  if (!res.ok) throw new Error((data as { error?: string }).error ?? `${res.status}`);
  return data as T;
}

export interface Me { user: string | null; local: boolean; clientId: string; root?: string }
export interface GitStatus { branch: string; ahead: number; behind: number; changed: string[] }
export type Files = Record<string, number>;
export interface Media { scenes: string[]; sounds: string[]; music: string[] }

import type { Tuning } from "../../shared/combat.ts";

export const api = {
  combat: () => call<Tuning>("GET", "combat"),
  saveCombat: (data: Tuning) => call<Tuning>("PUT", "combat", data),
  me: () => call<Me>("GET", "me"),
  login: (credential: string) => call<{ user: string }>("POST", "login", { credential }),
  logout: () => call("POST", "logout", {}),
  rooms: () => call<string[]>("GET", "rooms"),
  room: (id: string) => call<{ spec: RoomSpec; files: Files; renders: Record<string, string> }>("GET", `rooms/${id}`),
  /** D-310: `rendering`, the cameras Blender re-renders now; `stale`, painted cameras whose layout changed. */
  saveRoom: (spec: RoomSpec) => call<{ spec: RoomSpec; rendering: string[]; stale: string[]; renders: Record<string, string> }>("PUT", `rooms/${spec.id}`, spec),
  renders: (id: string) => call<{ rendering: string[]; error?: string; renders: Record<string, string>; files: Files }>("GET", `rooms/${id}/renders`),
  deleteRoom: (id: string) => call("DELETE", `rooms/${id}`),
  renameRoom: (id: string, to: string) => call("POST", `rooms/${id}/rename`, { to }),
  putFile: (id: string, name: string, data: Blob) => call<{ files: Files; length?: number }>("PUT", `rooms/${id}/files/${name}`, undefined, data),
  deleteFile: (id: string, name: string) => call<{ files: Files }>("DELETE", `rooms/${id}/files/${name}`),
  world: () => call<WorldMap>("GET", "world"),
  saveWorld: (w: WorldMap) => call<WorldMap>("PUT", "world", w),
  library: () => call<Library>("GET", "library"),
  saveLibrary: (l: Library) => call<Library>("PUT", "library", l),
  media: () => call<Media>("GET", "media"),
  putScene: (name: string, data: Blob) => call<{ file: string }>("PUT", `scenes/${name}`, undefined, data),
  models: () => call<string[]>("GET", "models"),
  putModel: (name: string, data: Blob, folder?: "props" | "items") => call<{ path: string }>("PUT", folder ? `models/${folder}/${name}` : `models/${name}`, undefined, data),
  gitStatus: () => call<GitStatus>("GET", "git/status"),
  pull: () => call<{ out: string }>("POST", "git/pull", {}),
  push: (message: string) => call<{ out: string }>("POST", "git/push", { message }),
};

/** A URL for a file under assets/ (backdrops, models), cache-busted by `v`. */
export function assetUrl(path: string, v?: number): string {
  return `${BASE}asset?path=${encodeURIComponent(path)}${v ? `&v=${Math.round(v)}` : ""}`;
}

/** A path-style URL for a file under assets/ (D-067): relative references inside it (a .gltf's .bin) resolve. */
export const assetFileUrl = (path: string) => `${BASE}files/${path.split("/").map(encodeURIComponent).join("/")}`;

/** An image pasted with Ctrl+V (D-078), or null: text pastes are left alone. */
export function pastedImage(e: ClipboardEvent): File | null {
  for (const it of Array.from(e.clipboardData?.items ?? [])) {
    if (it.kind === "file" && it.type.startsWith("image/")) {
      const f = it.getAsFile();
      if (f) return new File([f], f.name || "pasted.png", { type: f.type });
    }
  }
  return null;
}
