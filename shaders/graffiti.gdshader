shader_type spatial;
render_mode cull_disabled, depth_draw_never, shadows_disabled, specular_disabled;
// Sprayfärgen på snön, se Graffiti. Motiven är masker: rött = brädans färg, grönt = detalj, blått = vitt, svart = kontur.
// UV = plats i arket, UV2.x = när biten sprayades, COLOR.r = täckning
uniform sampler2D art : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grain_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 c1 : source_color = vec3(1.0, 0.2, 0.4);
uniform vec3 c2 : source_color = vec3(0.08, 0.07, 0.10);
uniform vec3 c3 : source_color = vec3(0.2, 0.8, 0.9);
uniform float now = 0.0;
uniform float life = 6.0;
uniform float fade = 2.0;
varying vec3 wp;
varying float age;
varying vec3 wn;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	age = now - UV2.x; wn = NORMAL;
	vec3 to = CAMERA_POSITION_WORLD - wp; float d = length(to);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(wp + to / max(d, 0.5) * (0.03 + 0.006 * d), 1.0)).xyz; // lite närmare kameran än snön
}
void fragment() {
	vec4 m = texture(art, UV);
	vec3 g = texture(grain_tex, wp.xz * 0.62).rgb; float soft = texture(grain_tex, wp.xz * 0.11).b;
	vec3 w = m.rgb; float k = clamp(1.0 - w.r - w.g - w.b, 0.0, 1.0);
	vec3 col = c1 * w.r + c3 * w.g + vec3(0.97) * w.b + c2 * k;
	float a = m.a * COLOR.r;
	a *= smoothstep(0.0, 0.10, age); // sprayas på
	// försvinner som om snön drar i sig den: först fläckar, sen allt
	float gone = clamp((age - life) / fade, 0.0, 1.0);
	a *= gone > 0.0 ? smoothstep(gone * 1.2 - 0.25, gone * 1.2, soft * 0.65 + g.b * 0.35 + 0.05) : 1.0;
	a *= 1.0 - smoothstep(0.75, 1.0, gone);
	ALBEDO = col * (0.90 + 0.14 * g.b);
	NORMAL = normalize((VIEW_MATRIX * vec4(wn + vec3((g.r - 0.5) * 0.35, 0.0, (g.g - 0.5) * 0.35), 0.0)).xyz);
	ROUGHNESS = 1.0; SPECULAR = 0.0;
	ALPHA = clamp(a, 0.0, 1.0) * 0.97;
}
void light() { // samma mjuka ljus som snön, så att färgen inte blir mörkare än marken runt om
	float nl = dot(NORMAL, LIGHT);
	DIFFUSE_LIGHT += clamp((nl + 0.30) / 1.30, 0.0, 1.0) * ATTENUATION * LIGHT_COLOR / PI * 0.85; // mättad färg, bränner inte ut mot solen
}
