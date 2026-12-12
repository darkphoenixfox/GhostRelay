// The live greybox (D-065): an unpainted camera's room drawn in 3D in the
// colours set in the editor, shaded by a fixed light so the shapes read like
// the exported greybox. Its depth is pushed back like the painted backdrop's
// (backdrop.gdshader's depth_bias) so the shadow catcher draws on top.
shader_type spatial;
render_mode unshaded, cull_back, fog_disabled, shadows_disabled;

uniform vec3 color = vec3(0.3);       // linear, as the spec keeps it
uniform float emit = 0.0;             // glow (the spec's "emit")
uniform bool checker = false;         // 1 m tiles, as on the editor's floor
uniform float depth_bias = 0.03;

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec4 vp = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vp.xyz += normalize(vp.xyz) * depth_bias;
	POSITION = PROJECTION_MATRIX * vp;
}

void fragment() {
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float shade = 0.55 + 0.45 * max(dot(n, normalize(vec3(0.35, 1.0, 0.55))), 0.0);
	vec3 c = color;
	if (checker && mod(floor(world.x) + floor(world.z), 2.0) > 0.5) {
		c *= 0.72;
	}
	ALBEDO = emit > 0.0 ? c * (1.0 + emit * 0.25) : c * shade * 1.6;
}
