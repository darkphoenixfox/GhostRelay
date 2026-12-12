// Character shadows on the pre-rendered rooms (D-033). Invisible boxes where
// the room's floor, walls and props are; lit only by the camera's key light,
// they multiply the background by that light's shadow: 1 where it reaches,
// 1 - strength where a character blocks it. Faces turned away from the light
// are left alone (the painting already has them dark).
shader_type spatial;
render_mode blend_mul, depth_draw_never, cull_back, ambient_light_disabled, specular_disabled, fog_disabled;

uniform float strength : hint_range(0.0, 1.0) = 0.7;

void fragment() {
	ALBEDO = vec3(1.0);
}

void light() {
	float lit = dot(NORMAL, LIGHT) > 0.0 ? ATTENUATION : 1.0;
	DIFFUSE_LIGHT += vec3(mix(1.0 - strength, 1.0, lit));
}
