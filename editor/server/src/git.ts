// Sync with the repo (D-058): the editor's checkout pulls and pushes the room
// and model files it edits. Only those paths are ever committed.
import { execFile } from "node:child_process";
import { promisify } from "node:util";

const run = promisify(execFile);
export const PATHS = ["assets/rooms", "assets/models/props", "assets/models/items"];

async function git(root: string, args: string[]): Promise<string> {
  const { stdout } = await run("git", args, { cwd: root, maxBuffer: 16 << 20 });
  return stdout.trim();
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
  const porcelain = await git(root, ["status", "--porcelain", "--", ...PATHS]);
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
  await git(root, ["add", "--", ...PATHS]);
  const name = author === "local" ? "GhostRelay editor" : author.split("@")[0];
  const email = author === "local" ? "editor@ghostrelay.local" : author;
  await git(root, ["-c", `user.name=${name}`, "-c", `user.email=${email}`, "commit", "-m", message, "--", ...PATHS]);
  await git(root, ["pull", "--rebase"]);
  return git(root, ["push"]);
}
