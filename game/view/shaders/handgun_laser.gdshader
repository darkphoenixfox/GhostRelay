shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;

uniform bool spot = false;

void vertex() {
    // Keep a narrow luminous core legible at distant fixed camera angles.
    vec3 center = (MODELVIEW_MATRIX * vec4(VERTEX.x * (spot ? 0.0 : 1.0), 0., 0., 1.)).xyz;
    float pixel = 2.0 * abs(center.z) / (min(VIEWPORT_SIZE.y, 720.0) * PROJECTION_MATRIX[1][1]);
    if (spot) {
        VERTEX.xy *= max(0.075, 24.0 * pixel);
    } else {
        VERTEX.y *= max(0.012, 9.0 * pixel);
    }
}

void fragment() {
    float r = spot ? length(UV - 0.5) * 2.0 : abs(UV.y - 0.5) * 2.0;
    float core = 1.0 - smoothstep(0.075, 0.24, r);
    float halo = pow(max(1.0 - r, 0.0), 3.0);
    float gain = spot ? 1.0 : exp(-0.28 * UV.x * length(MODEL_MATRIX[0].xyz));
    // The white filament falls off faster than the red halo along the beam.
    ALBEDO = vec3(2.6, 0.004, 0.002) * (halo + core);
    ALBEDO += vec3(0., 1.85, 1.7) * core * gain;
    if (spot) {
        ALBEDO += vec3(2., 0.3, 0.2) * (1.0 - smoothstep(0., 0.14, r));
    }
    ALPHA = gain;
}
