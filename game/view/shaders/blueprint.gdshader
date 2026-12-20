// A blueprint drawing of a model (D-155): bright glowing lines where the
// picture under it (blueprint_normals.gdshader) changes: the outline, the
// creases, the painted details.
shader_type canvas_item;

uniform vec4 ink : source_color = vec4(0.62, 0.95, 1.0, 1.0);
uniform float width = 1.6;       // how far apart the samples are, in the picture's pixels
uniform float strength = 3.2;
uniform float fill = 0.07;       // a faint wash inside the outline

float edge(sampler2D t, vec2 uv, vec2 o) {
	vec4 a = texture(t, uv + vec2(o.x, 0.0));
	vec4 b = texture(t, uv - vec2(o.x, 0.0));
	vec4 c = texture(t, uv + vec2(0.0, o.y));
	vec4 d = texture(t, uv - vec2(0.0, o.y));
	return length(a.rgb * a.a - b.rgb * b.a) + length(c.rgb * c.a - d.rgb * d.a) + abs(a.a - b.a) + abs(c.a - d.a);
}

// Fragment COLOR already includes the normals texture. Preserve the HUD fade
// before sampling so the glow outside the silhouette fades with the lines.
varying float opacity;

void vertex() {
	opacity = COLOR.a;
}

void fragment() {
	vec2 o = TEXTURE_PIXEL_SIZE * width;
	float e = clamp(edge(TEXTURE, UV, o) * strength - 0.25, 0.0, 1.0);
	float halo = clamp(edge(TEXTURE, UV, o * 4.0) * strength * 0.3, 0.0, 1.0);
	float a = max(max(e, halo * 0.35), texture(TEXTURE, UV).a * fill);
	COLOR = vec4(mix(ink.rgb, vec3(1.0), e * 0.5), a * ink.a * opacity);
}
