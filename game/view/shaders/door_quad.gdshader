// The door painting in the door sequence (D-075): unshaded, cut out by its
// alpha, darkened by `lit`, and clipped to the frame painting's rectangle so a
// sliding door vanishes behind the wall instead of showing past it.
shader_type spatial;
render_mode unshaded, cull_disabled;

uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic;
// The other side (D-082): the door as painted for the next room, on the back
// face. Seen from behind, a face's U runs the other way, so it is flipped
// back to read as painted (its hinge then lands on this side's hinge).
uniform sampler2D back_tex : source_color, filter_linear_mipmap_anisotropic;
uniform bool has_back = false;
uniform float lit = 1.0;
uniform vec4 clip = vec4(-100.0, -100.0, 100.0, 100.0);   // x0, y0, x1, y1 in world metres
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec4 c = (has_back && !FRONT_FACING) ? texture(back_tex, vec2(1.0 - UV.x, UV.y)) : texture(tex, UV);
	if (c.a < 0.5 || world.x < clip.x || world.y < clip.y || world.x > clip.z || world.y > clip.w) {
		discard;
	}
	ALBEDO = c.rgb * lit;
}
