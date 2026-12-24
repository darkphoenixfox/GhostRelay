// Character shadows on the pre-rendered rooms (D-033, D-034). Invisible boxes
// where the room's floor, walls and props are, lit only by the room's lights
// (the scenery has its light painted in). Each light darkens the background
// where a character blocks it, more for a brighter light (its colour times
// energy, which falls off with her distance from it); shadows from several
// lights add up. Faces turned away from a light are left alone.
shader_type spatial;
render_mode blend_mul, depth_draw_never, cull_back, ambient_light_disabled, specular_disabled, fog_disabled;

uniform float gain = 1.35;          // shadow darkness per unit of light
uniform float max_shadow = 0.85;    // one light's darkest shadow
uniform float strength = 1.0;       // the room's shadow strength (D-263): 0 none, 1 full

uniform float wall_gain = 1.0;
varying float surface_gain;

void vertex() {
	float vertical = 1.0 - smoothstep(0.1, 0.6, abs((MODEL_NORMAL_MATRIX * NORMAL).y));
	surface_gain = mix(1.0, wall_gain, vertical);
}

void fragment() {
	ALBEDO = vec3(1.0);
	EMISSION = vec3(1.0);   // 1 everywhere; each light's shadow takes away from it
}

// The room lights are point lights (D-314), whose ATTENUATION is their falloff
// times their shadow. Each comes with a double of opposite energy and no
// shadow: its term cancels the falloff's, leaving falloff x shadow, so a
// shadow is darker near its light and nothing else darkens.
void light() {
	if (dot(NORMAL, LIGHT) > 0.0) {
		float bright = dot(LIGHT_COLOR / PI, vec3(0.3, 0.59, 0.11));
		float s = sign(bright) * min(abs(bright) * gain, max_shadow) * strength * surface_gain;
		DIFFUSE_LIGHT -= vec3(s * (1.0 - ATTENUATION));
	}
}
