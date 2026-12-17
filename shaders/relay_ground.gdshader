shader_type canvas_item;
render_mode unshaded;
uniform bool exterior = false;
varying vec2 world;
float hash(vec2 p) {
	vec3 a=fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));
	a+=dot(a,a.yzx+33.33);
	return fract((a.x+a.y)*a.z);
}
void vertex(){
	world = (MODEL_MATRIX * vec4(VERTEX,0.,1.)).xy;
}
void fragment(){
	vec2 pixel = floor(world*.5);
	vec2 lattice = mod(pixel,19.);
	float bar = 1.-step(2.,lattice.x);
	float crossbrace = 1.-step(1.2,min(abs(lattice.x-lattice.y),abs(lattice.x+lattice.y-19.)));
	float grid = max(bar,max(.53*crossbrace,1.-step(3.,mod(pixel.y,72.))));
	float grit = hash(pixel);
	float chip = hash(vec2(floor(pixel.x*.5),0.));
	float depth = UV.y;
	vec3 base = mix(vec3(.069,.078,.085),vec3(.135,.15,.165),grid);
	vec3 slab = vec3(.15,.17,.18);
	if(exterior){
		base = mix(vec3(.076,.109,.098),vec3(.125,.172,.149),1.-step(52.+sin(pixel.x*.08)*7.+chip*18.+grit*14.,depth));
		slab = vec3(.193,.24,.208);
	}
	base = mix(base,slab*(.87+grit*.15),1.-step(18.+chip*8.+grit*4.,depth));
	if (depth < 2.3) base = exterior ? vec3(.62,.69,.64) : vec3(.47,.52,.54);
	// Shade follows distance below the curved skin, never protruding over a gap.
	float ledge = smoothstep(38.,230.,depth);
	base *= 1. - ledge * (exterior ? .26 : .49);
	COLOR = vec4(base,1.);
}
