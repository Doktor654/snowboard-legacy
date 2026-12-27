shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Spökets yta: en genomskinlig färg, raster i skuggan och en ljus kant.
#include "res://shaders/ghost.gdshaderinc"
uniform vec3 tint : source_color = vec3(0.02, 0.62, 1.0);
uniform vec3 dark : source_color = vec3(0.02, 0.09, 0.66);
uniform vec3 key = vec3(0.7357, 0.3584, -0.5748);
void vertex() { bend(VERTEX, NORMAL); VERTEX = pull(VERTEX, COLOR.g); }
void fragment() {
	if (gone || (under && COLOR.g > 0.3)) { discard; }
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float sun = dot(n, key);
	float k = VIEWPORT_SIZE.y / 1080.0;
	vec2 g = mat2(vec2(0.7071, 0.7071), vec2(-0.7071, 0.7071)) * FRAGCOORD.xy / (8.0 * k);
	float shade = smoothstep(0.55, -0.6, sun);
	float dot_ = 1.0 - smoothstep(-0.10 / k, 0.10 / k, length(fract(g) - 0.5) - 0.58 * sqrt(shade));
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	vec3 c = mix(tint, dark, dot_ * 0.85);
	ALBEDO = mix(c, vec3(0.80, 0.97, 1.0), edge * smoothstep(-0.2, 0.5, sun) * 0.5);
	ALPHA = mix(0.74, 0.90, max(dot_ * 0.9, edge)) * fade;
}
