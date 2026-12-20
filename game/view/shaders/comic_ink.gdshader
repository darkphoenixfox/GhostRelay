// A comic panel's picture turned to black-and-white manga ink (D-228): crisp
// contour lines from a difference of Gaussians on brightness (lines fall on
// the darker side of an edge, grain is suppressed), solid blacks and tapered pen
// strokes in the transition from shadow to paper. `ink` fades from the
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

// The light on skin and the cool background can have equal brightness.
// Compare their colour before exposure, damping noise in deep shadows.
float warmth(sampler2D tex, vec2 uv) {
	vec3 c = texture(tex, uv).rgb;
	return (c.r - 0.5 * (c.g + c.b)) / (0.25 + c.r + c.g + c.b);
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
		// Keep the pale surfaces clean and let the pen carry more weight in shadow.
		float value = blur(TEXTURE, UV, s);
		float light = smoothstep(0.28, 0.72, value);
		// A long edge can have weak local contrast between two strong marks.
		// Compare opposite sides along a short band so those gaps still ink,
		// without bringing every bright fleck on a flat surface back.
		vec2 h = vec2(s.x, 0.0);
		vec2 v = vec2(0.0, s.y);
		float nw = lum(TEXTURE, UV - h - v);
		float ne = lum(TEXTURE, UV + h - v);
		float sw = lum(TEXTURE, UV - h + v);
		float se = lum(TEXTURE, UV + h + v);
		vec2 gradient = vec2(ne + se - nw - sw, sw + se - nw - ne);
		gradient += 2.0 * vec2(lum(TEXTURE, UV + h) - lum(TEXTURE, UV - h),
			lum(TEXTURE, UV + v) - lum(TEXTURE, UV - v));
		float edge = smoothstep(0.32, 0.88, length(gradient));
		float threshold = 0.016 * light - 0.015 * edge;
		float line = smoothstep(line_lo + threshold, line_hi + threshold, e);
		float solid = 1.0 - smoothstep(black - 0.015, black + 0.015, value);

		// Diagonal pen strokes taper toward the light. Anchor them to the
		// picture so each tilted panel has its own direction on the page.
		vec2 px = UV / max(screen_px, vec2(0.000001));
		float shade = 1.0 - smoothstep(black, 0.38, value);
		float stroke = dot(px, vec2(0.8, 0.6)) + 0.6 * sin(px.x * 0.055);
		float dist = abs(fract(stroke / 6.0) - 0.5) * 6.0;
		float hatch = 1.0 - smoothstep(-0.55, 0.55, dist - 1.75 * shade);
		float amount = max(max(line, solid), hatch * smoothstep(0.0, 0.4, shade));
		vec2 r = screen_px * 1.3;
		float nw_color = warmth(TEXTURE, UV - r);
		float se_color = warmth(TEXTURE, UV + r);
		float sw_color = warmth(TEXTURE, UV + vec2(-r.x, r.y));
		float ne_color = warmth(TEXTURE, UV + vec2(r.x, -r.y));
		float cool = min(min(nw_color, se_color), min(sw_color, ne_color));
		float warm = max(max(nw_color, se_color), max(sw_color, ne_color));
		float contrast = smoothstep(0.037, 0.082, warm - cool);
		float outside = smoothstep(0.006, 0.043, warm - warmth(TEXTURE, UV));
		float contour = contrast * outside * smoothstep(-0.123, -0.057, warm) * (1.0 - smoothstep(-0.10, -0.015, cool));
		// Where a bright limb borders a darker surface, reinforce its
		// shadow side even when the colour transition is soft.
		float rim = smoothstep(0.35, 0.76, length(gradient)) * smoothstep(0.004, 0.022, e);
		rim *= smoothstep(-0.15, -0.07, warm) * (1.0 - smoothstep(-0.08, -0.01, cool));
		amount = max(amount, max(contour, rim));
		base.rgb = mix(base.rgb, mix(paper, ink_color, amount), ink);
	}
	COLOR = base;
}
