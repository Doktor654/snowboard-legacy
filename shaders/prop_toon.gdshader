shader_type spatial;
render_mode specular_disabled;
// Tecknad version av prop.gdshader, samma värden. Comic byter shader när Cartoon slås av och på.
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform vec3 tint : source_color = vec3(1.0);
uniform float rough = 0.85;
uniform float metal = 0.0;
uniform bool bold = false; // fet kontur, läses av comic.gdshader
uniform float sway = 0.0;
uniform float variation = 0.0;
uniform float frost = 0.25;
uniform float glow = 0.0;
uniform float relief = 0.0; // hur mycket texturen buktar
uniform float strands = 0.0; // barrens streck
uniform float tree_fade = 0.0; // granar: härifrån och TREE_FADE meter ut tar impostorbilden över (0 = inte en gran)
global uniform vec3 tree_eye; // den riktiga kamerans plats, även i skuggpasset
varying float rnd;
varying vec3 wn;
varying vec3 wp;
varying float tree_keep;
float h3(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
float vn3(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	rnd = fract(sin(dot(o.xz, vec2(12.98, 78.23))) * 43758.5);
	tree_keep = tree_fade > 0.0 ? 1.0 - smoothstep(tree_fade, tree_fade + 10.0, distance(tree_eye, o)) : 1.0;
	if (tree_keep <= 0.0) VERTEX = vec3(0.0); // impostorn har tagit över helt
	if (sway > 0.0) VERTEX.xz *= max(smoothstep(0.8, 4.6, distance(CAMERA_POSITION_WORLD.xz, o.xz)), 0.04); // en gran som kameran är på väg in i smalnar av, så att den aldrig skymmer åkaren
	VERTEX.x += sway * VERTEX.y * VERTEX.y * 0.0009 * sin(TIME * 1.3 + rnd * 20.0);
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	if (tree_keep < 1.0 && fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715)))) >= tree_keep) discard; // samma mönster som impostorn, så de delar pixlarna
	vec3 c = texture(tex, UV).rgb * tint;
	c *= 1.0 + (rnd - 0.5) * variation;
	float ao = COLOR.r;
	float foot = length(fwidth(wp));
	if (relief > 0.0 && foot < 0.05) { // ljusskillnaden i texturen får ytan att bukta
		vec2 dx = dFdx(UV); vec2 dy = dFdy(UV);
		float l0 = dot(texture(tex, UV).rgb, vec3(0.333));
		float bx = dot(texture(tex, UV + dx).rgb, vec3(0.333)) - l0; float by = dot(texture(tex, UV + dy).rgb, vec3(0.333)) - l0;
		vec3 px = dFdx(VERTEX); vec3 py = dFdy(VERTEX);
		vec3 r1 = cross(py, NORMAL); vec3 r2 = cross(NORMAL, px);
		float det = dot(px, r1);
		NORMAL = normalize(abs(det) * NORMAL - sign(det) * (bx * r1 + by * r2) * relief * 0.02 * (1.0 - smoothstep(0.02, 0.05, foot)));
	}
	if (strands > 0.0 && foot < 0.14) {
		float s = vn3(wp * vec3(34.0, 9.0, 34.0)) * 0.6 + vn3(wp * vec3(11.0, 5.0, 11.0)) * 0.4;
		c *= 1.0 + (s - 0.5) * strands * (1.0 - smoothstep(0.03, 0.14, foot));
	}
	float up = clamp(frost * 1.25, 0.0, 1.0) * smoothstep(0.45, 0.9, wn.y);
	if (up > 0.0) { // frosten ligger i mjuka fläckar på ovansidorna
		float n = vn3(wp * 7.0) * 0.6 + vn3(wp * 23.0) * 0.4;
		c = mix(c, vec3(0.88, 0.9, 0.95), up * smoothstep(0.30, 0.50, n));
	}
	if (strands > 0.5) { c = c * vec3(1.35, 1.75, 1.25) + vec3(0.0, 0.012, 0.010); } // barren blir gröna i stället för svarta
	ALBEDO = c * mix(vec3(0.42, 0.42, 0.52), vec3(1.0), ao);
	ROUGHNESS = bold ? 0.80 : (strands > 0.5 ? 0.70 : 1.0); METALLIC = 0.0;
	EMISSION = c * glow;
}

void light() { // solsida och skuggsida, ingen övertoning
	float s = smoothstep(0.02, 0.09, dot(NORMAL, LIGHT)) * smoothstep(0.35, 0.55, ATTENUATION);
	DIFFUSE_LIGHT += s * 0.85 * LIGHT_COLOR / PI;
}
