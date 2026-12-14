// The checks every write passes through (D-058): each takes a value read from
// JSON and the path to it, and returns it typed or throws a SpecError.

export type Vec2 = [number, number];
export type Vec3 = [number, number, number];
export type Poly = Vec2[];

export class SpecError extends Error {}

export const ID_RE = /^[a-z][a-z0-9_]{0,31}$/;

export function fail(path: string, what: string): never {
  throw new SpecError(`${path}: ${what}`);
}

export function num(v: unknown, path: string, lo = -1e4, hi = 1e4): number {
  if (typeof v !== "number" || !Number.isFinite(v) || v < lo || v > hi) fail(path, `expected a number in ${lo}..${hi}`);
  return v;
}

export function int(v: unknown, path: string, lo = -1e6, hi = 1e6): number {
  return Math.round(num(v, path, lo, hi));
}

export function str(v: unknown, path: string, re?: RegExp): string {
  if (typeof v !== "string" || v.length > 200 || (re && !re.test(v))) fail(path, "expected a valid string");
  return v;
}

/** Free text written in the editor, up to `max` characters. */
export function text(v: unknown, path: string, max = 300): string {
  if (typeof v !== "string" || v.length > max) fail(path, `expected text up to ${max} characters`);
  return v;
}

export function vec<N extends 2 | 3>(v: unknown, n: N, path: string, lo = -1e4, hi = 1e4): N extends 2 ? Vec2 : Vec3 {
  if (!Array.isArray(v) || v.length !== n) fail(path, `expected ${n} numbers`);
  return v.map((x, i) => num(x, `${path}[${i}]`, lo, hi)) as never;
}

export function poly(v: unknown, path: string): Poly {
  if (!Array.isArray(v) || v.length < 3 || v.length > 256) fail(path, "expected a polygon of 3+ points");
  return v.map((p, i) => vec(p, 2, `${path}[${i}]`));
}

export function arr(v: unknown, path: string): unknown[] {
  if (v === undefined) return [];
  if (!Array.isArray(v) || v.length > 1000) fail(path, "expected a list");
  return v;
}

export function obj(v: unknown, path: string): Record<string, unknown> {
  if (typeof v !== "object" || v === null || Array.isArray(v)) fail(path, "expected an object");
  return v as Record<string, unknown>;
}

/** Copies the optional keys that are present, checked, in the given order. */
export function opt<T extends object>(out: T, src: Record<string, unknown>, key: string, check: (v: unknown) => unknown): void {
  if (src[key] !== undefined) (out as Record<string, unknown>)[key] = check(src[key]);
}

export const bool = (p: string) => (v: unknown) => {
  if (typeof v !== "boolean") fail(p, "expected true or false");
  return v;
};

export function oneOf<T extends string>(v: unknown, path: string, options: readonly T[]): T {
  if (typeof v !== "string" || !options.includes(v as T)) fail(path, `expected one of ${options.join(", ")}`);
  return v as T;
}
