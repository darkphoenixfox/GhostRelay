// A building's front (D-008): rows of windows, some lit, in chunky texels.
// UV runs over the whole face; `size` is the face in metres.
shader_type spatial;
render_mode diffuse_toon, specular_toon;

uniform vec2 size = vec2(6.0, 10.0);
uniform vec3 wall : source_color = vec3(0.07, 0.07, 0.11);
uniform vec3 trim : source_color = vec3(0.12, 0.11, 0.17);
uniform float seed = 0.0;
uniform float lit_share = 0.45;   // how many windows are lit
uniform float ground = 3.0;       // metres at the bottom with no windows (the shop floor)
uniform float glow = 0.8;
uniform float texels = 8.0;       // texels per metre

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7)) + seed * 13.17) * 43758.5453);
}

void fragment() {
	vec2 m = floor(vec2(UV.x, 1.0 - UV.y) * size * texels) / texels;   // metres from the bottom left, snapped
	vec3 col = wall;
	vec3 emit = vec3(0.0);
	// Floor lines every 3 m.
	if (mod(m.y, 3.0) < 0.25 && m.y > ground) {
		col = trim;
	}
	if (m.y > ground + 0.4 && m.y < size.y - 0.5) {
		vec2 cell = floor(vec2(m.x / 1.5, (m.y - ground) / 3.0));
		vec2 in_cell = vec2(mod(m.x, 1.5), mod(m.y - ground, 3.0));
		if (in_cell.x > 0.3 && in_cell.x < 1.2 && in_cell.y > 0.8 && in_cell.y < 2.4) {
			float h = hash(cell);
			col = vec3(0.02, 0.02, 0.04);
			if (h < lit_share) {
				float c = hash(cell + 7.3);
				vec3 light = c < 0.5 ? vec3(1.0, 0.72, 0.42) : (c < 0.8 ? vec3(0.45, 0.75, 1.0) : vec3(0.9, 0.3, 1.0));
				// A blind half down on some.
				if (hash(cell + 3.1) < 0.3 && in_cell.y > 1.9) {
					light *= 0.35;
				}
				// The odd TV flicker.
				if (c > 0.93) {
					light *= 0.6 + 0.4 * step(0.5, fract(TIME * 3.0 + h * 10.0));
				}
				emit = light * glow * (0.55 + 0.45 * hash(cell + 1.7));
				col = light * 0.2;
			}
		}
	}
	ALBEDO = col;
	EMISSION = emit;
	ROUGHNESS = 0.8;
}
