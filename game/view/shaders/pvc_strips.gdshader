shader_type spatial;
render_mode cull_disabled, blend_mix, depth_draw_never;
uniform sampler2D scene : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform sampler2D blood_mask : hint_default_white, filter_linear_mipmap, repeat_disable;
uniform bool blue_vinyl = false;
uniform bool stained = false;
instance uniform float strip_x = 0.0;
varying vec2 vinyl;
uniform float opacity = 1.0;
uniform float frost_px = 10.0;
instance uniform float clearance = 1.0;
instance uniform vec3 joint0 = vec3(0.0);
instance uniform vec3 joint1 = vec3(0.0);
instance uniform vec3 joint2 = vec3(0.0);
instance uniform vec3 joint3 = vec3(0.0);
instance uniform vec3 joint4 = vec3(0.0);
instance uniform vec3 joint5 = vec3(0.0);
instance uniform vec3 joint6 = vec3(0.0);
instance uniform vec3 joint7 = vec3(0.0);

// Gather the clear ward vinyl at the top clip. Keep the heavy decon strips flat.
varying float panel_phase;

float pleat(vec2 uv) {
    float gather = exp(-8.0 * uv.y);
    return (uv.x - 0.5) * (6.28 + 9.0 * gather)
        + sin(uv.y * 5.0 + panel_phase) * 0.53;
}

void vertex() {
    // Rest coordinates keep each fragment of a print on its own moving strip.
    vinyl = vec2(VERTEX.x + strip_x, VERTEX.y);
    panel_phase = MODEL_MATRIX[3].x * 17.0;
    if (opacity < 1.0) {
        float gather = exp(-8.0 * UV.y);
        VERTEX.y -= abs(UV.x - 0.5) * 0.084 * gather;
        VERTEX.z += (0.014 + 0.016 * gather) * sin(pleat(UV));
    }
    // Smooth the eight simulated links across the mesh's 32 vertical spans.
    vec3 points[11] = { -joint0, vec3(0.0), joint0, joint1, joint2, joint3,
                        joint4, joint5, joint6, joint7, 2.0 * joint7 - joint6 };
    float t = clamp(UV.y, 0.0, 1.0) * 8.0;
    int i = min(int(t), 7);
    float f = t - float(i);
    vec3 a = points[i+1];
    vec3 b = points[i+2];
    vec3 m = 0.5 * (b - points[i]);
    vec3 n = 0.5 * (points[i+3] - a);
    vec3 c = 3.0 * (b-a) - 2.0*m - n;
    vec3 d = m + n - 2.0*(b-a);
    VERTEX += a + f*(m + f*(c + f*d));
    vec3 tangent = vec3(0.0,-2.34/8.0,0.0) + m + f*(2.0*c + 3.0*f*d);
    NORMAL.y = -dot(NORMAL.xz, tangent.xz) / min(-0.02, tangent.y);
    NORMAL = normalize(NORMAL);
}

void fragment() {
    float u = UV.x;
    float edge = 1.0 - smoothstep(0.008,0.033,min(u,1.0-u));
    float seam = 1.0 - smoothstep(0.006,0.015,abs(u-0.085));
    float streak = pow(abs(sin(u*33.0+UV.y*1.3)),28.0);
    float hem = smoothstep(0.991,0.999,UV.y);
    float shine = pow(1.0-abs(dot(normalize(NORMAL),VIEW)),2.0);
    // Sample the opaque pass so the painted room and live actors diffuse together.
    float radius = frost_px * VIEWPORT_SIZE.y / 1080.0;
    vec2 shift = NORMAL.xy * radius / VIEWPORT_SIZE;
    vec3 through = textureLod(scene, SCREEN_UV + shift, max(0.0,log2(max(radius,1.0)))).rgb;
    ALBEDO = vec3(0.045,0.075,0.09) * (0.32 + edge + 0.4*hem);
    ROUGHNESS = 0.29 + streak*0.16;
    SPECULAR = 0.48;
    EMISSION = through * vec3(0.76,0.85,0.88) + vec3(0.08,0.15,0.19) *
        (0.6*edge + 0.13*streak + 0.11 + 0.1*seam + 0.2*hem + 0.28*shine);
    if (opacity < 1.0) {
        float wave = pleat(UV);
        float glint = pow(abs(cos(wave + 0.14*sin(wave*5.0+UV.y*14.0))), 34.0);
        float gather = exp(-6.0 * UV.y);
        float soil = smoothstep(0.82,1.04,UV.y + sin(wave*2.0)*0.024);
        vec2 bend = vec2(sin(wave), 0.25*cos(wave)) * radius / VIEWPORT_SIZE;
        vec3 clear = textureLod(scene, SCREEN_UV + bend, log2(max(1.0,radius))).rgb;
        EMISSION = clear * mix(vec3(0.92,0.94,0.91),vec3(0.56,0.44,0.35),soil)
            + vec3(0.15,0.16,0.16) * (0.048 + edge*0.23 + hem*0.17
            + glint*(0.29+gather*1.35) + gather*0.11);
        ALBEDO = vec3(0.014,0.016,0.016);
        if (blue_vinyl) {
            EMISSION = EMISSION * vec3(0.35, 0.72, 1.0)
                + vec3(0.004, 0.042, 0.14) * (0.65 + edge + glint);
            ALBEDO = vec3(0.006, 0.036, 0.095);
        }
        SPECULAR = 0.14;
    }
    if (stained) {
        vec2 uv = vec2(vinyl.x + 0.54, 1.89 - vinyl.y) / 0.98;
        float print_ink = 1.0 - texture(blood_mask, uv).r;
        // Reuse only the spray below the palm for a wider, lower spatter.
        vec2 spray = vec2((vinyl.x + 1.26) / 2.8, 1.04 - vinyl.y / 2.8);
        float drops = (1.0 - texture(blood_mask, spray).r)
            * smoothstep(0.55, 0.64, spray.y) * (1.0 - smoothstep(0.36, 0.44, spray.x));
        float blood = smoothstep(0.04, 0.88, max(print_ink, drops));
        ALBEDO = mix(ALBEDO, vec3(0.115, 0.003, 0.002), blood);
        EMISSION = mix(EMISSION, vec3(0.034, 0.0007, 0.0003), blood);
        ROUGHNESS = mix(ROUGHNESS, 0.55, blood);
        SPECULAR = mix(SPECULAR, 0.15, blood);
    }
    ALPHA = clearance * (0.965 + 0.035*edge) * mix(opacity, 1.0, edge * 0.55);
}
