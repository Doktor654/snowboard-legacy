shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
// Sken runt lampor och neon. Hörnets plats ligger i UV (-1..1), storleken i UV2. Tecknat: ringen löses upp i prickar.
uniform float toon = 1.0;
varying float near;
void vertex() {
	vec4 v = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	near = smoothstep(2.0, 7.0, -v.z);
	v.z += 0.6; v.xy += UV * UV2; POSITION = PROJECTION_MATRIX * v;
}
void fragment() {
	float r = length(UV); float a = pow(max(1.0 - r, 0.0), 2.0);
	vec2 g = mat2(vec2(0.7071, 0.7071), vec2(-0.7071, 0.7071)) * UV * UV2 / 0.17; float aa = clamp(length(fwidth(g)), 0.02, 1.0);
	float d = smoothstep(-aa * 0.6, aa * 0.6, pow(max(1.0 - r, 0.0), 1.3) * 0.62 - length(fract(g) - 0.5));
	a = mix(a, a * 0.55 + d * 0.20 * (1.0 - r), toon * (1.0 - smoothstep(0.35, 0.9, aa)));
	ALBEDO = pow(COLOR.rgb, vec3(2.2)) * a * COLOR.a * near * 1.6; ALPHA = 1.0;
}
