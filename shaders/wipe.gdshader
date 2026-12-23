shader_type canvas_item;
// Fem breda penseldrag sveper över skärmen. p 0 -> 1 täcker, 1 -> 2 tar bort igen åt samma håll.
uniform float p = 0.0;
uniform bool wall = false; // sant: draget lämnar väggens bild efter sig i stället för ren färg
uniform float aspect = 1.7778;
uniform vec3 hot : source_color = vec3(1.0, 0.184, 0.49);
uniform vec3 yel : source_color = vec3(1.0, 0.769, 0.18);
uniform vec3 deep : source_color = vec3(0.13, 0.085, 0.27);
uniform vec3 deep2 : source_color = vec3(0.20, 0.13, 0.40);

float h1(float n) { return fract(sin(n * 91.345) * 47453.5453); }
float h2(vec2 v) { return fract(sin(dot(v, vec2(12.9898, 78.233))) * 43758.5453); }
float vn(vec2 v) { vec2 i = floor(v); vec2 f = fract(v); f = f * f * (3.0 - 2.0 * f); return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y); }

void fragment() {
	vec2 q = vec2(SCREEN_UV.x * aspect, SCREEN_UV.y);
	float a = -0.16; q = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * q;
	float across = q.y * 4.2 + 1.0 + (vn(vec2(q.x * 2.0, 3.0)) - 0.5) * 0.25; // vilket drag
	float id = floor(across); float in_ = fract(across);
	float back = mod(id, 2.0); // vartannat drag går åt andra hållet
	float u = q.x / (aspect + 0.35); u = back > 0.5 ? 1.0 - u : u; u += 0.08;
	float rag = vn(vec2(across * 34.0, q.x * 2.2)) * 0.10 + vn(vec2(across * 9.0, q.x * 5.0)) * 0.05 + abs(in_ - 0.5) * 0.10;
	float late = h1(id + 3.0) * 0.28;
	float go = clamp((p < 1.0 ? p : p - 1.0) * 1.34 - late, 0.0, 1.06) * 1.45 - 0.15;
	float d = go - u - rag; // > 0: draget har passerat
	float cov = smoothstep(0.0, 0.004, d);
	vec3 base = wall ? COLOR.rgb : mix(deep, deep2, step(length(fract(mat2(vec2(0.707, 0.707), vec2(-0.707, 0.707)) * q * 46.0) - 0.5), 0.10 + 0.34 * q.y));
	vec3 c = base;
	if (p < 1.0) {
		float s = vn(vec2(across * 40.0, q.x * 1.5));
		c = d < 0.22 + s * 0.06 ? yel : base;
		c = d < 0.15 + s * 0.07 ? hot * (0.90 + 0.10 * step(0.5, s)) : c;
		COLOR = vec4(p <= 0.0 ? base : c, p <= 0.0 ? 0.0 : (p >= 0.999 ? 1.0 : cov));
	} else {
		c = d > -0.10 ? hot : base; c = d > -0.035 ? yel : c;
		COLOR = vec4(p <= 1.001 ? base : c, p >= 2.0 ? 0.0 : 1.0 - cov);
	}
}
