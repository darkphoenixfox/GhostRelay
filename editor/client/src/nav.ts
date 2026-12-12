// Leaving a view with unsaved changes (D-062): the open view registers how to
// tell and how to save; App asks it before switching between the map and rooms.
import type { MutableRefObject } from "react";

export interface Guard {
  /** What is unsaved, e.g. "room office", or "" when nothing is. */
  unsaved: () => string;
  /** Saves; false if it failed (the view shows why). */
  save: () => Promise<boolean>;
}
export type GuardRef = MutableRefObject<Guard | null>;

const KEY = "gr.autosave";
export const loadAutoSave = () => localStorage.getItem(KEY) !== "0";
export const storeAutoSave = (on: boolean) => localStorage.setItem(KEY, on ? "1" : "0");
