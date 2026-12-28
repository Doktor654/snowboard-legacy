shader_type spatial;
render_mode unshaded, cull_back, fog_disabled;
// Bakar granarnas impostorbild, se tools/make_impostors.gd. mode 0 = färgen som prop.gdshader räknar fram före ljuset,
// mode 1 = ytans riktning sedd från kameran (r, g) och var barren sitter (b).
uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_enable, hint_default_white;
uniform vec3 tint : source_color = vec3(1.0);
uniform float frost = 0.25;
uniform float strands = 0.0;
uniform float needle = 0.0;
uniform float snowy = 0.0; // 1 = snökuddarna
uniform float level = 0.0; // snönivån som bakas
#include "res://shaders/treeload.gdshaderinc"
uniform int mode = 0;
varying vec3 wn;
varying vec3 wp;
float h3(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
float vn3(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
// bilden sparas i sRGB, så värden som ska komma ut exakt skrivs linjärt
vec3 to_linear(vec3 c) { return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(0.04045, c)); }

void vertex() {
	if (snowy > 0.5) VERTEX = tree_melt(VERTEX, UV, level);
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	if (mode == 1) {
		vec3 n = normalize(NORMAL);
		ALBEDO = to_linear(vec3(n.xy * 0.5 + 0.5, needle));
	} else if (snowy > 0.5) {
		ALBEDO = snow_albedo(wn.y, COLOR.r);
	} else {
		vec3 c = texture(tex, UV).rgb * tint;
		if (strands > 0.0) {
			float s = vn3(wp * vec3(34.0, 9.0, 34.0)) * 0.6 + vn3(wp * vec3(11.0, 5.0, 11.0)) * 0.4;
			c *= 1.0 + (s - 0.5) * strands;
		}
		float n = vn3(wp * 7.0) * 0.6 + vn3(wp * 23.0) * 0.4;
		c = mix(c, vec3(0.88, 0.9, 0.95), clamp(frost * 1.25, 0.0, 1.0) * smoothstep(0.45, 0.9, wn.y) * smoothstep(0.30, 0.50, n));
		ALBEDO = c * mix(vec3(0.42, 0.42, 0.52), vec3(1.0), COLOR.r);
	}
}
