// See-through glass (D-042), drawn over everything after the scene: where a
// character passes behind glass in the picture, it shows through the painted
// glass blurred and dimmed, with the glass's own glow kept on top. In front
// of the glass, characters are left as they are.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled, fog_disabled;

uniform sampler2D backdrop : source_color, filter_linear;   // the painting
uniform sampler2D glass_mask : filter_linear;              // white = glass
uniform sampler2D depth_map : filter_nearest;              // the glass's own depth
uniform sampler2D behind_map : filter_nearest;             // what lies behind it
uniform bool has_glass = true;                             // the two above are there (glass in the room's build)
// The director's own mask (D-100), painted over the finished picture: its grey
// is how see-through that spot is. Nothing is known to lie behind it, so a
// character anywhere behind the picture's surface there shows through.
uniform bool has_glass_paint = false;
uniform sampler2D glass_paint : filter_linear;
uniform sampler2D screen : hint_screen_texture, filter_linear;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform float depth_far = 64.0;
uniform float blur_px = 6.0;        // at 1080 lines
uniform float show = 0.95;          // how much of a character shows through
uniform float glow = 0.18;          // how much of the glass's light stays over them (screen blend)
uniform vec3 tint : source_color = vec3(0.85, 1.0, 1.0);   // a touch cool, as through the glass
uniform float lift = 1.25;          // brightens them a little: a dark figure behind a bright screen otherwise vanishes

void vertex() {
	POSITION = vec4(VERTEX.xy * 2.0, 0.5, 1.0);
}

float unpack(sampler2D t, vec2 uv) {
	vec3 p = floor(texture(t, uv).rgb * 255.0 + 0.5);
	return (p.r * 65536.0 + p.g * 256.0 + p.b) / 16777215.0 * depth_far;
}

// How much of uv is glass: the build's mask or the director's, whichever is more.
float mask_at(vec2 uv) {
	float m = has_glass ? texture(glass_mask, uv).r : 0.0;
	return has_glass_paint ? max(m, texture(glass_paint, uv).r) : m;
}

// The distance of what lies behind the glass at uv; 0 where there is no glass.
float behind_at(vec2 uv) {
	float b = has_glass ? unpack(behind_map, uv) : 0.0;
	if (b == 0.0 && has_glass_paint && texture(glass_paint, uv).r > 0.02) {
		b = depth_far;
	}
	return b;
}

// Distance along the camera's axis of what the scene drew at uv.
float scene_d(vec2 uv, mat4 inv_proj) {
	float z = texture(depth_tex, uv).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	z = z * 2.0 - 1.0;   // (D-146: that renderer stores depth 0 to 1)
#endif
	vec4 v = inv_proj * vec4(uv * 2.0 - 1.0, z, 1.0);
	return -v.z / v.w;
}

void fragment() {
	vec2 uv = SCREEN_UV;
	float m = mask_at(uv);
	if (m < 0.02) {
		discard;
	}
	float glass_d = unpack(depth_map, uv);
	if (scene_d(uv, INV_PROJECTION_MATRIX) < glass_d - 0.02) {
		discard;   // a character in front of the glass: as it is
	}
	// Blur: taps on two rings; a tap counts where a character stands between
	// the glass and what lies behind it.
	vec2 px = vec2(blur_px / 1080.0) * vec2(VIEWPORT_SIZE.y / VIEWPORT_SIZE.x, 1.0);
	vec3 col = vec3(0.0);
	float n = 0.0;
	for (int i = 0; i < 16; i++) {
		float a = float(i) * 2.39996;   // golden angle
		float r = sqrt((float(i) + 0.5) / 16.0);
		vec2 t = uv + vec2(cos(a), sin(a)) * r * px;
		float d = scene_d(t, INV_PROJECTION_MATRIX);
		float behind = behind_at(t);
		if (d > unpack(depth_map, t) - 0.02 && behind > 0.0 && d < behind - 0.05) {
			col += texture(screen, t).rgb;
			n += 1.0;
		}
	}
	vec3 painted = texture(backdrop, uv).rgb;
	vec3 here = texture(screen, uv).rgb;
	float cov = n / 16.0;
	vec3 through = n > 0.0 ? col / n : painted;
	// No one behind: the painting (or the scene, e.g. a shadow on it) as it was.
	float centre_char = scene_d(uv, INV_PROJECTION_MATRIX) < behind_at(uv) - 0.05 ? 1.0 : 0.0;
	vec3 base = mix(here, painted, centre_char);
	// The painted glass is mostly its own light: over a character it adds
	// (screen blend) instead of covering them.
	vec3 her = through * tint * lift;
	vec3 lit = 1.0 - (1.0 - her) * (1.0 - painted * glow);
	vec3 seen = mix(base, lit, cov * show);
	ALBEDO = seen;
	ALPHA = clamp(m, 0.0, 1.0);
}
