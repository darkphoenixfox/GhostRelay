// A blood splatter lying on the floor (D-039). The mask is greyscale (never
// alpha): its shade is how thick the blood is. Thick blood is darker and
// fully covers the floor; thin edges are brighter red and see-through.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform sampler2D mask : filter_linear_mipmap, repeat_disable;
uniform float fade = 1.0;          // grows in as it lands, 0..1
uniform vec3 thin_color : source_color = vec3(0.34, 0.015, 0.015);
uniform vec3 thick_color : source_color = vec3(0.12, 0.0, 0.005);
uniform float glow = 0.0;          // 1 for her neon blood (D-110): the thick middle shines brightest

void fragment() {
	float m = texture(mask, UV).r;
	ALBEDO = mix(thin_color, thick_color, smoothstep(0.3, 0.95, m));
	ALBEDO += glow * vec3(0.15, 0.45, 0.6) * smoothstep(0.75, 1.0, m);
	ALPHA = smoothstep(0.08, 0.4, m) * 0.95 * fade;
}
