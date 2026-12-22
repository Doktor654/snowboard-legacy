shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, skip_vertex_transform, shadows_disabled, unshaded;
// Tecknade färgdroppar, stjärnor och klickar med kontur. Rörelsen kommer från spray_move.gdshader.
uniform sampler2D atlas : filter_linear_mipmap, repeat_disable;
uniform vec3 c1 : source_color = vec3(1.0, 0.2, 0.4);
uniform vec3 c2 : source_color = vec3(0.08, 0.07, 0.10);
uniform vec3 c3 : source_color = vec3(0.2, 0.8, 0.9);
uniform vec3 seen_from; // kamerans fart
uniform float stars = 0.0; // andel stjärnor
varying flat float swap;
varying float gone;
void vertex() {
	vec3 mid = (VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0)).xyz;
	float age = INSTANCE_CUSTOM.y; float rnd = INSTANCE_CUSTOM.z;
	float sz = length(MODEL_MATRIX[0].xyz) * smoothstep(0.0, 0.06, age) * (1.0 - smoothstep(0.70, 1.0, age)); // krymper bort i stället för att bli suddig
	vec2 m = (VIEW_MATRIX * vec4(COLOR.rgb - seen_from * 0.8, 0.0)).xy; float v = length(m);
	float shape = fract(rnd * 7.13) < stars ? 2.0 : (v > 3.0 ? 1.0 : (fract(rnd * 3.7) < 0.75 ? 0.0 : 3.0));
	vec2 dir = shape == 1.0 ? m / v : vec2(cos(INSTANCE_CUSTOM.x), sin(INSTANCE_CUSTOM.x));
	if (shape == 0.0) { dir = vec2(1.0, 0.0); }
	if (shape == 2.0) { sz *= 1.6; }
	vec2 c = VERTEX.xy * 2.0; float long_ = shape == 1.0 ? 1.0 + min(v * 0.035, 0.7) : 1.0;
	VERTEX = mid + vec3(dir * c.x * long_ + vec2(-dir.y, dir.x) * c.y / sqrt(long_), 0.0) * sz;
	NORMAL = vec3(0.0, 0.0, 1.0);
	UV = (UV * 0.98 + 0.01 + vec2(mod(shape, 2.0), floor(shape * 0.5))) * 0.5;
	swap = step(0.68, fract(rnd * 13.7));
	gone = smoothstep(0.25, 0.7, -mid.z);
}
void fragment() {
	vec4 t = texture(atlas, UV);
	vec3 a = mix(c1, c3, swap); vec3 b = mix(c3, c1, swap);
	ALBEDO = (a * t.r + b * t.g + vec3(1.0) * t.b + c2 * clamp(1.0 - t.r - t.g - t.b, 0.0, 1.0)) * 0.95;
	ALPHA = t.a * gone;
}
