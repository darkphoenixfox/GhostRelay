// A fixed camera's pre-rendered background (D-021), drawn over the whole
// screen. It writes the room's depth, unpacked from the depth image, so 3D
// characters are hidden behind the furniture in the picture pixel by pixel.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_always, shadows_disabled, fog_disabled;

uniform sampler2D backdrop : source_color, filter_linear;
uniform sampler2D depth_map : filter_nearest;   // RGB = 24-bit planar depth, R high byte
uniform bool dark_room = false;
uniform bool torch_on = false;
uniform vec3 torch_origin;
uniform vec3 torch_direction;
uniform bool floor_only_depth = false;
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
// Reflections (D-101): the director's masks say where the picture is
// reflective and how much (black: matt). mirror_tex is the characters drawn
// from the camera's mirror image in the floor; it shows on the pixels that the
// depth image puts on that plane.
// A real floor is no clean mirror (D-102). The image is sharp where a body
// meets the floor and blurs and fades with its height above it; it is stronger
// seen at a shallow angle; and the painted floor shows in it: its grime breaks
// the image up, its relief bends it, its colour tints it.
// Up to four surfaces (D-104), each with its own mask and its own values, set
// in the editor. Where masks overlap, the values mix by how light each is.
uniform int reflect_count = 0;
uniform sampler2D reflect_mask0 : filter_linear;
uniform sampler2D reflect_mask1 : filter_linear;
uniform sampler2D reflect_mask2 : filter_linear;
uniform sampler2D reflect_mask3 : filter_linear;
// x: strength (a white mask shows this much of the mirror image)
// y: blur at the floor, pixels at 1080 lines; z: more blur for each metre above it
// w: metres above the floor at which the image has faded to about a third
uniform vec4 reflect_a[4];
// x: how strongly the painting's fine detail (dirt, scratches, paper) breaks the image up
// y: how far the painting's relief bends the image, pixels for a full step of brightness
// z: how much of the floor's own colour is in the image
// w: how much a body's image hides the painted floor under it, the rest being added light
uniform vec4 reflect_b[4];
// The flat surfaces the masks lie on (D-105): the floor, walls, tabletops,
// found from the depth image (reflect_planes.gd). Each has its own mirror
// view, and shows on the pixels the depth image puts on its plane.
uniform int depth_floor = -1;
uniform int mirror_count = 0;
uniform vec4 mirror_planes[3];   // normal and offset, in the room: dot(n, p) = offset
uniform sampler2D mirror_tex0 : source_color, filter_linear;
uniform sampler2D mirror_tex1 : source_color, filter_linear;
uniform sampler2D mirror_tex2 : source_color, filter_linear;
// Where the live bodies stand (x, z; w = 1 for one in use), to tell how high
// above the floor the point mirrored in a pixel is.
uniform vec4 reflect_bodies[8];
vec4 mirror_at(int i, vec2 uv) {
	if (i == 0) {
		return texture(mirror_tex0, uv);
	}
	if (i == 1) {
		return texture(mirror_tex1, uv);
	}
	return texture(mirror_tex2, uv);
}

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
	// In open arenas the offline wall ends can occlude visible floor.
	// Intersect the camera ray at unit axial depth with the y=0 plane.
	if (floor_only_depth) {
		vec4 r = INV_PROJECTION_MATRIX * vec4(uv * 2.0 - 1.0, 0.5, 1.0);
		float down = -(mat3(INV_VIEW_MATRIX) * (r.xyz / -r.z)).y;
		surface = min(depth_far, CAMERA_POSITION_WORLD.y / max(0.00001, down));
		d = surface + depth_bias;
	}
	// The map already stores axial distance, so view z = -d and clip w = d.
	// Keep the same scalar calculation in the depth prepass and colour pass.
	// Reconstructing a ray here can round differently between shader variants.
	float z = PROJECTION_MATRIX[3][2] / d - PROJECTION_MATRIX[2][2];
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	DEPTH = z * 0.5 + 0.5;
#else
	DEPTH = z;
#endif
	if (dark_room) {
		float light = 0.035;
		if (torch_on) {
			vec4 beam_ray = INV_PROJECTION_MATRIX * vec4(uv * 2.0 - 1.0, 0.5, 1.0);
			vec3 delta = (INV_VIEW_MATRIX * vec4(beam_ray.xyz / -beam_ray.z * surface, 1.0)).xyz - torch_origin;
			float dist = max(length(delta), 0.001);
			float cone = smoothstep(0.78, 0.97, dot(delta / dist, torch_direction));
			light += 0.34 * (1.0 - smoothstep(1.0, 2.8, dist)) + 1.65 * cone * (1.0 - smoothstep(2.0, 9.0, dist));
		}
		ALBEDO *= light;
	}
	if (reflect_count > 0) {
		float ms[4];
		ms[0] = texture(reflect_mask0, uv).r;
		ms[1] = reflect_count > 1 ? texture(reflect_mask1, uv).r : 0.0;
		ms[2] = reflect_count > 2 ? texture(reflect_mask2, uv).r : 0.0;
		ms[3] = reflect_count > 3 ? texture(reflect_mask3, uv).r : 0.0;
		vec4 ray = INV_PROJECTION_MATRIX * vec4(uv * 2.0 - 1.0, 0.5, 1.0);
		vec3 dir = ray.xyz / ray.w;
		vec3 w = (INV_VIEW_MATRIX * vec4(dir / -dir.z * surface, 1.0)).xyz;
		if (depth_floor >= 0) {
			ms[depth_floor] = 1.0 - smoothstep(0.002, 0.012, abs(w.y));
		}
		float k = 0.0;
		float sum = 0.0;
		vec4 pa = vec4(0.0);
		vec4 pb = vec4(0.0);
		for (int i = 0; i < 4; i++) {
			k = max(k, ms[i] * reflect_a[i].x);
			sum += ms[i];
			pa += reflect_a[i] * ms[i];
			pb += reflect_b[i] * ms[i];
		}
		if (k > 0.004) {
			pa /= sum;
			pb /= sum;
			float reflect_blur = pa.y;
			float reflect_blur_rise = pa.z;
			float reflect_fade = max(pa.w, 0.05);
			float reflect_grime = pb.x;
			float reflect_bend = pb.y;
			float reflect_tint = pb.z;
			float reflect_cover = pb.w;
			// Which of the mirrors' planes the picture's surface lies on, if any.
			int which = -1;
			float on = 0.0;
			for (int i = 0; i < mirror_count; i++) {
				float off = abs(dot(w, mirror_planes[i].xyz) - mirror_planes[i].w);
				float o = 1.0 - smoothstep(0.04, 0.1, off);
				if (o > on) {
					on = o;
					which = i;
				}
			}
			k *= on;
			if (k > 0.004) {
				vec4 mirror_plane = mirror_planes[which];
				vec3 n = mirror_plane.xyz;
				vec3 eye = CAMERA_POSITION_WORLD;
				vec3 look = normalize(w - eye);
				// Stronger at a shallow angle, as any glossy floor is.
				float graze = 1.0 - clamp(dot(-look, n), 0.0, 1.0);
				k *= 0.55 + 1.6 * graze * graze;
				// How high above the floor is what this pixel mirrors? Follow the
				// bounced ray to the nearest body's upright axis.
				vec3 bounce = reflect(look, n);
				float rise = 0.3;
				float nearest = 1000.0;
				vec2 flat_dir = bounce.xz;
				float fl = max(dot(flat_dir, flat_dir), 0.0001);
				for (int i = 0; i < 8; i++) {
					if (reflect_bodies[i].w < 0.5) {
						continue;
					}
					float t = max(dot(reflect_bodies[i].xy - w.xz, flat_dir) / fl, 0.0);
					float miss = length(w.xz + flat_dir * t - reflect_bodies[i].xy);
					if (miss < nearest) {
						nearest = miss;
						rise = max(dot(n, w + bounce * t) - mirror_plane.w, 0.0);
					}
				}
				k *= exp(-rise / reflect_fade);
				// The painted floor: its fine detail and its relief, from brightness.
				vec2 one = vec2(1.0 / 1080.0) * vec2(VIEWPORT_SIZE.y / VIEWPORT_SIZE.x, 1.0);
				vec3 lw = vec3(0.3, 0.59, 0.11);
				float l0 = dot(ALBEDO, lw);
				float lx = dot(texture(backdrop, uv + vec2(one.x * 3.0, 0.0)).rgb, lw) - dot(texture(backdrop, uv - vec2(one.x * 3.0, 0.0)).rgb, lw);
				float ly = dot(texture(backdrop, uv + vec2(0.0, one.y * 3.0)).rgb, lw) - dot(texture(backdrop, uv - vec2(0.0, one.y * 3.0)).rgb, lw);
				float soft = (dot(textureLod(backdrop, uv + one * 9.0, 0.0).rgb, lw) + dot(textureLod(backdrop, uv - one * 9.0, 0.0).rgb, lw)
					+ dot(textureLod(backdrop, uv + vec2(one.x, -one.y) * 9.0, 0.0).rgb, lw) + dot(textureLod(backdrop, uv + vec2(-one.x, one.y) * 9.0, 0.0).rgb, lw)) * 0.25;
				k *= clamp(1.0 - abs(l0 - soft) * reflect_grime - (abs(lx) + abs(ly)) * reflect_grime * 0.5, 0.15, 1.0);
				// The mirror camera's picture is flipped left to right (room_main.gd).
				vec2 m = vec2(1.0 - uv.x, uv.y) + vec2(-lx, ly) * reflect_bend * one * (0.3 + rise);
				vec2 px = one * (reflect_blur + reflect_blur_rise * rise);
				vec4 c = mirror_at(which, m) * 2.0;
				for (int i = 0; i < 12; i++) {
					float a = float(i) * 2.39996;
					float r = sqrt((float(i) + 0.5) / 12.0);
					c += mirror_at(which, m + vec2(cos(a), sin(a)) * r * px);
				}
				c /= 14.0;
				vec3 image = c.rgb / max(c.a, 0.001);
				vec3 hue = ALBEDO / max(max(ALBEDO.r, max(ALBEDO.g, ALBEDO.b)), 0.05);
				image *= mix(vec3(1.0), hue, reflect_tint);
				ALBEDO = ALBEDO * (1.0 - c.a * k * reflect_cover) + image * c.a * k;
			}
		}
	}
}
