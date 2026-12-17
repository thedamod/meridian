shader_type canvas_item;
render_mode unshaded;
uniform sampler2D backdrop : hint_screen_texture, repeat_disable, filter_nearest;
uniform vec2 lamp;
uniform vec2 actor;
uniform bool shaft = false;
uniform vec2 extent = vec2(1280.,720.);
uniform float tilt;
uniform float power;
uniform int zone;
uniform float seed;

float noise(vec2 point) {
	vec3 p = fract(vec3(point.xyx) * vec3(0.1031,0.1030,0.0973));
	p += dot(p,p.yzx+33.33);
	return fract((p.x+p.y)*p.z);
}

void fragment() {
	vec2 cell = floor(UV * extent * .5);
	vec2 pos = cell * 2. + 1.;
	vec2 sample_uv = pos/extent;
	vec3 col = texture(backdrop,SCREEN_UV).rgb;
	float grain = noise(cell);
	if (zone < 2) {
		vec2 d = pos - lamp;
		float y = max(0.,d.y);
		float cone = (d.x - tilt*y) / (27. + y*0.32);
		float stripe = .74 + .16 * sin(cone*10.+seed) + .06*sin(cone*23.);
		float ray = exp(-cone*cone*1.65) * stripe * smoothstep(-18.,42.,d.y) * (1.-smoothstep(170.,880.,y));
		// Project the lamp grille and moving silhouette through the haze.
		float grille = abs(fract((cone+.095)*2.6)-.5);
		ray *= mix(.4,1.,smoothstep(.018,.094,grille));
		vec2 to_actor = actor - lamp;
		float along = dot(d,to_actor)/max(1.,dot(to_actor,to_actor));
		float penumbra = length((d - to_actor * along)*vec2(1.,.65));
		float shadow = (1.-smoothstep(8.,18.+max(0.,along-1.)*29.,penumbra))*smoothstep(.96,1.09,along);
		ray *= 1.-.87*shadow;
		col *= 1.-.26*shadow*exp(-cone*cone);
		float bloom = exp(-length(d)*0.011) + 0.63*exp(-length(d*vec2(.22,1.))*.052);
		float haze = smoothstep(0.32,1.,sample_uv.y);
		vec3 tint = zone == 0 ? vec3(.64,.81,.91) : vec3(.71,.83,.8);
		col = mix(col,tint,.116*haze);
		col += tint * power * (.33 * ray + .48 * bloom);
		float dist = length((UV - .5) * vec2(1.18,.96));
		col *= 1. - .72*smoothstep(.32,.79,dist);
		float fleck = noise(cell - floor(vec2(TIME*3.,-TIME*4.)));
		col += smoothstep(.996,1.,fleck) * (.055 + ray*.32);
	} else {
		col = mix(col,vec3(.84,.95,.95),.08 * (1.-UV.y));
	}
	if (!shaft) col *= 1. - .86*smoothstep(602.,854.,pos.y);
	col = floor(col*65. + grain) / 65.;
	COLOR = vec4(col,1.);
}
