shader_type canvas_item;
uniform float bend = 0.0;
uniform float breeze_strength = 2.0;
varying vec4 sprite_tint;
uniform float breeze_phase = 0.0;
uniform float rooted_y = 300.0;
uniform float canopy_height = 260.0;
uniform sampler2D motion_history : filter_nearest, repeat_disable;
uniform int motion_count = 0;
uniform float motion_radius = 72.0;
float history_bend(vec2 world) {
 float result = 0.0;
 for (int i = 0; i < 8; i++) {
  if (i >= motion_count) break;
  vec4 sample_data = texture(motion_history, vec2((float(i) + 0.5) / 8.0, 0.5));
  float proximity = 1.0 - smoothstep(0.0, motion_radius, distance(world, sample_data.xy));
  result += sample_data.z * proximity * (1.0 - float(i) / 8.0) / 8.0;
 }
 return clamp(result * 0.035, -12.0, 12.0);
}
void vertex(){
 sprite_tint=COLOR;
 float row=UV.y/TEXTURE_PIXEL_SIZE.y;
 float tip=clamp((rooted_y-row)/canopy_height,0.0,1.0);
 VERTEX.x += floor((sin(TIME*1.1+breeze_phase)*breeze_strength*0.45+bend*0.15)*tip);
 vec2 world=(MODEL_MATRIX * vec4(VERTEX,0.0,1.0)).xy;
 VERTEX.x += floor(history_bend(world)*tip);
}
void fragment(){
 // Warp each image row, not only the four quad vertices: roots stay fixed even with padding.
 float row=UV.y/TEXTURE_PIXEL_SIZE.y;
 float tip=clamp((rooted_y-row)/canopy_height,0.0,1.0);
 float breeze=sin(TIME*1.7+breeze_phase+row*0.025)*breeze_strength;
 float offset=floor((breeze+bend)*tip*tip);
 vec2 sample_uv=UV-vec2(offset*TEXTURE_PIXEL_SIZE.x,0.0);
 sample_uv=(floor(sample_uv/TEXTURE_PIXEL_SIZE)+vec2(0.5))*TEXTURE_PIXEL_SIZE;
 vec4 tint=sprite_tint;
 COLOR=texture(TEXTURE,sample_uv)*tint;
 if(sample_uv.x<0.0 || sample_uv.x>1.0) COLOR.a=0.0;
}
