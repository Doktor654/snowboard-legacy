shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
// Tuschlinje längs en kurva i världen, alltid lika tjock på skärmen. Används för hoppens kanter, som är snö mot snö.
// VERTEX = punkt på kurvan, NORMAL = riktning, UV.x = sida (-1/1), UV.y = tjocklek 0..1, UV2.x = meter längs kurvan
uniform float width = 5.0; // bildpunkter vid 1080 rader
uniform vec3 ink_col = vec3(0.012, 0.010, 0.018);
uniform vec4 murk = vec4(0.0); // dimmans början, slut, kurva och täthet: tuschen försvinner i den som allt annat
float clear(float z) { return murk.y > 0.0 ? 1.0 - pow(smoothstep(murk.x, murk.y, z), murk.z) * murk.w : 1.0; }
void vertex() {
	vec3 v = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 t = (MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	float d = length(v);
	v *= 1.0 - (0.05 + 0.004 * d) / max(d, 0.5); // lite närmare kameran, så att snön inte täcker linjen
	vec4 a = PROJECTION_MATRIX * vec4(v, 1.0); vec4 b = PROJECTION_MATRIX * vec4(v + t * 0.05, 1.0);
	vec2 s = (b.xy / b.w - a.xy / a.w) * VIEWPORT_SIZE; s = length(s) > 0.00001 ? normalize(s) : vec2(1.0, 0.0);
	float px = width * VIEWPORT_SIZE.y / 1080.0 * clamp(14.0 / d, 0.38, 1.1) * UV.y * clear(d) * (0.8 + 0.35 * sin(UV2.x * 1.7) * sin(UV2.x * 0.63 + 1.0));
	a.xy += vec2(-s.y, s.x) * UV.x * px / VIEWPORT_SIZE * a.w;
	POSITION = a;
}
void fragment() { ALBEDO = ink_col; ROUGHNESS = 1.0; }
