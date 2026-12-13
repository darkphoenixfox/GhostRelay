// A fixed camera's pre-rendered background (D-021), drawn over the whole
// screen. It writes the room's depth, unpacked from the depth image, so 3D
// characters are hidden behind the furniture in the picture pixel by pixel.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_always, shadows_disabled, fog_disabled;

uniform sampler2D backdrop : source_color, filter_linear;
uniform sampler2D depth_map : filter_nearest;   // RGB = 24-bit planar depth, R high byte
uniform float depth_far = 64.0;
uniform float depth_bias = 0.03;   // metres pushed back, so the shadow catcher's surfaces draw on top (D-033)
// See-through glass (D-042): where the mask shows glass, the depth written is
// what lies behind it, so characters there are drawn (glass.gdshader then
// shows them blurred through the painted glass).
uniform bool has_glass = false;
uniform sampler2D glass_mask : filter_linear;
uniform sampler2D behind_map : filter_nearest;
// The director's own glass mask (D-100), painted over the finished picture:
// where it is not black, whatever the picture shows there is glass, and a
// character anywhere behind that surface is drawn.
uniform bool has_glass_paint = false;
uniform sampler2D glass_paint : filter_linear;
// Reflections (D-101): the director's mask says where the picture is
// reflective and how much (black: matt). mirror_tex is the characters drawn
// from the camera's mirror image in the floor; it shows on the pixels that the
// depth image puts on that plane.
uniform bool has_reflect = false;
uniform sampler2D reflect_mask : filter_linear;
uniform sampler2D mirror_tex : source_color, filter_linear;
uniform vec4 mirror_plane = vec4(0.0, 1.0, 0.0, 0.0);   // normal and offset, in the room: dot(n, p) = offset
uniform float reflect_strength = 1.0;   // a white mask shows this much of the mirror image
uniform float reflect_blur = 2.0;       // pixels at 1080 lines

void vertex() {
	POSITION = vec4(VERTEX.xy * 2.0, 0.5, 1.0);   // the 1x1 quad over the whole screen
}

void fragment() {
	vec2 uv = SCREEN_UV;
	ALBEDO = texture(backdrop, uv).rgb;
	vec3 p = floor(texture(depth_map, uv).rgb * 255.0 + 0.5);
	float surface = (p.r * 65536.0 + p.g * 256.0 + p.b) / 16777215.0 * depth_far;   // the picture's own surface
	bool behind_known = false;
	if (has_glass && texture(glass_mask, uv).r > 0.02) {
		vec3 q = floor(texture(behind_map, uv).rgb * 255.0 + 0.5);
		if (q != vec3(0.0)) {
			p = q;
			behind_known = true;
		}
	}
	if (!behind_known && has_glass_paint && texture(glass_paint, uv).r > 0.02) {
		p = vec3(255.0);   // nothing is known to lie behind it: as far as the depth goes
	}
	float d = (p.r * 65536.0 + p.g * 256.0 + p.b) / 16777215.0 * depth_far + depth_bias;
	// The point on this pixel's ray at that distance along the camera's axis.
	vec4 ray = INV_PROJECTION_MATRIX * vec4(uv * 2.0 - 1.0, 0.5, 1.0);
	vec3 dir = ray.xyz / ray.w;
	vec3 v = dir / -dir.z * d;
	vec4 clip = PROJECTION_MATRIX * vec4(v, 1.0);
	DEPTH = clip.z / clip.w;
	if (has_reflect) {
		float k = texture(reflect_mask, uv).r * reflect_strength;
		if (k > 0.004) {
			// Only where the picture's surface lies on the mirror's plane.
			vec3 w = (INV_VIEW_MATRIX * vec4(dir / -dir.z * surface, 1.0)).xyz;
			float off = abs(dot(w, mirror_plane.xyz) - mirror_plane.w);
			k *= 1.0 - smoothstep(0.04, 0.1, off);
			if (k > 0.004) {
				// The mirror camera's picture is flipped left to right (room_main.gd).
				vec2 m = vec2(1.0 - uv.x, uv.y);
				vec2 px = vec2(reflect_blur / 1080.0) * vec2(VIEWPORT_SIZE.y / VIEWPORT_SIZE.x, 1.0);
				vec4 c = texture(mirror_tex, m) * 2.0;
				for (int i = 0; i < 6; i++) {
					float a = float(i) * 1.0472;
					c += texture(mirror_tex, m + vec2(cos(a), sin(a)) * px);
				}
				c /= 8.0;
				ALBEDO = mix(ALBEDO, c.rgb / max(c.a, 0.001), c.a * k);
			}
		}
	}
}
