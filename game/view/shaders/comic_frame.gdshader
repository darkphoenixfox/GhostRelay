// Draw the paper and its ink rule as one continuous antialiased edge.
shader_type canvas_item;

uniform vec2 panel_size;
uniform float border;
uniform float ink;

void vertex() {
	// Leave room for coverage outside the tilted rectangle.
	VERTEX += (UV * 2.0 - 1.0) * 2.0;
}

void fragment() {
	vec2 inset = min(UV, 1.0 - UV) * (panel_size + 4.0) - 2.0;
	float d = min(inset.x, inset.y);
	float aa = max(fwidth(d) * 0.6, 0.001);
	float rule = smoothstep(-aa, aa, d - border * (4.0 / 7.0));
	COLOR.rgb = mix(COLOR.rgb, vec3(0.03, 0.03, 0.035), ink * rule);
	COLOR.a *= smoothstep(-aa, aa, d);
}
