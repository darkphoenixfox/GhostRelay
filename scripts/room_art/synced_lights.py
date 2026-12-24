"""Translate room_main.gd's OmniLight3D settings to a Cycles point source."""

import bpy
from geometry import loc

# Artistic conversion from game energy to Cycles watts at one metre.
WATTS_PER_UNIT = 62.0
ROOM_LIGHT = 2.2
MAX_ROOM_LIGHTS = 4
DECAY = 0.7


def linear(col):
    return tuple(
        c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4 for c in col
    )


def build(sc, spec, warnings):
    # Keep visible fixtures and displays. Remove preset light objects so
    # their shadows cannot contradict the lights on the live character.
    for obj in list(sc.objects):
        if obj.type == "LIGHT" and obj.get("bounce"):
            obj.data.energy *= spec["environment"].get("brightness", 1)
            continue
        if obj.type == "LIGHT":
            bpy.data.objects.remove(obj, do_unlink=True)
    enabled = 0
    for i, light in enumerate(spec.get("lights", [])):
        reach = light.get("range", 8)
        gain = light.get("energy", 1) * ROOM_LIGHT * (0.5 + 0.053 * reach)
        gain *= spec["environment"].get("brightness", 1)
        if i >= MAX_ROOM_LIGHTS:
            gain *= 0.55
        if gain <= 0 or reach <= 0:
            continue
        enabled += 1
        data = bpy.data.lights.new("Editor · " + light.get("name", str(i + 1)), "POINT")
        obj = bpy.data.objects.new(data.name, data)
        sc.collection.objects.link(obj)
        x, h, z = light["pos"]
        obj.location = loc(x, z, h)
        obj["editor_light"] = i
        obj["range_m"] = reach
        data.color = linear(light.get("color", [1] * 3))
        data.energy = gain * WATTS_PER_UNIT
        data.shadow_soft_size = 0.12
        data.use_shadow = i < MAX_ROOM_LIGHTS
        data.use_nodes = True
        nt = data.node_tree
        nt.nodes.clear()

        def node(kind, x, y):
            n = nt.nodes.new("ShaderNode" + kind)
            n.location = (x, y)
            return n

        def op(kind, a, b, x, y):
            m = node("Math", x, y)
            m.operation = kind
            for sock, value in zip(m.inputs, (a, b)):
                if isinstance(value, (int, float)):
                    sock.default_value = value
                else:
                    nt.links.new(value, sock)
            return m.outputs[0]

        # Godot 4.7 scene_forward_lights_inc.glsl get_omni_attenuation.
        # Cycles already divides by distance squared. Correct the exponent
        # and attenuate to zero at the same finite radius as the game.
        dist = node("LightPath", -1150, 30).outputs["Ray Length"]
        norm = op("DIVIDE", dist, reach, -920, 100)
        quartic = op("POWER", norm, 4, -740, 100)
        edge = op("SUBTRACT", 1, quartic, -560, 100)
        window = op("MAXIMUM", edge, 0, -380, 100)
        mask = op("MULTIPLY", window, window, -200, 100)
        compensation = op("POWER", dist, 2 - DECAY, -200, -110)
        strength = op("MULTIPLY", mask, compensation, 0, 80)
        emit = node("Emission", 180, 80)
        nt.links.new(strength, emit.inputs["Strength"])
        nt.links.new(emit.outputs[0], node("OutputLight", 390, 80).inputs[0])
    if not enabled:
        warnings.append(
            "Synced lighting needs an editor light with positive energy and range."
        )
