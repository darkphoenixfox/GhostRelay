// The sprite look's ink line (D-016): the body drawn again, a little fatter,
// inside out and flat dark, so only a rim shows round its silhouette.
// Skinning runs before vertex(), so the line follows the animation.
shader_type spatial;
render_mode unshaded, cull_front, depth_draw_opaque;

uniform vec4 ink : source_color = vec4(0.04, 0.02, 0.07, 1.0);
uniform float width = 0.018;   // metres; about a pixel and a bit at the sprite look's size

void vertex() {
	VERTEX += normalize(NORMAL) * width;
}

void fragment() {
	ALBEDO = ink.rgb;
}
