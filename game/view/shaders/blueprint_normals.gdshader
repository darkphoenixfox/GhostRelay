// What a blueprint drawing is made from (D-155): the model painted by which
// way each face points, with a little of its texture's light and dark, so the
// edge finder (blueprint.gdshader) sees its creases and painted details.
shader_type spatial;
render_mode unshaded;

uniform sampler2D tex : source_color, hint_default_white;
uniform float detail = 0.35;

void fragment() {
	vec3 n = normalize(NORMAL);
	float l = dot(texture(tex, UV).rgb, vec3(0.299, 0.587, 0.114));
	ALBEDO = (n * 0.5 + 0.5) * (1.0 - detail) + vec3(floor(l * 5.0) / 5.0) * detail;
}
