// Coordinates are in cylinder space. Positive X and Z face the breach camera.
shader_type spatial;
render_mode cull_disabled, unshaded, depth_draw_never;

uniform float phase;
uniform float charge = 0.0;
uniform float opening = 0.0;
uniform float level = 1.0;
uniform bool occupied = false;
uniform float breach_angle = 0.0;
varying vec3 local;

float hash(vec2 p) {
	return fract(sin(dot(p,vec2(12.9898,78.233)))*43758.5453);
}

float bubbles(vec2 uv, float scale, float speed) {
	vec2 p = uv * scale;
	p.y -= TIME * speed + phase;
	p.x += .13*sin(p.y*.51+TIME*2.7+phase);
	vec2 cell = floor(p);
	float h = hash(cell);
	vec2 c = fract(p) - vec2(.25+.5*hash(cell.yx+13.0),.5);
	float r = .025+.1*h*h;
	float d = length(c);
	float aa = max(.01, fwidth(p.y)*.65);
	float rim = 1.0-smoothstep(.0,aa+.016,abs(d-r));
	float glint = 1.0-smoothstep(.0,aa+.04,length(c-vec2(-.42,.55)*r));
	return step(.59,h)*(.33*rim+.96*glint)*min(1.0,.07/aa);
}

void vertex() {
	local = VERTEX;
}

void fragment() {
	vec2 dir = normalize(local.xz);
	float a = atan(dir.y,dir.x);
	float t = TIME+phase;
	float height = local.y/2.5+.5;
	float edge = pow(1.0-abs(dot(normalize(NORMAL),VIEW)),2.0);
	float meniscus = level+.006*sin(a*6.0+t*1.7)+.004*sin(a*11.0-t*2.3);
	float wet = 1.0-smoothstep(meniscus-.006,meniscus,height);
	float line = 1.0-smoothstep(.0,.009,abs(height-meniscus));
	float caustic = pow(.5+.5*sin(a*11.0+sin(height*12.0+t)+t*.7),5.0);
	vec2 uv = vec2(a*.68,local.y);
	float air = bubbles(uv,4.0,1.12)+bubbles(uv+7.13,7.3,1.56)*.7+bubbles(uv+1.33,12.0,2.4)*.43;
	vec3 tint = mix(vec3(.012,.083,.092),vec3(.045,.52,.28),wet*(.66+.23*caustic));
	float glow = pow(abs(height-.5)*2.0,4.0);
	vec3 col = tint*(.78+glow*1.65)+vec3(.38,1.,.83)*(air*wet+line*.65+edge*.43);
	float stripe = pow(max(0.,cos(8.*a+.7)),120.)*.39 + pow(max(0.,cos(13.*a)),240.)*.15;
	col += vec3(.52,.9,1.)*stripe;
	float alpha = .12 + wet*(occupied ? .11 : .32)+edge*.45+stripe+air*wet*.5+line*.35;
	if (occupied) {
		vec2 p = vec2(atan(sin(a-breach_angle),cos(a-breach_angle))*.68,local.y-.21);
		float angle = atan(p.y,p.x);
		float d = length(p);
		float rough = .07*sin(angle*13.)+.04*sin(angle*31.)+.02*sin(angle*57.);
		float radius = (.99+rough)*opening;
		if (d<radius) discard;
		float crack = abs(sin(9.*angle+sin(28.*d+angle*5.)*.31+sin(62.*d)*.12));
		float web = min(crack*d,abs(fract((d+rough)*5.)-.5)*.23);
		float cut = (1.-smoothstep(.0,.008,web))*(1.-smoothstep(.0,1.55,d))*charge;
		float lip = opening*(1.-smoothstep(.0,.016,d-radius));
		col += vec3(.71,.95,1.)*(cut+lip);
		alpha += cut+lip;
	}
	ALBEDO = col;
	ALPHA = clamp(alpha*(FRONT_FACING ? 1. : .64),0.,1.);
}
