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

void vertex() {
	POSITION = vec4(VERTEX.xy * 2.0, 0.5, 1.0);   // the 1x1 quad over the whole screen
}

void fragment() {
	vec2 uv = SCREEN_UV;
	ALBEDO = texture(backdrop, uv).rgb;
	vec3 p = floor(texture(depth_map, uv).rgb * 255.0 + 0.5);
	if (has_glass && texture(glass_mask, uv).r > 0.02) {
		vec3 q = floor(texture(behind_map, uv).rgb * 255.0 + 0.5);
		if (q != vec3(0.0)) {
			p = q;
		}
	}
	float d = (p.r * 65536.0 + p.g * 256.0 + p.b) / 16777215.0 * depth_far + depth_bias;
	// The point on this pixel's ray at that distance along the camera's axis.
	vec4 ray = INV_PROJECTION_MATRIX * vec4(uv * 2.0 - 1.0, 0.5, 1.0);
	vec3 dir = ray.xyz / ray.w;
	vec3 v = dir / -dir.z * d;
	vec4 clip = PROJECTION_MATRIX * vec4(v, 1.0);
	DEPTH = clip.z / clip.w;
}
