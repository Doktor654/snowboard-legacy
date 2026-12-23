shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled, blend_mix;
// Snöfall som alltid är lika tätt runt kameran: varje flinga har en fast plats i en låda som upprepas
uniform vec3 size = vec3(34.0, 18.0, 34.0);
varying float a;
void vertex() {
	vec3 s = INSTANCE_CUSTOM.xyz; vec3 cam = INV_VIEW_MATRIX[3].xyz;
	vec3 p = s * size + vec3(0.9, -1.5 - 1.1 * INSTANCE_CUSTOM.w, 0.5) * TIME; p.x += 0.35 * sin(TIME * 1.1 + s.z * 40.0); p.z += 0.3 * cos(TIME * 0.9 + s.x * 40.0);
	p = mod(p - cam, size) - size * 0.5; float d = length(p);
	a = smoothstep(size.x * 0.5, size.x * 0.34, d) * smoothstep(1.2, 3.0, d);
	vec4 v = VIEW_MATRIX * vec4(p + cam, 1.0); float r = mix(0.012, 0.036, INSTANCE_CUSTOM.w * INSTANCE_CUSTOM.w);
	v.xy += VERTEX.xy * 2.0 * r; POSITION = PROJECTION_MATRIX * v;
}
void fragment() { float r = length(UV - 0.5); ALBEDO = vec3(0.86, 0.90, 1.0); ALPHA = a * smoothstep(0.5, 0.38, r) * 0.9; }
