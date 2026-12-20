// Painted room panorama, projected onto the polished plates of an Alter Ego.
// Preserve the lit base, including its normal map, between reflections.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back;

uniform sampler2D albedo_tex : source_color, hint_default_black;
uniform sampler2D metal_tex : hint_default_black;
uniform sampler2D env : source_color, repeat_enable, filter_linear, hint_default_black;
uniform float strength = 0.6;
uniform bool has_room = false;
uniform bool gold = false;

void fragment() {
	vec3 base = texture(albedo_tex, UV).rgb;
	vec2 rm = texture(metal_tex, UV).gb;
	float brightest = max(base.r, max(base.g, base.b));
	float chroma = brightest - min(base.r, min(base.g, base.b));
	// Exclude dyed straps, near-black joints, hair and the non-metal suit.
	float mask = smoothstep(0.35, 0.75, rm.y) * smoothstep(0.002, 0.025, brightest);
	if (gold) {
		// Uber's inherited metal map also marks skin and red panels.
		// Select warm yellow plates by channel ratios in linear light.
		vec3 hue = base / max(brightest, 0.001);
		mask *= smoothstep(0.32, 0.54, hue.g) * smoothstep(0.07, 0.23, hue.g - hue.b);
		mask *= smoothstep(0.01, 0.12, hue.r - hue.g);
	} else {
		mask *= 1.0 - smoothstep(0.12, 0.38, chroma);
	}
	mask *= 1.0 - smoothstep(0.48, 0.9, rm.x);
	vec3 n = normalize(NORMAL);
	vec3 r = mat3(INV_VIEW_MATRIX) * reflect(-VIEW, n);
	// The paintings cover the horizon best. Stretch their lit band over curved plates.
	vec2 uv = vec2(atan(r.x, -r.z) / TAU + 0.5, 0.5 - asin(clamp(r.y, -1.0, 1.0)) * 0.21);
	vec3 room = texture(env, uv).rgb;
	// Recover a strip of ceiling light above the dark wall line, even in
	// directions where the panorama has only the painting's average colour.
	float overhead = smoothstep(0.18, 0.29, r.y) * (1.0 - smoothstep(0.38, 0.86, r.y));
	float floor_bounce = 1.0 - smoothstep(-0.88, -0.22, r.y);
	vec3 reflection = pow(room * 5.8, vec3(1.7)) + room * (14.0 * overhead + 3.2 * floor_bounce);
	float rim = pow(1.0 - clamp(dot(n, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = min(reflection + 6.0 * rim * room, vec3(2.3));
	// Keep the room's light/dark pattern. Warm lights should not turn silver into brass.
	vec3 neutral = vec3(dot(ALBEDO, vec3(0.213, 0.715, 0.072)));
	if (gold) {
		ALBEDO = mix(ALBEDO, neutral, 0.55) * vec3(1.24, 0.76, 0.25) + base * 0.13;
	} else {
		ALBEDO = mix(ALBEDO, neutral, 0.84);
	}
	ALPHA = has_room ? mask * min(0.92, strength * (1.4 + 0.3 * rim)) : 0.0;
}
