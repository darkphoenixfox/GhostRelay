// Drawn over a mirror view (D-105) after its characters: clears whatever lies
// behind the mirror's plane, which a mirror can't show (legs under a tabletop,
// seen from the mirror camera below it).
shader_type spatial;
render_mode unshaded, blend_sub, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled, fog_disabled;

uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform vec4 plane = vec4(0.0, 1.0, 0.0, 0.0);   // normal and offset, in the room

void vertex() {
	POSITION = vec4(VERTEX.xy * 2.0, 0.5, 1.0);
}

void fragment() {
	float z = texture(depth_tex, SCREEN_UV).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	z = z * 2.0 - 1.0;   // (D-146: that renderer stores depth 0 to 1)
#endif
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, z, 1.0);
	vec3 w = (INV_VIEW_MATRIX * vec4(v.xyz / v.w, 1.0)).xyz;
	if (dot(plane.xyz, w) - plane.w > 0.01) {
		discard;   // on the room's side of the mirror: it stays
	}
	// Subtracting white at full strength leaves nothing: no colour, no cover.
	ALBEDO = vec3(1.0);
	ALPHA = 1.0;
}
