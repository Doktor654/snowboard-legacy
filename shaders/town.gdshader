shader_type spatial;
render_mode specular_disabled;
// Slaskköpings hus och saker. Färgen ligger i nätet (COLOR.rgb), COLOR.a = eget ljus / 4, UV = meter eller 0-1, UV2.x = mönster, UV2.y = slump.
// Mönster: 0 slätt, 1 tegel, 2 puts, 3 fönster, 4 höghus långt bort, 5 snö, 6 markis, 7 takpannor, 8 skyltfönster, 9 korrugerad plåt, 10 panel
uniform float toon = 1.0;
varying float dotr;
varying float dota;
varying float soft;
float h1(float p) { p = fract(p * 0.1031); p *= p + 33.33; return fract(p * (p + p)); }
float h2(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float vn(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y); }
float box2(vec2 p, vec2 b) { vec2 q = abs(p) - b; return max(q.x, q.y); }
// linje av bredden w, mjuk exakt en bildpunkt
float ln(float d, float w, float a) { return 1.0 - smoothstep(w - a, w + a, abs(d)); }

vec3 lit_colour(float s) {
	float k = h1(s * 91.7);
	if (k > 0.94) { return vec3(0.35, 0.95, 1.0); }
	if (k > 0.88) { return vec3(1.0, 0.30, 0.55); }
	return mix(vec3(1.0, 0.50, 0.10), vec3(1.0, 0.76, 0.28), h1(s * 17.3));
}

void fragment() {
	vec3 c = pow(COLOR.rgb, vec3(2.2)); float glow = COLOR.a > 0.995 ? 0.0 : COLOR.a * 4.0; vec3 em = c * glow;
	int pat = int(UV2.x + 0.5); float seed = UV2.y; vec2 u = UV;
	vec2 fw = fwidth(u); float foot = max(fw.x, fw.y);
	soft = pat == 5 ? 1.0 : 0.0;
	float own = 0.10; // husens färg ska gå att se även i mörkret
	if (pat == 1) { // tegel: tecknat i fläckar, inte överallt
		float r = floor(u.y / 0.20); vec2 q = vec2(u.x / 0.52 + 0.5 * mod(r, 2.0), u.y / 0.20); vec2 id = floor(q); vec2 f = fract(q);
		float patch_ = smoothstep(0.50, 0.56, vn(id * vec2(0.42, 0.30) + seed * 40.0)); float a = fw.y / 0.20;
		float l = max(ln(min(f.y, 1.0 - f.y), 0.07, a), ln(min(f.x, 1.0 - f.x), 0.035, fw.x / 0.52));
		float fade = 1.0 - smoothstep(0.035, 0.10, foot);
		c *= 1.0 - 0.55 * l * patch_ * fade;
		c *= 1.0 + 0.30 * (h2(id + seed) - 0.5) * patch_ * fade;
	} else if (pat == 2) { // puts: några sprickor och fläckar
		float p = vn(u * 0.45 + seed * 30.0); c *= 1.0 - 0.16 * smoothstep(0.62, 0.66, p);
	} else if (pat == 10) {
		float f = fract(u.y / 0.28); c *= 1.0 - 0.45 * ln(min(f, 1.0 - f), 0.05, fw.y / 0.28) * (1.0 - smoothstep(0.05, 0.14, foot));
	} else if (pat == 9) {
		float f = abs(fract(u.x / 0.30) - 0.5) * 2.0; c *= 1.0 - 0.38 * smoothstep(0.45, 0.55, f) * (1.0 - smoothstep(0.08, 0.2, foot));
	} else if (pat == 7) {
		float r = floor(u.y / 0.34); vec2 q = vec2(u.x / 0.42 + 0.5 * mod(r, 2.0), u.y / 0.34); vec2 f = fract(q) - vec2(0.5, 0.0);
		float d = length(f * vec2(1.0, 0.95)) - 0.5; c *= 1.0 - 0.5 * ln(d, 0.06, foot / 0.34) * (1.0 - smoothstep(0.06, 0.16, foot));
	} else if (pat == 6) {
		c = fract(u.x / 0.9) < 0.5 ? c : vec3(0.90, 0.82, 0.66); own = 0.22;
	} else if (pat == 3) { // fönster
		float on = step(0.45, glow); vec2 p = u - 0.5;
		if (on > 0.5) {
			vec3 l = lit_colour(seed); float kind = h1(seed * 53.1);
			vec3 k = l * mix(0.72, 1.12, smoothstep(0.1, 0.9, u.y)); // ljusare vid lampan
			if (kind < 0.42) { // gardiner
				float w = 0.20 + 0.10 * sin(u.y * 3.1); float cu = step(0.5 - w, abs(p.x)); k = mix(k, l * vec3(0.55, 0.36, 0.34), cu); k *= 1.0 - 0.25 * cu * step(0.5, fract(u.x * 18.0));
			} else if (kind < 0.56) { // rullgardin
				k = mix(k, l * 0.62, step(0.52, u.y)); k = mix(k, l * 0.25, ln(u.y - 0.52, 0.012, fw.y));
			} else if (kind < 0.70) { // krukväxt
				float pot = box2(p - vec2(0.05, -0.42), vec2(0.10, 0.09)); float leaf = 1.0;
				for (int i = 0; i < 5; i++) { vec2 q = p - vec2(0.05 + (float(i) - 2.0) * 0.075, -0.20 + 0.06 * h1(float(i) + seed * 9.0)); leaf = min(leaf, length(q * vec2(1.6, 0.8)) - 0.10); }
				k = mix(k, vec3(0.05, 0.02, 0.06), step(min(pot, leaf), 0.0));
			} else if (kind < 0.78) { // någon tittar ut
				float body = min(length(p - vec2(0.02, -0.02)) - 0.13, max(length((p - vec2(0.02, -0.58)) * vec2(1.0, 0.8)) - 0.32, -(p.y + 0.62)));
				k = mix(k, vec3(0.06, 0.02, 0.07), step(body, 0.0));
			} else if (kind < 0.83) { // tv
				float t = floor(TIME * 7.0 + seed * 90.0); k = vec3(0.25, 0.55, 1.0) * (0.55 + 0.6 * h1(t));
			}
			em = k * 1.25; c = k * 0.2;
		} else { // släckt: mörkt glas med två sneda blänk
			float d = u.x * 0.8 + u.y; float s = step(0.62, fract(d * 0.8 + seed)) * step(fract(d * 0.8 + seed), 0.74) + step(0.80, fract(d * 0.8 + seed)) * step(fract(d * 0.8 + seed), 0.84);
			c = vec3(0.016, 0.018, 0.075); em = mix(vec3(0.010, 0.012, 0.055), vec3(0.09, 0.12, 0.38), s);
		}
		own = 0.0;
	} else if (pat == 8) { // skyltfönster: hyllor med varor och folk
		vec2 q = vec2(u.x, u.y); vec3 l = c; vec3 k = l * mix(0.75, 1.25, smoothstep(0.0, 1.0, u.y));
		float sh = floor(q.y * 3.0); float cell = q.x * 2.6 + sh * 0.37; float id = floor(cell); vec2 f = vec2(fract(cell) - 0.5, fract(q.y * 3.0));
		float tall = 0.28 + 0.45 * h2(vec2(id, sh) + seed * 60.0); float w = 0.14 + 0.24 * h2(vec2(id, sh) + 7.0 + seed);
		float it = step(abs(f.x), w) * step(f.y, tall) * step(0.12, f.y) * step(0.18, h2(vec2(id, sh) + 3.0)) * step(sh, 1.5);
		vec3 ic = 0.5 + 0.5 * cos(6.283 * (h2(vec2(id, sh) + 11.0) + vec3(0.0, 0.33, 0.67))); k = mix(k, ic * ic * 0.75, it);
		k = mix(k, l * 0.16, step(f.y, 0.09) * step(sh, 1.5) * step(0.5, sh + 0.5));
		em = k * glow; c = k * 0.2; own = 0.0;
	} else if (pat == 4) { // höghus: rutnät av fönster
		vec2 q = u / vec2(1.7, 2.3); vec2 id = floor(q); vec2 f = fract(q); float r = h2(id + seed * 71.0);
		float in_ = step(box2(f - 0.5, vec2(0.27, 0.27)), 0.0); float on = step(0.60, r);
		float far = smoothstep(0.35, 1.2, foot);
		vec3 wc = on > 0.5 ? lit_colour(r * 7.0 + seed) * 0.95 : vec3(0.020, 0.016, 0.07);
		em = mix(c * 0.12, mix(c * 0.12, wc, in_), 1.0 - far * 0.6); c = mix(c, vec3(0.02), in_ * (1.0 - far)); own = 0.0;
	} else if (pat == 5) { c = vec3(0.82, 0.86, 0.96); own = 0.05; }
	if (pat == 1 || pat == 2 || pat == 10) { // varmt återsken från gatan, löses upp i prickar uppåt
		float b = exp(-max(u.y, 0.0) / 2.6) * 0.8; vec2 g = mat2(vec2(0.7071, 0.7071), vec2(-0.7071, 0.7071)) * u / 0.26; float aa = foot / 0.26;
		float d = mix(b, smoothstep(-aa, aa, b * 0.72 - length(fract(g) - 0.5)), toon * (1.0 - smoothstep(0.25, 0.6, aa)));
		em += c * vec3(1.0, 0.52, 0.30) * 0.34 * d;
	}
	vec2 g2 = mat2(vec2(0.7071, 0.7071), vec2(-0.7071, 0.7071)) * u / 0.22; dota = clamp(foot / 0.22, 0.02, 1.0); dotr = length(fract(g2) - 0.5);
	if (pat == 3 || pat == 5 || pat == 0) { dota = 1.0; dotr = 0.35; }
	ALBEDO = c; EMISSION = em + c * own * vec3(0.9, 0.8, 1.2);
	ROUGHNESS = 0.80; METALLIC = 0.0;
}

void light() {
	float nl = dot(NORMAL, LIGHT);
	if (LIGHT_IS_DIRECTIONAL) {
		float s = mix(max(nl, 0.0), smoothstep(0.02, 0.09, nl), toon) * mix(ATTENUATION, smoothstep(0.35, 0.55, ATTENUATION), toon);
		DIFFUSE_LIGHT += s * 0.85 * LIGHT_COLOR / PI;
	} else {
		float a = smoothstep(0.02, 0.60, ATTENUATION * clamp(0.35 + 0.65 * nl, 0.0, 1.0));
		if (toon > 0.5) { a = mix(a * 0.5, 1.0, smoothstep(-dota * 0.7, dota * 0.7, a * 1.2 - dotr)) * smoothstep(0.0, 0.05, a) * mix(1.0, a, dota * 0.6); }
		DIFFUSE_LIGHT += a * LIGHT_COLOR / PI;
	}
}
