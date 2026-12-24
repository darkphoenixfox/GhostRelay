// Cylinder space. The landing point defines the azimuth of the break.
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

float mist(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(vec2(0.), vec2(1.), fract(p));
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),
		mix(hash(i+vec2(0,1)),hash(i+1.),f.x),f.y);
}

float bubbles(vec2 uv, float scale, float speed) {
	vec2 p = uv * scale;
	p.y -= TIME * speed + phase;
	p.x += .13*sin(p.y*.51+TIME*2.7+phase);
	vec2 cell = floor(p);
	float h = hash(cell);
	vec2 c = fract(p) - (.22+.56*vec2(hash(cell.yx+13.0),hash(cell+5.7)));
	float r = .016+.065*h*h;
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
	float meniscus = level+.002*sin(a*6.0+t*1.7)+.001*sin(a*11.0-t*2.3);
	float wet = 1.0-smoothstep(meniscus-.006,meniscus,height);
	float line = 1.0-smoothstep(.0,.009,abs(height-meniscus));
	vec2 uv = vec2(a*.68,local.y);
	// Slow particulate currents and narrow bubble plumes move independently.
	float current = mist(uv*vec2(4.,2.)+vec2(phase,-TIME*.13));
	float shafts = mist(vec2(uv.x*13.+current, height*1.7-TIME*.08+phase));
	float air = bubbles(uv,6.,1.4)*.5+bubbles(uv+7.13,14.,2.15)*.6;
	float dust = bubbles(uv+2.7,26.,1.2)*.24;
	float top = exp(-6.*max(0.,meniscus-height));
	float base = exp(-13.*height);
	float path = sqrt(max(0.,1.-edge));
	vec3 fluid = vec3(.016,.083,.098)*(.53+current*.8+shafts*.37);
	fluid += vec3(.135,.46,.445)*(top*(.42+shafts)+base*.86+shafts*shafts*height*.35);
	// Fixed runs of residue on the glass break up broad reflected highlights.
	vec2 wall = vec2(uv.x+phase,uv.y);
	float film = mist(wall*vec2(76.,5.))*.65+mist(wall*vec2(185.,37.))*.35;
	float streak = smoothstep(.59,.92,film);
	float glint = pow(max(0.,cos(5.*a+.7+film*.12)),38.)*(.04+streak*.24);
	vec3 col = mix(vec3(.019,.046,.054),fluid,wet);
	col += vec3(.52,.87,.91)*(wet*(air*(.2+shafts)+dust+line*.21)+glint+edge*.16+streak*.074);
	float alpha = .09+wet*((occupied ? .28 : .64)*path+.19*top+.18*base+air*.42)+edge*.51+glint+streak*.14;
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
