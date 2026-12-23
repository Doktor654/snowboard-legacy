shader_type spatial;
render_mode unshaded;
// Hamnens vatten: mörkt, med tecknade vågstreck och stadens färger speglade i bitar
varying vec3 wp;
uniform vec3 moon = vec3(-0.22, 0.27, -0.94);
float h2(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float vn(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y); }
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 d = normalize(wp - INV_VIEW_MATRIX[3].xyz); float dist = length(wp - INV_VIEW_MATRIX[3].xyz);
	vec2 side = vec2(-d.z, d.x); vec2 q = vec2(dot(wp.xz, normalize(side)), dot(wp.xz, normalize(d.xz)));
	float w = vn(vec2(q.x * 0.22, q.y * 1.1) + vec2(TIME * 0.12, TIME * 0.5)); float fade = 1.0 - smoothstep(60.0, 240.0, dist);
	vec3 c = mix(vec3(0.012, 0.010, 0.060), vec3(0.055, 0.035, 0.17), smoothstep(0.0, 0.35, 1.0 + d.y));
	c = mix(c, vec3(0.10, 0.08, 0.32), smoothstep(0.60, 0.64, w) * fade);
	float az = atan(d.x, -d.z); float col = floor(az * 26.0); float r = h2(vec2(col, 3.0)); // lodräta stråk av neon
	vec3 nc = r < 0.3 ? vec3(1.0, 0.45, 0.12) : (r < 0.55 ? vec3(1.0, 0.12, 0.42) : (r < 0.75 ? vec3(0.10, 0.75, 1.0) : vec3(1.0, 0.72, 0.2)));
	float st = step(0.45, h2(vec2(col, 9.0))) * smoothstep(0.42, 0.30, abs(fract(az * 26.0) - 0.5) + 0.25 * (w - 0.5)); c = mix(c, nc * 0.75, st * step(0.50, vn(vec2(col * 3.0, q.y * 0.9 + TIME * 0.7))));
	float m = abs(az - atan(moon.x, -moon.z)); c = mix(c, vec3(1.0, 0.88, 0.62), smoothstep(0.075, 0.05, m + (w - 0.5) * 0.05) * step(0.44, w));
	ALBEDO = c;
}
