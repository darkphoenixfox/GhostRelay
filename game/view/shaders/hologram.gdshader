// A neural training hologram (D-257): the enemy's own texture as light and
// shade in blue, a bright edge, fine scan lines and a slow bright band rising
// through it, a faint flicker. See-through; it hides its own inner surfaces
// (depth first) and casts no shadow. `fade` takes it away once it is beaten.
shader_type spatial;
render_mode unshaded, blend_mix, depth_prepass_alpha, cull_back, shadows_disabled;

uniform vec4 tint : source_color = vec4(0.22, 0.66, 1.0, 1.0);
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap;
instance uniform float fade = 1.0;
instance uniform float seed = 0.0;

void fragment() {
	float lum = dot(texture(albedo_tex, UV).rgb, vec3(0.299, 0.587, 0.114));
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	float wy = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).y;
	float scan = 0.5 + 0.5 * sin(wy * 160.0 - TIME * 6.0);
	float band = smoothstep(0.9, 1.0, 0.5 + 0.5 * sin(wy * 2.5 - TIME * 2.0 + seed * 6.0));
	float flicker = 0.93 + 0.07 * sin(TIME * 23.0 + seed * 7.0);
	vec3 c = tint.rgb * (0.3 + 1.2 * lum) + tint.rgb * rim * 1.5 + vec3(0.55, 0.88, 1.0) * band * 0.4;
	ALBEDO = c * mix(0.78, 1.0, scan) * flicker;
	ALPHA = fade * clamp(0.55 + 0.35 * rim + 0.15 * band, 0.0, 1.0) * mix(0.85, 1.0, scan);
}
