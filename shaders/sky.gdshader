shader_type sky;
uniform vec3 zenith : source_color = vec3(0.30, 0.46, 0.70);
uniform vec3 mid : source_color = vec3(0.74, 0.73, 0.72);
uniform vec3 horizon : source_color = vec3(0.98, 0.80, 0.58);
uniform vec3 haze : source_color = vec3(0.90, 0.74, 0.57);
uniform float haze_amount = 1.0; // dis över bergen
uniform vec3 sun_glow = vec3(1.0, 0.72, 0.38); // skenet runt solen, linjärt
uniform vec3 cloud = vec3(1.0, 0.86, 0.70);
uniform float clouds = 0.55;
uniform vec3 peak_lit = vec3(1.0, 0.86, 0.70);
uniform vec3 peak_shade = vec3(0.42, 0.45, 0.58);
float h1(float n) { return fract(sin(n) * 43758.5453); }
float vn(float x) { float i = floor(x); float f = fract(x); f = f * f * (3.0 - 2.0 * f); return mix(h1(i), h1(i + 1.0), f); }
// utan sinus: grafikkortet räknar sin(stora tal) olika i två grannrutor, och då fick molnen raka klippkanter
float h2(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float vn2(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y); }
float ridge(float a, float s) { float r = 0.0; float k = 0.5; float f = 1.0; for (int i = 0; i < 6; i++) { r += k * (1.0 - abs(vn(a * f + s * 17.0) * 2.0 - 1.0)); f *= 2.13; k *= 0.5; } return r; }
uniform float toon = 0.0; // tecknade berg och moln
uniform float night = 0.0; // stjärnor, måne och en stad i stället för bergen
uniform vec3 moon_dir = vec3(-0.22, 0.27, -0.94);
uniform float wild = 0.0; // natt i fjällen: bergen står kvar i stället för staden
uniform vec3 veil : source_color = vec3(0.0); // dimman framför himlen, samma färg som dimman i backen
uniform float veil_low = 0.0; // hur tät den är vid horisonten och rakt upp
uniform float veil_high = 0.0;
uniform float sun_size = 0.0346; // solskivans radie
uniform vec3 sun_color = vec3(6.0, 4.6, 2.8);
// Stad som siluett: hus i olika höjd med tända fönster. fi = lager, 0 längst bort
vec3 town(vec3 c, float a, float y, float fi) {
	float n = 34.0 + fi * -8.0; float x = a * n + fi * 7.3; float id = floor(x);
	float r = h1(id * 1.7 + fi * 31.0); float r2 = h1(id * 5.3 + fi * 11.0);
	float top = 0.014 + 0.050 * r * r + (r2 > 0.86 ? 0.022 : 0.0) - fi * 0.010 + 0.016 * sin(a * 3.0 + fi);
	float fx = fract(x);
	if (r2 > 0.86) { top -= abs(fx - 0.5) * 0.05; } // spetsiga torn
	if (y > top) { return c; }
	vec3 m = mix(vec3(0.085, 0.045, 0.20), vec3(0.030, 0.018, 0.090), fi);
	vec2 g = vec2(fx * 6.0, (top - y) * 300.0); vec2 wid = floor(g); vec2 f = fract(g);
	float on = step(0.62, h2(wid + id * 13.0 + fi * 5.0)) * step(0.22, f.x) * step(f.x, 0.78) * step(0.25, f.y) * step(f.y, 0.75) * step(1.0, wid.y) * step(0.5, wid.x) * step(wid.x, 4.5);
	m = mix(m, mix(vec3(1.0, 0.62, 0.20), vec3(0.45, 0.75, 1.0), step(0.86, h1(wid.x + wid.y * 7.0 + id))) * (0.55 + 0.35 * fi), on);
	m = mix(m, vec3(0.010, 0.006, 0.030), smoothstep(0.0016, 0.0008, top - y) + step(abs(fx - 0.5), 0.5) * step(0.485, abs(fx - 0.5)) * 0.8);
	return m;
}
float peak(float a, float fi) { return (ridge(a * (2.2 + fi * 0.8) + fi * 5.0, fi + 1.0) - 0.42) * (0.30 - fi * 0.05) + 0.015 - fi * 0.045 - 0.05; }
void sky() {
	vec3 d = EYEDIR;
	float y = d.y;
	if (veil_low >= 1.0 && veil_high >= 1.0) { COLOR = veil; } else { // kolmörkt: stjärnor och berg räknas inte i onödan
	vec3 c = mix(horizon, mid, smoothstep(-0.05, 0.16, y));
	c = mix(c, zenith, smoothstep(0.10, 0.62, y));
	float sd = max(dot(d, LIGHT0_DIRECTION), 0.0);
	float md = 0.0;
	if (night > 0.5) {
		vec2 sg = vec2(atan(d.x, -d.z) * 46.0 * sqrt(max(1.0 - y * y, 0.02)), asin(y) * 46.0); // stjärnor: varannan liten prick, några få med strålar
		for (int i = 0; i < 2; i++) {
			vec2 q = sg * (i == 0 ? 1.0 : 0.37); vec2 id = floor(q); vec2 f = fract(q) - 0.5 - (vec2(h2(id + 3.1), h2(id + 9.7)) - 0.5) * 0.7;
			float pick = h2(id + float(i) * 40.0);
			float star = i == 0 ? smoothstep(0.075, 0.03, length(f)) * step(0.72, pick) : (smoothstep(0.055, 0.03, length(f)) + smoothstep(0.012, 0.004, min(abs(f.x), abs(f.y))) * smoothstep(0.16, 0.05, length(f))) * step(0.90, pick);
			c += min(star, 1.0) * mix(vec3(0.75, 0.82, 1.0), vec3(1.0, 0.85, 0.6), h2(id + 5.0)) * (0.35 + 0.65 * fract(pick * 37.0)) * smoothstep(0.02, 0.22, y);
		}
		vec3 mr = normalize(cross(vec3(0.0, 1.0, 0.0), moon_dir)); vec3 mu = cross(moon_dir, mr);
		vec2 m = vec2(dot(d, mr), dot(d, mu)); md = dot(d, moon_dir) > 0.0 ? length(m) : 9.0;
		c += vec3(0.42, 0.34, 0.62) * (exp(-md * 7.0) * 0.55 + exp(-md * 24.0) * 0.6);
		if (md < 0.075) {
			vec2 k = m / 0.075;
			vec3 mc = vec3(1.0, 0.90, 0.66) * 1.25;
			float crater = 1e3;
			crater = min(crater, length(k - vec2(-0.30, 0.25)) - 0.27); crater = min(crater, length(k - vec2(0.38, 0.42)) - 0.15); crater = min(crater, length(k - vec2(0.18, -0.35)) - 0.23);
			crater = min(crater, length(k - vec2(-0.52, -0.32)) - 0.12); crater = min(crater, length(k - vec2(0.66, -0.08)) - 0.10);
			mc = mix(mc, vec3(0.92, 0.70, 0.44), smoothstep(0.02, -0.02, crater));
			mc = mix(mc, vec3(0.80, 0.58, 0.52), smoothstep(0.86, 0.90, length(k - vec2(-0.16, 0.14)))); // skuggad kant
			c = mix(mc, vec3(0.02, 0.012, 0.05), smoothstep(0.945, 0.965, length(k)));
		}
	} else
	c += sun_glow * (pow(sd, 9.0) * 0.34 + pow(sd, 90.0) * 0.6);
	// tunna slöjmoln
	vec2 cu = d.xz / max(y + 0.12, 0.05);
	float cl = vn2(cu * vec2(0.9, 2.6)) * 0.5 + vn2(cu * vec2(2.1, 6.3)) * 0.3 + vn2(cu * vec2(5.0, 15.0)) * 0.2;
	if (toon > 0.5) { // molnen får en tydlig kant och en skuggad undersida
		float e = smoothstep(0.02, 0.25, y);
		c = mix(c, mix(mix(c, cloud, 0.55), cloud, smoothstep(0.665, 0.680, cl)), smoothstep(0.600, 0.612, cl) * e * min(clouds * 1.15, 1.0));
	} else
	c = mix(c, cloud, smoothstep(0.52, 0.86, cl) * smoothstep(0.02, 0.25, y) * clouds);
	if (night < 0.5 && sd > cos(sun_size)) { c = sun_color; }
	float a = atan(d.x, -d.z);
	if (night > 0.5 && wild < 0.5) { // en mörk ås, sedan staden
		float hgt = peak(a, 0.0) * 0.75 + 0.01;
		if (y < hgt) { c = mix(peak_shade, haze, smoothstep(0.10, -0.02, y) * 0.7); c = mix(c, vec3(0.02, 0.012, 0.05), smoothstep(0.0022, 0.0012, hgt - y)); }
		c = town(c, a, y, 0.0); c = town(c, a, y, 1.0);
	} else
	for (int i = 0; i < 3; i++) { // tre bergskedjor, närmast sist
		float fi = float(i);
		float hgt = peak(a, fi);
		if (y < hgt && toon > 0.5) { // solsida och skuggsida med vass gräns ner från varje topp, och tusch längs kammen
			float down = hgt - y; float near = min(down, 0.12); float w = 0.010 + near * 0.35; // långt under kammen (syns bara från en brant backe) ska skuggorna inte flyta ihop till mönster
			float zig = (vn2(vec2(a * 46.0, y * 70.0 + fi * 9.0)) - 0.5) * near * 0.9;
			float slope = peak(a + zig + w, fi) - peak(a + zig - w, fi);
			float lit = smoothstep(-0.0008, 0.0008, slope * sign(LIGHT0_DIRECTION.x) * -1.0 + 0.10 * w);
			vec3 m = mix(peak_shade, peak_lit, lit);
			float rock = step(0.70 + down * 1.6, vn2(vec2(a * 74.0 + y * 30.0, y * 190.0)));
			m = mix(m, mix(vec3(0.10, 0.15, 0.33), vec3(0.30, 0.33, 0.46), lit) * mix(1.0, 0.25, night), rock * 0.75);
			c = mix(m, haze, (0.50 - fi * 0.15 + smoothstep(0.08, -0.06, y) * 0.40) * haze_amount);
			c = mix(c, haze, smoothstep(-0.10, -0.32, y) * 0.6);
			float line = 0.0010 + 0.0012 * vn(a * 70.0);
			c = mix(c, vec3(0.03, 0.05, 0.14) * mix(1.0, 0.3, night), smoothstep(line + 0.0006, line, down) * (0.45 + fi * 0.2));
		} else if (y < hgt) {
			float shade = ridge(a * 9.0 + y * 7.0 + fi, fi + 4.0);
			float lit = smoothstep(0.35, 0.75, shade + dot(normalize(vec3(d.x, 0.0, d.z)), normalize(vec3(LIGHT0_DIRECTION.x, 0.0, LIGHT0_DIRECTION.z))) * -0.18);
			vec3 m = mix(peak_shade, peak_lit, lit);
			float rock = smoothstep(0.60, 0.80, vn2(vec2(a * 60.0, y * 140.0)) + (0.05 - (hgt - y)) * 1.2);
			m = mix(m, vec3(0.30, 0.29, 0.34), rock * 0.6);
			c = mix(m, haze, (0.52 - fi * 0.13 + smoothstep(0.10, -0.06, y) * 0.35) * haze_amount);
		}
	}
	c = mix(c, veil, mix(veil_low, veil_high, smoothstep(0.0, 0.7, y)));
	COLOR = c;
	}
}
