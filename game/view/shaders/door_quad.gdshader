// The door painting in the door sequence (D-075): unshaded, cut out by its
// alpha, darkened by `lit`, and clipped to the frame painting's rectangle so a
// sliding door vanishes behind the wall instead of showing past it.
shader_type spatial;
render_mode unshaded, cull_disabled;

uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic;
uniform float lit = 1.0;
uniform vec4 clip = vec4(-100.0, -100.0, 100.0, 100.0);   // x0, y0, x1, y1 in world metres
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec4 c = texture(tex, UV);
	if (c.a < 0.5 || world.x < clip.x || world.y < clip.y || world.x > clip.z || world.y > clip.w) {
		discard;
	}
	ALBEDO = c.rgb * lit;
}
