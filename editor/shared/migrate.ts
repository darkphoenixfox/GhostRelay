// Rooms saved before D-152 kept their mechanics on the things themselves: a
// door's `lock` and `needs`, an item's `mode`, `read`, `holds`, `lock`, `needs`,
// `effects` and `look`. This turns such a spec into the D-152 structure: items
// that only stood there become 3D meshes, and everything that happened becomes
// events. A spec already in the new structure comes back unchanged.
type J = Record<string, any>;

const OLD_ITEM_KEYS = ["mode", "read", "holds", "lock", "needs", "effects", "look"];
/** Item kinds of before D-152 that were never carried: they are mesh types now. */
const MESH_KINDS = ["glass_phone", "armor_case"];

export function isOldSpec(spec: J): boolean {
  return (spec.doors ?? []).some((d: J) => d.lock !== undefined || d.needs !== undefined)
    || (spec.items ?? []).some((it: J) => OLD_ITEM_KEYS.some((k) => it[k] !== undefined) || MESH_KINDS.includes(it.kind))
    || (spec.props ?? []).some((p: J) => p.interact !== undefined)
    || spec.enemy_areas !== undefined;
}

const cond = (n: J): J =>
  n.kind === "armor" ? { is: "has", item: "armor", count: 1 }
    : n.kind === "flag" ? { is: "var", var: n.flag, op: ">=", value: 1 }
      : { is: "has", item: n.item, count: 1 };

const action = (e: J): J =>
  e.kind === "armor" ? { do: e.on === false ? "take" : "give", item: "armor", count: 1 }
    : e.kind === "flag" ? { do: "set", var: e.flag, value: 1 }
      : e.kind === "unlock" ? { do: "unlock", door: e.door, room: e.room ?? "" }
        : e.kind === "picture" ? { do: "cinematic", cinematic: e.image }
          : { do: "message", text: e.text ?? "", arg: "" };

export function migrateSpec(raw: unknown): unknown {
  if (typeof raw !== "object" || raw === null || Array.isArray(raw) || !isOldSpec(raw as J)) return raw;
  const spec: J = structuredClone(raw);
  const events: J[] = [...(spec.events ?? [])];
  const panels: J = { ...(spec.panels ?? {}) };
  const meshes: J[] = [...(spec.meshes ?? [])];
  const taken = new Set<string>(meshes.map((m) => m.id));
  const unique = (base: string) => {
    let id = base, n = 2;
    while (taken.has(id)) id = `${base}_${n++}`;
    taken.add(id);
    return id;
  };
  // What kept her from using it at all, checked first (D-124's conditions).
  const needs = (list: J[] | undefined, what: string, id: string) => {
    for (const n of list ?? []) {
      events.push({ when: { on: "interact", what, id }, if: [{ ...cond(n), not: true }], do: [{ do: "message", text: n.say || "NEEDS_DEFAULT", arg: "" }, { do: "stop" }] });
    }
  };

  spec.doors = (spec.doors ?? []).map((d: J) => {
    const { lock, needs: dn, ...door } = d;
    needs(dn, "door", d.id);
    if (lock?.kind === "pin") {
      door.locked = true;
      const pad = `${d.id}_pad`;
      panels[pad] = { type: "keypad", code: String(lock.code) };
      events.push({ when: { on: "interact", what: "door", id: d.id }, if: [{ is: "state", what: "door", id: d.id, state: "locked" }], do: [{ do: "panel", panel: pad }] });
      events.push({ when: { on: "panel_solved", panel: pad }, do: [{ do: "unlock", door: d.id, room: "" }, { do: "message", text: "LOCK_OPEN", arg: "" }] });
    } else if (lock?.kind === "item") {
      door.locked = true;
      const locked = { is: "state", what: "door", id: d.id, state: "locked" };
      events.push({ when: { on: "interact", what: "door", id: d.id }, if: [locked, { is: "has", item: lock.item, count: 1 }],
        do: [{ do: "unlock", door: d.id, room: "" }, { do: "message", text: "LOCK_USED", arg: lock.item }, { do: "stop" }] });
      events.push({ when: { on: "interact", what: "door", id: d.id }, if: [locked], do: [{ do: "message", text: "LOCK_NEEDS", arg: lock.item }, { do: "stop" }] });
    }
    return door;
  });

  const items: J[] = [];
  for (const it of spec.items ?? []) {
    const fx: J[] = (it.effects ?? []).map(action);
    const stays = it.mode === "interact" || it.holds !== undefined || it.lock !== undefined || MESH_KINDS.includes(it.kind);
    if (!stays) {
      const plain: J = {
        kind: it.kind, pos: it.pos, ...(it.yaw !== undefined ? { yaw: it.yaw } : {}),
        ...(it.scale !== undefined ? { scale: it.scale } : {}),
      };
      if (it.needs?.length || fx.length) {
        plain.id = it.id ?? unique(it.kind);
        needs(it.needs, "item", plain.id);
        if (fx.length) events.push({ when: { on: "pickup", item: plain.id }, do: fx });
      } else if (it.id) plain.id = it.id;
      items.push(plain);
      continue;
    }
    // It stays where it is: a 3D mesh. Shut, open, empty are its states.
    const id = unique(it.kind);
    const mesh: J = { id, type: it.kind, pos: it.pos, ...(it.yaw !== undefined ? { yaw: it.yaw } : {}) };
    const me = { on: "interact", what: "mesh", id };
    const is = (state: string) => ({ is: "state", what: "mesh", id, state });
    const to = (state: string) => ({ do: "state", mesh: id, state, room: "" });
    needs(it.needs, "mesh", id);
    const inside: J[] = it.holds !== undefined
      ? [to("open"), { do: "offer", item: it.holds }, to("empty"), ...fx]
      : [to("open"), { do: "read", text: it.read ?? "", note: true }, ...fx];
    if (it.lock !== undefined) {
      mesh.state = "closed";
      if (it.lock.kind === "item") {
        events.push({ when: me, if: [is("closed"), { is: "has", item: it.lock.item, count: 1 }], do: [to("open"), { do: "message", text: "LOCK_USED_BOX", arg: it.lock.item }, { do: "stop" }] });
        events.push({ when: me, if: [is("closed")], do: [{ do: "message", text: "LOCK_NEEDS_BOX", arg: it.lock.item }, { do: "stop" }] });
      } else {
        const pad = `${id}_pad`;
        panels[pad] = { type: "keypad", code: String(it.lock.code) };
        events.push({ when: me, if: [is("closed")], do: [{ do: "panel", panel: pad }] });
        events.push({ when: { on: "panel_solved", panel: pad }, do: inside });
      }
    }
    if (it.holds !== undefined) {
      if (it.lock === undefined) mesh.state = "open";
      events.push({ when: me, if: [is("open")], do: inside.slice(1) });
      events.push({ when: me, if: [is("empty")], do: [{ do: "read", text: "CONTAINER_EMPTY", note: false }] });
    } else if (it.lock !== undefined) {
      events.push({ when: me, if: [is("open")], do: inside.slice(1) });
    } else if (it.mode === "interact" || fx.length) {
      events.push({ when: me, do: [{ do: "read", text: it.read ?? "", note: true }, ...fx] });
    }
    meshes.push(mesh);
  }
  if (spec.items !== undefined || items.length) spec.items = items;
  if (meshes.length) spec.meshes = meshes;
  if (events.length) spec.events = events;
  if (Object.keys(panels).length) spec.panels = panels;
  spec.props = spec.props?.map((p: J) => {
    const { interact: _gone, ...rest } = p;
    return rest;
  });
  if (spec.props === undefined) delete spec.props;
  delete spec.enemy_areas;   // D-058's random areas are gone: an enemy spawn has its own patrol area now
  return spec;
}
