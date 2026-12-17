shader_type canvas_item;
render_mode unshaded;
uniform float pixel_size = 2.0;
uniform float wind_strength = 1.0;
uniform sampler2D motion_history : filter_nearest, repeat_disable;
uniform int motion_count = 0;
uniform float motion_radius = 60.0;
void vertex() {
    // Root remains still while each strand picks up a restrained gust.
    VERTEX.x += sin(TIME * 1.5 + UV.y * 4.0) * wind_strength * UV.y;
    vec2 world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
    float push = 0.0;
    for (int i = 0; i < 8; i++) {
        if (i >= motion_count) break;
        vec4 sample_data = texture(motion_history, vec2((float(i) + 0.5) / 8.0, 0.5));
        float proximity = 1.0 - smoothstep(0.0, motion_radius, distance(world, sample_data.xy));
        push += sample_data.z * proximity * (1.0 - float(i) / 8.0) / 8.0;
    }
    VERTEX.x += clamp(push * 0.012, -4.0, 4.0) * UV.y;
    VERTEX = floor(VERTEX / pixel_size + vec2(0.5)) * pixel_size;
}
void fragment() {
    COLOR = COLOR;
}
