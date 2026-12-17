shader_type canvas_item;
render_mode unshaded;
varying vec2 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX,0.,1.)).xy;
}

float hash(vec2 p) {
	vec3 q = fract(p.xyx * vec3(.1031,.103,.0973));
	q += dot(q,q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float mist(vec2 p) {
	vec2 cell = floor(p);
	vec2 t = smoothstep(vec2(0.),vec2(1.),fract(p));
	return mix(mix(hash(cell),hash(cell+vec2(1,0)),t.x),
		mix(hash(cell+vec2(0,1)),hash(cell+vec2(1,1)),t.x),t.y);
}

void fragment() {
	// Continuous world-space sheets drift through the service ways and shaft.
	vec2 p = floor(world*.5)*2.;
	vec2 drift = vec2(12.,1.7)*TIME;
	float broad = mist((p-drift)/vec2(360.,135.));
	float wisp = mist((p+.65*drift)/vec2(147.,52.)+broad);
	float cloud = smoothstep(.22,.92,.68*broad+.32*wisp);
	float y = mod(p.y,1200.);
	float bank = smoothstep(100.,630.,y + 115.*(cloud-.5)) * (1.-smoothstep(653.,948.,y));
	float ridge = 1.-smoothstep(-1730.,-1390.,p.y);
	float height = smoothstep(0.,130.,y)*(1.-smoothstep(690.,1040.,y));
	vec3 tint = mix(vec3(.56,.71,.76),vec3(.89,.97,.94),ridge);
	float density = height*(.045+.14*cloud)+bank*(.12+.19*cloud);
	float grain = hash(p);
	COLOR = vec4(tint,floor(density*48.+grain)/48.);
}
