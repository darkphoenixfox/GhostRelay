// A comic panel's picture turned to black-and-white manga ink (D-228): crisp
// contour lines from a difference of Gaussians on brightness (lines fall on
// the darker side of an edge, grain is ignored), flat solid black where the
// picture is dark, and white paper everywhere else. `ink` fades from the
// picture (0) to the inked version (1).
shader_type canvas_item;

uniform float ink : hint_range(0.0, 1.0) = 0.0;
uniform float exposure = 1.0;         // brightens a dark picture to a common middle (the view measures it)
uniform float spread = 1.1;           // texels: the fine blur; the wide one is 1.6 times it
uniform float line_lo = 0.014;        // how much darker than its surroundings a line starts...
uniform float line_hi = 0.034;        // ...and is solid ink
uniform float black = 0.2;            // brightness under which it is solid black
uniform vec3 paper = vec3(0.97, 0.96, 0.93);
uniform vec3 ink_color = vec3(0.03, 0.03, 0.035);

float lum(sampler2D tex, vec2 uv) {
	return clamp(dot(texture(tex, uv).rgb, vec3(0.299, 0.587, 0.114)) * exposure, 0.0, 1.0);
}

// Brightness blurred over a 3 x 3 Gaussian-weighted grid `s` apart.
float blur(sampler2D tex, vec2 uv, vec2 s) {
	float sum = lum(tex, uv) * 4.0;
	sum += (lum(tex, uv + vec2(s.x, 0.0)) + lum(tex, uv - vec2(s.x, 0.0))
		+ lum(tex, uv + vec2(0.0, s.y)) + lum(tex, uv - vec2(0.0, s.y))) * 2.0;
	sum += lum(tex, uv + s) + lum(tex, uv - s) + lum(tex, uv + vec2(s.x, -s.y)) + lum(tex, uv + vec2(-s.x, s.y));
	return sum / 16.0;
}

// How much darker a point is than its surroundings: positive on the dark side of an edge.
float dog(sampler2D tex, vec2 uv, vec2 s) {
	return blur(tex, uv, s * 1.6) - blur(tex, uv, s);
}

void fragment() {
	vec4 base = COLOR;
	if (ink > 0.001) {
		// Blur at least as wide as a screen pixel: the panel is often drawn smaller than its video.
		vec2 screen_px = fwidth(UV);
		vec2 s = max(TEXTURE_PIXEL_SIZE * spread, screen_px * 0.6);
		// The strongest edge within about a screen pixel: strokes stay joined.
		vec2 d = screen_px * 0.45;
		float e = dog(TEXTURE, UV, s);
		e = max(e, max(dog(TEXTURE, UV + vec2(d.x, 0.0), s), dog(TEXTURE, UV - vec2(d.x, 0.0), s)));
		e = max(e, max(dog(TEXTURE, UV + vec2(0.0, d.y), s), dog(TEXTURE, UV - vec2(0.0, d.y), s)));
		float line = smoothstep(line_lo, line_hi, e);
		float solid = 1.0 - smoothstep(black - 0.015, black + 0.015, blur(TEXTURE, UV, s));
		float amount = max(line, solid);
		base.rgb = mix(base.rgb, mix(paper, ink_color, amount), ink);
	}
	COLOR = base;
}
