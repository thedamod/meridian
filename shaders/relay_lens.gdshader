shader_type canvas_item;
uniform sampler2D scene : hint_screen_texture, repeat_disable, filter_nearest;
uniform float engaged = 0.0;
uniform float reach = 0.0;
void fragment(){
	vec2 p = UV * 2.0 - 1.0;
	float d = length(p);
	float falloff = 1.0 - smoothstep(0.0,1.0,d);
	float wave = sin(28.0*d + TIME*4.0);
	vec2 twist = vec2(-p.y,p.x) * falloff * falloff;
	vec2 uv = SCREEN_UV + (p * falloff * (0.085 + wave*.009) + twist*.12) * engaged;
	vec3 src = texture(scene,uv).rgb;
	vec3 rgb = mix(src,vec3(.15,.25,.24),falloff * engaged*.16);
	rgb += vec3(.26,.72,.63) * (reach*.11 + engaged*.25) * exp(-d*9.);
	COLOR = vec4(rgb, (1.0-smoothstep(.98,1.,d)) * min(1.,reach+engaged));
}
