shader_type canvas_item;
render_mode unshaded;
uniform bool open_shaft;
varying vec2 local;
varying float world_x;
void vertex() {
	local = VERTEX;
	world_x = (MODEL_MATRIX * vec4(VERTEX,0.,1.)).x;
}
void fragment() {
	// A recessed steel span covers the join between terrain and ceiling.
	vec2 p = floor(local*.5);
	float cut = smoothstep(0.,62.,p.y) * (1. - smoothstep(150.,175.,p.y));
	if (open_shaft) cut *= smoothstep(156.,206.,abs(world_x - 3760.));
	float y = p.y - 98.;
	float x = mod(p.x,64.);
	float brace = 1. - step(1.6,abs(min(x,64.-x)-y-16.));
	float beam = 1. - step(2.,abs(abs(y)-17.));
	float steel = max(beam,brace * step(abs(y),16.));
	vec3 color = vec3(.046,.054,.061) + .038*steel;
	COLOR = vec4(color,cut);
}
