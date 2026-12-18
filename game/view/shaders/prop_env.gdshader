// The room on the metal of the things that stand in it (D-323): a second pass
// over a fixed prop that adds the room's environment map (env.png, D-160)
// along the mirror direction. Metal tints what it reflects with its own colour,
// the rest reflects a little, more at grazing angles; rough metal less. The
// grey studio sky alone made steel look cold and dark next to the paintings.
shader_type spatial;
render_mode blend_add, unshaded, depth_draw_never, cull_back;

uniform sampler2D albedo_tex : source_color, hint_default_white;
uniform vec4 albedo_color : source_color = vec4(1.0);
uniform sampler2D orm_tex : hint_default_white;     // glTF: roughness in green, metal in blue
uniform float metal_k = 1.0;
uniform float rough_k = 1.0;
uniform sampler2D env : source_color, repeat_enable, filter_linear_mipmap, hint_default_black;
uniform float strength = 1.0;     // the mirror part
uniform float diffuse = 1.0;      // the room's light on its colour, from the map round its normal
uniform float env_lod = 4.0;

void fragment() {
	vec3 a = texture(albedo_tex, UV).rgb * albedo_color.rgb;
	vec4 orm = texture(orm_tex, UV);
	float metal = clamp(orm.b * metal_k, 0.0, 1.0);
	float rough = clamp(orm.g * rough_k, 0.0, 1.0);
	vec3 n = normalize(NORMAL);
	vec3 r = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, n), 0.0)).xyz;
	vec2 uv = vec2(atan(r.x, -r.z) / 6.2831853 + 0.5, acos(clamp(r.y, -1.0, 1.0)) / 3.14159265);
	float graze = pow(1.0 - clamp(dot(n, VIEW), 0.0, 1.0), 5.0);
	vec3 f0 = mix(vec3(0.04), a, metal);
	vec3 f = f0 + (1.0 - f0) * graze * (1.0 - rough);
	vec3 wn = (INV_VIEW_MATRIX * vec4(n, 0.0)).xyz;
	vec2 un = vec2(atan(wn.x, -wn.z) / 6.2831853 + 0.5, acos(clamp(wn.y, -1.0, 1.0)) / 3.14159265);
	vec3 lit = textureLod(env, un, env_lod).rgb * a * (1.0 - metal) * diffuse;
	ALBEDO = lit + texture(env, uv).rgb * f * strength * mix(1.0, 0.45, rough);
}
