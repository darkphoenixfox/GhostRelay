// The game's window look (D-155), after the director's reference: a holographic
// plate with straight cut corners, a thin bright frame, a second brighter line
// outside it at the corners only, blue glass with faint scan lines over the
// blurred room, and a glow. Drawn on a rect `margin` px bigger than the panel
// all round, for the corner lines and the glow.
shader_type canvas_item;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform vec2 box_size = vec2(400.0, 200.0);   // the panel, px
uniform float margin = 36.0;
uniform float cut = 26.0;                     // how much of each corner is cut off, px along each side
uniform float line = 2.5;                     // the frame line's width
uniform vec4 neon : source_color = vec4(0.30, 0.86, 1.0, 1.0);
uniform float glow = 1.0;
uniform float blur = 2.0;                     // mip level of the room under the glass
uniform vec4 tint : source_color = vec4(0.03, 0.26, 0.42, 0.66);
uniform float dim = 0.5;                      // the room under the glass, darkened
uniform float pane = 22.0;                    // an inner frame line this far in, 0 = none
uniform float brackets = 1.0;                 // the brighter corner lines, 0 = none
uniform float gap = 11.0;                     // how far outside the frame they run
uniform float arm = 110.0;                    // how far along each side they reach

float sd_cut(vec2 p, vec2 b, float c) {
	vec2 q = abs(p) - b;
	return max(max(q.x, q.y), (q.x + q.y + c) * 0.70710678);
}

vec4 over(vec4 top, vec4 under) {
	float a = top.a + under.a * (1.0 - top.a);
	vec3 c = a > 0.0 ? (top.rgb * top.a + under.rgb * under.a * (1.0 - top.a)) / a : vec3(0.0);
	return vec4(c, a);
}

void fragment() {
	vec2 full = box_size + 2.0 * margin;
	vec2 p = UV * full - full * 0.5;
	vec2 half = box_size * 0.5;
	float d = sd_cut(p, half, cut);
	float px = max(fwidth(d), 0.001);
	vec4 col = vec4(0.0);

	float inside = 1.0 - smoothstep(-px, px, d);
	if (inside > 0.0) {
		vec2 step_uv = SCREEN_PIXEL_SIZE * 3.0;
		vec3 s = vec3(0.0);
		for (int x = -2; x <= 2; x++) {
			for (int y = -2; y <= 2; y++) {
				s += textureLod(screen_tex, SCREEN_UV + vec2(float(x), float(y)) * step_uv, blur).rgb;
			}
		}
		s /= 25.0;
		vec3 g = mix(s * dim, tint.rgb, tint.a);
		g *= 0.93 + 0.07 * step(0.5, fract(p.y / 4.0));                 // scan lines
		g += neon.rgb * exp(d / max(min(half.x, half.y) * 0.22, 1.0)) * 0.16;   // lit from its edge
		if (pane > 0.0) {
			float di = sd_cut(p, half - pane, max(cut - pane * 0.4, 4.0));
			g = mix(g, neon.rgb, (1.0 - smoothstep(0.0, 1.4 * px, abs(di))) * 0.45);
		}
		col = vec4(g, inside);
	}

	// The corner lines: the same outline, further out, only near each corner.
	float near = 1e5;
	if (brackets > 0.5) {
		vec2 hb = half + gap;
		float db = sd_cut(p, hb, cut + gap * 0.6);
		vec2 q = hb - abs(p);
		vec2 reach = min(vec2(arm, arm * 0.7), half * 0.42) + cut;
		float past = max(max(q.x - reach.x, q.y - reach.y), 0.0);   // beyond the line's end
		near = length(vec2(abs(db), past));
	}

	float ad = abs(d);
	float halo = exp(-max(min(ad - line * 0.5, near - line), 0.0) / max(margin * 0.3, 1.0)) * glow;
	col = over(vec4(neon.rgb, halo * (d < 0.0 ? 0.16 : 0.6)), col);
	float body = 1.0 - smoothstep(line * 0.5 - px, line * 0.5 + px, ad);
	col = over(vec4(mix(neon.rgb, vec3(1.0), 0.3), body), col);
	float outer = 1.0 - smoothstep(line - px, line + px, near);
	col = over(vec4(mix(neon.rgb, vec3(1.0), 0.7), outer), col);
	COLOR = col;
}
