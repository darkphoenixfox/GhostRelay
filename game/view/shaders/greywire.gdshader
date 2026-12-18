// Greywire (D-289): a body the plague has taken. Its own texture drained to a
// cold grey, dark veins of fused wire crawling over it in a slow pattern, and
// here and there a vein lit from inside, flickering where the hardware under
// the skin misfires. Lit as a body (not a hologram): it casts its shadow.
shader_type spatial;
render_mode cull_back;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap;
uniform bool has_normal = false;
uniform vec3 grey = vec3(0.46, 0.47, 0.5);
uniform vec3 vein_light : source_color = vec3(0.55, 0.85, 1.0);
uniform float drain : hint_range(0.0, 1.0) = 0.8;   // how much of its colour is gone
instance uniform float seed = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

// Thin ridges where a sum of noise crosses its middle: branching veins.
float veins(vec2 p) {
	float n = noise(p) * 0.6 + noise(p * 2.3 + 7.1) * 0.3 + noise(p * 5.1 + 3.3) * 0.1;
	return 1.0 - smoothstep(0.0, 0.035, abs(n - 0.5));
}

void fragment() {
	vec3 src = texture(albedo_tex, UV).rgb;
	float lum = dot(src, vec3(0.299, 0.587, 0.114));
	vec3 base = mix(src, grey * (0.45 + lum), drain);
	vec2 p = UV * 14.0 + vec2(seed * 13.0, seed * 7.0);
	float v = veins(p);
	base = mix(base, base * 0.25, v * 0.85);   // the veins, dark
	// A few veins lit from inside, flickering out of step with each other.
	float lit = step(0.72, noise(p * 0.35 + floor(TIME * 1.7 + seed * 5.0)));
	float flick = 0.5 + 0.5 * sin(TIME * 31.0 + hash(floor(p * 0.5)) * 40.0);
	ALBEDO = base;
	ROUGHNESS = mix(0.75, 0.35, v);
	METALLIC = mix(0.15, 0.6, v);
	EMISSION = vein_light * v * lit * flick * 1.6;
	if (has_normal) {
		NORMAL_MAP = texture(normal_tex, UV).rgb;
	}
}
