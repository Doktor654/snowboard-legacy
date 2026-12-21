shader_type spatial;
render_mode diffuse_burley;
uniform sampler2D track_map : filter_linear, repeat_disable;
uniform vec4 track_rect;
void fragment() { ALBEDO = vec3(0.8); ROUGHNESS = 0.9; }
