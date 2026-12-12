// Sync with the repo (D-058): the editor's checkout pulls and pushes the room
// and model files it edits. Only those paths are ever committed.
import { execFile } from "node:child_process";
import fs from "node:fs";
import path from "node:path";
import { promisify } from "node:util";

const run = promisify(execFile);
export const PATHS = ["assets/rooms", "assets/models/props", "assets/models/items"];

/** The editor's paths that exist in this checkout: git refuses a command
 *  naming a path that doesn't (D-083: no prop model uploaded yet). */
const paths = (root: string) => PATHS.filter((p) => fs.existsSync(path.join(root, p)));

async function git(root: string, args: string[]): Promise<string> {
  try {
    const { stdout } = await run("git", args, { cwd: root, maxBuffer: 16 << 20 });
    return stdout.trim();
  } catch (e) {
    // Show git's own words, not just "Command failed".
    const err = e as { stderr?: string; stdout?: string; message: string };
    const said = `${err.stderr ?? ""}\n${err.stdout ?? ""}`.trim();
    throw new Error(`git ${args.filter((a) => !a.startsWith("user.")).slice(0, 3).join(" ")}: ${said || err.message}`);
  }
}

export interface GitStatus {
  branch: string;
  ahead: number;
  behind: number;
  changed: string[];   // editor paths with changes, `git status --porcelain` lines
}

export async function status(root: string, fetch = false): Promise<GitStatus> {
  if (fetch) await git(root, ["fetch", "--quiet"]).catch(() => "");
  const branch = await git(root, ["rev-parse", "--abbrev-ref", "HEAD"]);
  let ahead = 0;
  let behind = 0;
  try {
    const counts = await git(root, ["rev-list", "--left-right", "--count", "HEAD...@{upstream}"]);
    [ahead, behind] = counts.split(/\s+/).map(Number);
  } catch {
    /* no upstream */
  }
  const porcelain = await git(root, ["status", "--porcelain", "--", ...paths(root)]);
  return { branch, ahead, behind, changed: porcelain ? porcelain.split("\n") : [] };
}

export async function pull(root: string): Promise<string> {
  // Local edits stay put: stash them over the pull, then put them back.
  return git(root, ["pull", "--rebase", "--autostash"]);
}

/** Commits the editor's paths as `author` and pushes (pulling first). */
export async function commitAndPush(root: string, message: string, author: string): Promise<string> {
  const st = await status(root);
  if (st.changed.length === 0) return "nothing to commit";
  const p = paths(root);
  await git(root, ["add", "--", ...p]);
  const name = author === "local" ? "GhostRelay editor" : author.split("@")[0];
  const email = author === "local" ? "editor@ghostrelay.local" : author;
  await git(root, ["-c", `user.name=${name}`, "-c", `user.email=${email}`, "commit", "-m", message, "--", ...p]);
  await git(root, ["pull", "--rebase", "--autostash"]);   // other local changes stay put
  return git(root, ["push"]);
}
