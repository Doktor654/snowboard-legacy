shader_type sky;
uniform vec3 zenith : source_color = vec3(0.36, 0.48, 0.66);
uniform vec3 mid : source_color = vec3(0.80, 0.72, 0.64);
uniform vec3 horizon : source_color = vec3(0.97, 0.79, 0.56);
uniform vec3 haze : source_color = vec3(0.90, 0.74, 0.57);
float h1(float n) { return fract(sin(n) * 43758.5453); }
float vn(float x) { float i = floor(x); float f = fract(x); f = f * f * (3.0 - 2.0 * f); return mix(h1(i), h1(i + 1.0), f); }
float h2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vn2(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y); }
float ridge(float a, float s) { float r = 0.0; float k = 0.5; float f = 1.0; for (int i = 0; i < 6; i++) { r += k * (1.0 - abs(vn(a * f + s * 17.0) * 2.0 - 1.0)); f *= 2.13; k *= 0.5; } return r; }
void sky() {
	vec3 d = EYEDIR;
	float y = d.y;
	vec3 c = mix(horizon, mid, smoothstep(-0.05, 0.16, y));
	c = mix(c, zenith, smoothstep(0.10, 0.62, y));
	float sd = max(dot(d, LIGHT0_DIRECTION), 0.0);
	c += vec3(1.0, 0.72, 0.38) * (pow(sd, 9.0) * 0.34 + pow(sd, 90.0) * 0.6);
	// tunna slöjmoln
	vec2 cu = d.xz / max(y + 0.12, 0.05);
	float cl = vn2(cu * vec2(0.9, 2.6)) * 0.5 + vn2(cu * vec2(2.1, 6.3)) * 0.3 + vn2(cu * vec2(5.0, 15.0)) * 0.2;
	c = mix(c, vec3(1.0, 0.86, 0.70), smoothstep(0.52, 0.86, cl) * smoothstep(0.02, 0.25, y) * 0.55);
	if (sd > 0.9994) { c = vec3(6.0, 4.6, 2.8); }
	float a = atan(d.x, -d.z);
	for (int i = 0; i < 3; i++) { // tre bergskedjor, närmast sist
		float fi = float(i);
		float hgt = (ridge(a * (2.2 + fi * 0.8) + fi * 5.0, fi + 1.0) - 0.42) * (0.30 - fi * 0.05) + 0.015 - fi * 0.045 - 0.05;
		if (y < hgt) {
			float shade = ridge(a * 9.0 + y * 7.0 + fi, fi + 4.0);
			float lit = smoothstep(0.35, 0.75, shade + dot(normalize(vec3(d.x, 0.0, d.z)), normalize(vec3(LIGHT0_DIRECTION.x, 0.0, LIGHT0_DIRECTION.z))) * -0.18);
			vec3 m = mix(vec3(0.42, 0.45, 0.58), vec3(1.0, 0.86, 0.70), lit);
			float rock = smoothstep(0.60, 0.80, vn2(vec2(a * 60.0, y * 140.0)) + (0.05 - (hgt - y)) * 1.2);
			m = mix(m, vec3(0.30, 0.29, 0.34), rock * 0.6);
			c = mix(m, haze, 0.62 - fi * 0.13 + smoothstep(0.10, -0.06, y) * 0.35);
		}
	}
	COLOR = c;
}
