shader_type canvas_item;
render_mode unshaded, blend_mix;
// Sprayfärg i färgkartan, se PaintMap. Två sorter i samma ritning, COLOR.a väljer:
// 0 = spår: UV.x meter från mitten, UV.y halva bredden, COLOR.r combons nivå, g styrka, b meter längs spåret (börjar om var 19:e meter)
// 1 = fläck: UV meter från mitten, COLOR.r radie i meter, g styrka, b slumptal
uniform vec3 c1 = vec3(1.0, 0.4, 0.1);
uniform vec3 c2 = vec3(0.1, 0.1, 0.1);
uniform vec3 c3 = vec3(1.0, 0.8, 0.2);
varying vec4 v;
float h2(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float vn(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y); }
// femuddig stjärna, minus inuti
float star(vec2 p, float r) {
	float a = atan(p.x, p.y); float k = 6.2832 / 5.0;
	a = abs(mod(a + k * 0.5, k) - k * 0.5);
	vec2 q = length(p) * vec2(sin(a), cos(a));
	vec2 t = vec2(0.0, r); vec2 u = vec2(sin(k * 0.5), cos(k * 0.5)) * r * 0.46;
	vec2 e = u - t; vec2 n = normalize(vec2(-e.y, e.x));
	return -dot(q - t, n) * sign(dot(-t, n));
}
// droppar utanför kanten, glesare längre ut
float speck(vec2 p, float d, float reach, float size) {
	vec2 i = floor(p / size); vec2 o = vec2(h2(i), h2(i + 17.3)) * 0.6 + 0.2;
	float on = step(h2(i + 41.7), 0.55 * exp(-max(d, 0.0) / reach));
	return on * smoothstep(0.36, 0.18, length(fract(p / size) - o));
}
void vertex() { v = COLOR; }
void fragment() {
	vec3 c = c1; float a;
	if (v.a > 0.5) {
		float r = length(UV); float an = atan(UV.y, UV.x); float s = v.b * 97.0;
		vec2 dir = vec2(cos(an), sin(an));
		float ray = pow(vn(dir * 5.0 + s), 3.0) * 1.5 + 0.25 * vn(dir * 13.0 + s);
		float d = r - v.r * (0.42 + 0.55 * ray);
		c = mix(c1, c3, smoothstep(0.05, 0.0, d + 0.20 * v.r) * step(length(fract(UV * 9.0) - 0.5), 0.46 - 0.40 * r / v.r));
		c = mix(c, c2, smoothstep(-0.085, -0.055, d));
		a = smoothstep(0.02, -0.02, d);
		float dr = speck(UV + s, d, v.r * 0.28, 0.11);
		c = mix(h2(floor((UV + s) / 0.11) + 5.0) > 0.5 ? c1 : c2, c, a); a = max(a, dr * smoothstep(1.0, 0.8, r / (v.r * 1.55)));
	} else {
		float x = UV.x; float hw = UV.y; float along = v.b; float lv = v.r * 10.0;
		float side = sign(x);
		float d = abs(x) - hw * (0.80 + 0.40 * vn(vec2(along * 1.7, side * 3.0 + 9.0)));
		// rinnande färg: smala rinn med en droppe längst ut
		float ci = floor(along / 0.25); vec2 rn = vec2(h2(vec2(ci, side + 5.0)), h2(vec2(ci, side + 11.0)));
		float dl = (0.06 + 0.24 * rn.x) * step(0.80, rn.y) * smoothstep(1.7, 3.0, lv);
		vec2 dp = vec2((fract(along / 0.25) - 0.3 - 0.4 * rn.x) * 0.25, d);
		float drip = length(vec2(dp.x, max(max(dp.y - dl, 0.0), -dp.y))) - mix(0.036, 0.060, smoothstep(dl * 0.5, dl, dp.y));
		if (dl > 0.0) { float k = 0.05; float hh = clamp(0.5 + 0.5 * (drip - d) / k, 0.0, 1.0); d = mix(drip, d, hh) - k * hh * (1.0 - hh); }
		a = smoothstep(0.03, -0.03, d);
		float two = smoothstep(2.4, 2.9, lv);
		// från tre tricks: ränder snett över mitten och mörk kontur
		float band = step(abs(fract(along + abs(x)) - 0.5), 0.19) * smoothstep(0.02, -0.02, d + 0.11);
		c = mix(c, c3, band * two);
		c = mix(c, c2, smoothstep(-0.050, -0.025, d) * two);
		float dr = speck(vec2(x, along), d, 0.05 + 0.02 * lv, 0.10);
		vec3 dc = h2(floor(vec2(x, along) / 0.10) + 5.0) > 0.6 ? c3 : c1;
		c = mix(dc, c, a); a = max(a, dr);
		// från fyra: stjärnor vid sidan av
		if (lv > 3.5) {
			float cell = floor(along / 1.9); float o = h2(vec2(cell, 3.0));
			vec2 p = vec2(x - (o > 0.5 ? 1.0 : -1.0) * (hw + 0.17), (fract(along / 1.9) - 0.5) * 1.9);
			float t = (o - 0.5) * 3.0; p = mat2(vec2(cos(t), sin(t)), vec2(-sin(t), cos(t))) * p;
			float sd = star(p, 0.19 + 0.10 * h2(vec2(cell, 8.0)));
			float in_ = smoothstep(0.075, 0.045, sd);
			c = mix(c, mix(c3, c2, smoothstep(-0.015, 0.015, sd)), in_); a = max(a, in_);
		}
	}
	COLOR = vec4(c, clamp(a * v.g, 0.0, 1.0));
}
