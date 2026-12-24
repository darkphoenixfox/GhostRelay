shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

uniform float age;
varying vec2 point;

void vertex() {
	point = VERTEX.xz;
}

void fragment() {
	float a = atan(point.y, point.x);
	float r = length(point);
	// Match the mesh boundary so even the narrow lobes have a wet rim.
	float rim = .86+.12*sin(5.*a)+.08*cos(9.*a)+.045*sin(19.*a)-r;
	float wave = sin(46.*r-age*18.)*exp(-age*2.8);
	float folds = sin(point.x*29.+sin(point.y*14.))*sin(point.y*37.+wave);
	float grazing = pow(1.-abs(dot(NORMAL,VIEW)),3.);
	float shine = smoothstep(.89,1.,folds+wave)*.28 + .36*(1.-smoothstep(.0,.027,rim));
	ALBEDO = vec3(.009,.046,.054)+vec3(.39,.73,.75)*(shine+.22*grazing);
	ALPHA = smoothstep(-.012,.013,rim)*(.38+.23*grazing+shine);
}
