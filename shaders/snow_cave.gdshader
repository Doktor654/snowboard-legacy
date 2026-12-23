shader_type spatial;
render_mode specular_disabled, ambient_light_disabled;
// Insidan av den hemliga tunneln: packad snö i fyra blå toner med raster mellan, ljusare där snön är tunn och vid mynningarna.
// UV = meter runt om och meter längs gången. Solen lyser som vanligt på det den når.
uniform float toon = 1.0;
uniform vec2 ends; // z vid ingången och utgången
uniform vec4 thin[4]; // här lyser dagen genom snön: xyz, räckvidd
uniform sampler2D fine_tex : filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 wp;
varying vec3 wn;
varying float open; // 1 vid mynningarna, dit solen når
float h2(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float vn(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y); }
// snöns buckliga yta: stora klumpar och små
float lumps(vec2 p) { return vn(p * vec2(0.42, 0.30)) * 0.80 + vn(p * vec2(1.1, 0.7) + 7.0) * 0.20; }
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); }
void fragment() {
	vec2 u = UV; float foot = max(fwidth(u.x), fwidth(u.y));
	float e = 0.10; float h = lumps(u); vec2 g = vec2(lumps(u + vec2(e, 0.0)) - h, lumps(u + vec2(0.0, e)) - h) / e;
	float near = 1.0 - smoothstep(0.06, 0.35, foot);
	float glow = 0.0;
	for (int i = 0; i < 4; i++) { float d = distance(wp, thin[i].xyz) / max(thin[i].w, 0.01); glow = max(glow, pow(clamp(1.0 - d, 0.0, 1.0), 1.25)); }
	float mouth = exp(-max(min(ends.x - wp.z, wp.z - ends.y), 0.0) / 5.0);
	float v = 0.36 + 0.20 * wn.y + dot(g, vec2(0.34, 0.46)) * mix(0.5, 1.0, near) + (h - 0.5) * 0.14 + 0.62 * glow + 0.30 * mouth;
	open = smoothstep(9.0, 4.0, min(ends.x - wp.z, wp.z - ends.y));
	v += (texture(fine_tex, u * 0.35).r - 0.5) * 0.05 * near;
	// mjukt mellan tonerna utan tecknat läge, prickar med
	vec2 r = mat2(vec2(0.7071, 0.7071), vec2(-0.7071, 0.7071)) * u / 0.20; float a = clamp(foot / 0.20, 0.03, 1.0);
	float dots = (0.5 - length(fract(r) - 0.5) * 1.35) * (1.0 - smoothstep(0.25, 0.8, a));
	float k = clamp(v, 0.0, 1.0) * 3.0; float t = floor(k); float f = fract(k);
	float s = mix(smoothstep(0.0, 1.0, f), smoothstep(0.5 - a, 0.5 + a, f + dots * 0.95), toon); k = t + s;
	vec3 c0 = vec3(0.045, 0.165, 0.500); vec3 c1 = vec3(0.110, 0.320, 0.720); vec3 c2 = vec3(0.290, 0.560, 0.900); vec3 c3 = vec3(0.74, 0.92, 1.02);
	vec3 c = k < 1.0 ? mix(c0, c1, k) : (k < 2.0 ? mix(c1, c2, k - 1.0) : mix(c2, c3, k - 2.0));
	ALBEDO = vec3(0.80, 0.83, 0.90); EMISSION = c; ROUGHNESS = 1.0;
}
void light() {
	if (LIGHT_IS_DIRECTIONAL) { float s = smoothstep(0.02, 0.12, dot(NORMAL, LIGHT)) * mix(ATTENUATION, smoothstep(0.35, 0.55, ATTENUATION), toon); DIFFUSE_LIGHT += s * open * 0.7 * LIGHT_COLOR / PI; }
}
