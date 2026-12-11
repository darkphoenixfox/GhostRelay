// The street underfoot (D-008), in world space and chunky texels: wet paving
// slabs where the fight is (kind 0), asphalt with lane marks nearer the camera
// (kind 1), the kerb (kind 2). Low roughness keeps it wet, so the neon shows in it.
shader_type spatial;
render_mode diffuse_toon, specular_toon;

uniform int kind = 0;
uniform float texels = 8.0;

varying vec3 world;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453);
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = floor(world.xz * texels) / texels;
	vec3 col;
	float rough = 0.2;
	if (kind == 0) {
		vec2 slab = floor(p / vec2(1.2, 0.9));
		vec2 in_slab = mod(p, vec2(1.2, 0.9));
		col = vec3(0.1, 0.1, 0.13) * (0.8 + 0.35 * hash(slab));
		if (in_slab.x < 0.13 || in_slab.y < 0.13) {
			col = vec3(0.04, 0.04, 0.06);
			rough = 0.7;
		}
		// Puddles: darker and glassy.
		float pud = hash(floor(p / 2.5) + 5.0);
		if (pud > 0.72) {
			col *= 0.45;
			rough = 0.04;
		}
	} else if (kind == 1) {
		col = vec3(0.05, 0.05, 0.07) * (0.85 + 0.3 * hash(floor(p * 2.0)));
		// A dashed lane line.
		if (abs(p.y - 4.0) < 0.07 && mod(p.x, 4.0) < 2.2) {
			col = vec3(0.55, 0.5, 0.3);
		}
		rough = 0.15;
	} else {
		col = vec3(0.22, 0.22, 0.26);
		if (mod(p.x, 1.0) < 0.13) {
			col *= 0.6;
		}
		rough = 0.6;
	}
	ALBEDO = col;
	ROUGHNESS = rough;
	METALLIC = 0.0;
	SPECULAR = 0.6;
}
