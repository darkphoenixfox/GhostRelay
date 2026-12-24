shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

uniform float elapsed;
uniform float stopped = -1.0;
uniform float flight;
uniform float height;
uniform float speed;
uniform float radius;
uniform float spread;
uniform float width;
uniform int drops;
uniform int spray;

varying float strength;
varying float ring;
varying float glint;

float noise1(float seed) {
	return fract(sin(seed * 12.9898) * 4375.5453);
}

void vertex() {
	float id = float(INSTANCE_ID + 1);
	float seed = noise1(id);
	float phase = noise1(id + 45.1);
	vec2 q = UV * 2.0 - 1.0;
	float angle = TAU * noise1(id + 19.7);
	vec2 radial = vec2(cos(angle), sin(angle));
	vec3 side = normalize(INV_VIEW_MATRIX[0].xyz);
	float age;
	ring = 0.0;
	glint = seed;
	if (INSTANCE_ID < drops) {
		// Strands separate as they accelerate. Stretch each glint along its path.
		float u = fract(elapsed / flight + (float(INSTANCE_ID) + phase) / float(drops));
		age = u * flight;
		float distance_down = mix(speed * age, height * u, u);
		float velocity = speed + 2.0 * (height / flight - speed) * u;
		float t = elapsed - age;
		float drift = seed * seed * spread * (0.82 + 0.25 * sin(t * 11.0 + angle));
		vec2 sway = vec2(sin(t * 15.0), cos(t * 19.0)) * 0.012 * u;
		vec2 offset = radial * (radius * sqrt(seed) + drift * age) + sway;
		float half_len = min(0.022 + velocity * (0.004 + 0.009 * phase), min(distance_down, height - distance_down));
		vec3 axis = normalize(vec3(radial.x * drift, -velocity, radial.y * drift));
		VERTEX = vec3(offset.x, -distance_down, offset.y) + axis * q.y * half_len
			+ side * q.x * width * mix(0.22, 0.09, seed);
		strength = 0.49 - seed * 0.14;
		glint = 0.5 + 0.5 * sin(age * 45.0 + angle + t * 9.0);
	} else if (INSTANCE_ID < drops + spray) {
		// Each rebound starts and ends at the puddle surface.
		float duration = 0.12 + seed * 0.24;
		float u = fract((elapsed - flight) / duration + phase);
		age = flight + duration * u;
		float lift = 4.9 * duration * duration * u * (1.0 - u);
		vec2 offset = radial * (0.014 + u * duration * (0.34 + 0.76 * phase));
		vec3 axis = normalize(vec3(radial.x, 4.9 * duration * (1.0 - 2.0 * u), radial.y));
		VERTEX = vec3(offset.x, lift - height, offset.y)
			+ width * (side * q.x * 0.12 + axis * q.y * (0.24 + 0.24 * seed));
		strength = (1.0 - u * u) * 0.86;
		glint = 0.5 + 0.5 * cos(angle + 6.0 * u);
	} else {
		float u = fract((elapsed - flight) / 0.82 + 0.25 * float(INSTANCE_ID - drops - spray));
		age = flight + u * 0.82;
		float r = 0.055 + 0.39 * u;
		VERTEX = vec3(q.x * r, -height, q.y * r);
		strength = 0.56 * (1.0 - u) * (1.0 - u);
		ring = 1.0;
	}
	strength *= step(age, elapsed) * step(stopped, age);
}

void fragment() {
	vec2 q = 2.0 * UV - 1.0;
	float r = length(q);
	float opacity;
	if (ring > 0.5) {
		float d = abs(r - 0.87 + 0.012 * sin(13.0 * q.x + 7.0 * q.y));
		opacity = (1.0 - smoothstep(0.01, 0.035 + fwidth(r), d))
			* (0.65 + 0.35 * sin(8.0 * q.y + 4.0 * q.x));
	} else {
		opacity = (1.0 - smoothstep(0.12, 1.0, r)) * (0.55 + 0.45 * glint);
	}
	ALBEDO = mix(vec3(0.085, 0.17, 0.23), vec3(0.75, 0.91, 1.0), glint * glint);
	ALPHA = strength * opacity;
}
