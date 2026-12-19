// Afterimages (D-243): a see-through silhouette of a pose in its tint (red for
// her focus, blue for AlterEgo, D-327), with a bright edge, fading out. It hides its own inner
// surfaces (depth first), and the room hides it as it hides her.
shader_type spatial;
render_mode unshaded, blend_mix, depth_prepass_alpha, cull_back, shadows_disabled;

uniform vec4 tint : source_color = vec4(0.05, 0.55, 1.0, 1.0);
instance uniform float fade = 1.0;

void fragment() {
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = mix(tint.rgb * 0.25, tint.rgb * 1.3, rim);
	ALPHA = fade * (0.45 + 0.4 * rim);
}
