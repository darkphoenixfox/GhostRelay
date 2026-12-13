// A neon-framed frosted-glass panel (D-093), after the director's concept: the
// room behind it blurred and greyed, a rounded neon tube on its edge with a
// white-hot core and a soft glow, an optional inner pane with a thin edge.
// Drawn on a rect `margin` px bigger than the panel all round, for the glow.
shader_type canvas_item;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform vec2 box_size = vec2(400.0, 200.0);   // the panel, px
uniform float margin = 24.0;                  // room for the glow, px
uniform float radius = 24.0;
uniform float tube = 6.0;                     // the neon tube's width
uniform vec4 neon : source_color = vec4(0.35, 0.85, 1.0, 1.0);
uniform float glow = 1.0;
uniform float blur = 3.0;                     // mip level of the frost
uniform vec4 tint : source_color = vec4(0.5, 0.56, 0.6, 0.42);
uniform float dim = 0.6;                      // the room under the glass, darkened
uniform float pane = 22.0;                    // inner pane inset, 0 = none

float sd_box(vec2 p, vec2 b, float r) {
	vec2 q = abs(p) - b + r;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

vec4 over(vec4 top, vec4 under) {
	float a = top.a + under.a * (1.0 - top.a);
	vec3 c = a > 0.0 ? (top.rgb * top.a + under.rgb * under.a * (1.0 - top.a)) / a : vec3(0.0);
	return vec4(c, a);
}

void fragment() {
	vec2 full = box_size + 2.0 * margin;
	vec2 p = UV * full - full * 0.5;
	float d = sd_box(p, box_size * 0.5, radius);     // 0 on the tube's centre line
	float px = max(fwidth(d), 0.001);
	vec4 col = vec4(0.0);

	// Frosted glass inside the tube.
	float inside = 1.0 - smoothstep(-px, px, d);
	if (inside > 0.0) {
		vec2 step_uv = SCREEN_PIXEL_SIZE * 5.0;
		vec3 s = vec3(0.0);
		for (int x = -2; x <= 2; x++) {
			for (int y = -2; y <= 2; y++) {
				s += textureLod(screen_tex, SCREEN_UV + vec2(float(x), float(y)) * step_uv, blur).rgb;
			}
		}
		s /= 25.0;
		vec3 g = mix(s * dim, tint.rgb, tint.a);
		if (pane > 0.0) {
			float di = sd_box(p, box_size * 0.5 - pane, max(radius - pane * 0.5, 6.0));
			g += (1.0 - smoothstep(-px, px, di)) * 0.035;
			g = mix(g, vec3(0.78, 0.88, 0.92), (1.0 - smoothstep(0.0, 1.6 * px, abs(di))) * 0.4);
		}
		col = vec4(g, inside);
	}

	// The glow, out from the tube both ways (fainter over the glass).
	float ad = abs(d);
	float halo = exp(-max(ad - tube * 0.5, 0.0) / max(margin * 0.32, 1.0)) * glow;
	col = over(vec4(neon.rgb, halo * (d < 0.0 ? 0.22 : 0.7)), col);

	// The tube: a cyan body with a white-hot core.
	float body = 1.0 - smoothstep(tube * 0.5 - px, tube * 0.5 + px, ad);
	float core = 1.0 - smoothstep(tube * 0.15, tube * 0.15 + 1.5 * px, ad);
	col = over(vec4(mix(neon.rgb, vec3(1.0), core * 0.75), body), col);
	COLOR = col;
}
