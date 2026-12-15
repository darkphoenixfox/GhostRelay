// The primitives a prop can be (D-188): their names and icons, for the add
// menu, the outliner and the inspector.
import { Box, Circle, Cone, Cylinder, Package, Shapes, TriangleRight } from "lucide-react";
import type { Icon } from "../ui";
import type { Prop, Shape } from "../../../shared/schema.ts";

export const SHAPE_INFO: { v: Shape; label: string; icon: Icon; size: [number, number, number] }[] = [
  { v: "box", label: "Box", icon: Box, size: [1, 1, 1] },
  { v: "cylinder", label: "Cylinder", icon: Cylinder, size: [0.6, 1, 0.6] },
  { v: "sphere", label: "Sphere", icon: Circle, size: [0.8, 0.8, 0.8] },
  { v: "cone", label: "Cone", icon: Cone, size: [0.8, 1, 0.8] },
  { v: "wedge", label: "Wedge (ramp)", icon: TriangleRight, size: [1, 0.6, 1] },
];

export const shapeInfo = (shape?: Shape) => SHAPE_INFO.find((s) => s.v === (shape ?? "box"))!;

/** A prop's icon: a model, a joined prop, or its shape. */
export const propIcon = (p: Prop): Icon => (p.model ? Package : p.parts ? Shapes : shapeInfo(p.shape).icon);
