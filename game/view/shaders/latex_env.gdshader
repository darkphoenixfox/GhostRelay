// The room's fake reflection on the player's black latex (D-160): a second
// pass over the body that adds the room's environment map (env.png, built by
// scripts/tools/room_env.py) along the mirror direction, only where the body's
// own textures say "black, not metal". Not a full mirror: `strength` of it,
// more at grazing angles, like the floor's reflections.
shader_type spatial;
render_mode blend_add, unshaded, depth_draw_never, cull_back;

uniform sampler2D albedo_tex : source_color, hint_default_black;
uniform sampler2D metal_tex : hint_default_black;       // glTF: metal in blue
uniform sampler2D env : source_color, repeat_enable, filter_linear, hint_default_black;
uniform float strength = 0.6;
uniform bool respect_roughness = false;
uniform float dark = 0.11;        // latex is darker than this (albedo's light, 0 to 1)...
uniform float dark_soft = 0.06;   // ...fading out over this much
uniform float facing = 0.22;      // how much shows straight on; the rest comes at grazing angles

void fragment() {
	vec3 a = texture(albedo_tex, UV).rgb;
	float light = max(a.r, max(a.g, a.b));
	float colour = light - min(a.r, min(a.g, a.b));
	float latex = (1.0 - smoothstep(dark, dark + dark_soft, light))
		* (1.0 - smoothstep(0.03, 0.08, colour))
		* (1.0 - smoothstep(0.15, 0.4, texture(metal_tex, UV).b));
	vec3 n = normalize(NORMAL);
	vec3 r = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, n), 0.0)).xyz;
	vec2 uv = vec2(atan(r.x, -r.z) / 6.2831853 + 0.5, acos(clamp(r.y, -1.0, 1.0)) / 3.14159265);
	float graze = pow(1.0 - clamp(dot(n, VIEW), 0.0, 1.0), 3.0);
	vec3 reflected = texture(env, uv).rgb;
	if (respect_roughness) {
		// Suit III packs roughness into green. Keep matte straps and
		// jacket out of the gloss pass, and soften the boot reflection.
		float rough = texture(metal_tex, UV).g;
		latex *= 1.0 - smoothstep(0.16, 0.37, rough);
		vec2 spread = vec2(0.008, 0.016) * (1.0 + rough);
		reflected = (reflected * 2.0 + texture(env, uv + spread).rgb
			+ texture(env, uv - spread).rgb + texture(env, uv + vec2(spread.x, -spread.y)).rgb
			+ texture(env, uv + vec2(-spread.x, spread.y)).rgb) / 6.0;
		float luminance = dot(reflected, vec3(0.2126, 0.7152, 0.0722));
		reflected = mix(vec3(luminance), reflected, 0.22) * (0.18 + 0.46 * luminance);
		// A soft strip highlight describes the curve even in dark rooms.
		vec3 ray = reflect(-VIEW, n);
		float strip = max(0.0, dot(ray, normalize(vec3(0.55, 0.36, 0.76))));
		float gloss = 1.0 - smoothstep(0.14, 0.25, rough);
		reflected += vec3(0.91, 0.95, 1.0) * gloss
			* (0.36 * pow(strip, 10.0) + 1.35 * pow(strip, 65.0));
	}
	ALBEDO = reflected * latex * strength * mix(facing, 1.0, graze);
}
