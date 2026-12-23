shader_type spatial;
render_mode specular_disabled, cull_back;
// Skyltar, neon och målningar ur town_atlas.png. COLOR.a = eget ljus / 4, UV2.y > 0 = flimrar
uniform sampler2D atlas : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float toon = 1.0;
float h1(float p) { p = fract(p * 0.1031); p *= p + 33.33; return fract(p * (p + p)); }
void fragment() {
	vec4 t = texture(atlas, UV); float glow = COLOR.a * 4.0; float s = UV2.y;
	float f = 1.0;
	if (s > 0.0) { float k = floor(TIME * 14.0); float quiet = step(0.72, h1(floor(TIME * 0.7 + s * 17.0) + s * 31.0)); f = 1.0 - 0.75 * quiet * step(0.5, h1(k + s * 50.0)); }
	float l = max(t.r, max(t.g, t.b));
	ALBEDO = t.rgb * COLOR.rgb * (glow > 0.0 ? 0.35 : 1.0);
	EMISSION = t.rgb * COLOR.rgb * (glow > 0.0 ? glow * f * mix(0.35, 1.0, smoothstep(0.35, 0.9, l)) : 0.10);
	ALPHA = t.a; ALPHA_SCISSOR_THRESHOLD = 0.5; ALPHA_ANTIALIASING_EDGE = 0.3; ALPHA_TEXTURE_COORDINATE = UV * vec2(4096.0);
	ROUGHNESS = 0.80; METALLIC = 0.0;
}
void light() {
	float nl = dot(NORMAL, LIGHT); float a = LIGHT_IS_DIRECTIONAL ? smoothstep(0.02, 0.09, nl) * smoothstep(0.35, 0.55, ATTENUATION) * 0.85 : smoothstep(0.02, 0.6, ATTENUATION * clamp(0.35 + 0.65 * nl, 0.0, 1.0));
	DIFFUSE_LIGHT += a * LIGHT_COLOR / PI;
}
