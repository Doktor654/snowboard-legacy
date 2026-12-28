// Granar på avstånd: en bakad bild som vänds mot kameran (tools/make_impostors.gd). Ytans riktning är bakad också,
// så solsidan och skuggsidan hamnar rätt. Varje instans: INSTANCE_CUSTOM = (sort + 3 * snönivå, bredd, höjd, botten) i modellens mått.
// I skuggpasset vänds bilden mot solen, så skuggan får granens form.
render_mode cull_disabled, world_vertex_coords;
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D normal_tex : filter_linear_mipmap, repeat_disable;
uniform float kinds = 3.0;
uniform float levels = 6.0; // en rad i bilden per snönivå
#include "res://shaders/treeload.gdshaderinc"
uniform float variation = 0.5; // samma som barrens material
uniform float tree_fade = 45.0; // närmare än så är granen en riktig modell, sedan TREE_FADE meter övergång
global uniform vec3 tree_eye;
varying float tree_show;
varying float snowy;
varying vec3 bb_right;
varying vec3 bb_face;
varying float rnd;
varying flat float kind;
varying flat float row;

void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	rnd = fract(sin(dot(o.xz, vec2(12.98, 78.23))) * 43758.5);
	vec4 d = INSTANCE_CUSTOM;
	kind = d.x; row = floor(d.x / kinds); kind -= row * kinds; // sorten och snönivån delar på ett tal
	tree_show = smoothstep(tree_fade, tree_fade + 10.0, distance(tree_eye, o));
	vec3 f = PROJECTION_MATRIX[3][3] > 0.5 ? INV_VIEW_MATRIX[2].xyz : CAMERA_POSITION_WORLD - o; // ortografisk = solens skuggkamera
	f.y = 0.0;
	f = dot(f, f) > 1e-8 ? normalize(f) : vec3(0.0, 0.0, 1.0);
	vec3 r = vec3(f.z, 0.0, -f.x);
	bb_right = r; bb_face = f;
	float sx = length(MODEL_MATRIX[0].xyz); float sy = length(MODEL_MATRIX[1].xyz);
	VERTEX = o + r * ((UV.x - 0.5) * d.y * sx) + vec3(0.0, (d.w + (1.0 - UV.y) * d.z) * sy, 0.0);
	if (tree_show <= 0.0) VERTEX = o; // granen är en riktig modell här
	NORMAL = f;
}

void fragment() {
	if (tree_show < 1.0 && fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715)))) < 1.0 - tree_show) discard;
	vec2 uv = vec2((kind + UV.x) / kinds, (row + UV.y) / levels);
	vec4 a = texture(albedo_tex, uv);
	vec3 nb = texture(normal_tex, uv).rgb;
	vec2 nxy = nb.rg * 2.0 - 1.0;
	vec3 wn = normalize(bb_right * nxy.x + vec3(0.0, nxy.y, 0.0) + bb_face * sqrt(max(1.0 - dot(nxy, nxy), 0.0)));
	NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);
	vec3 c = a.rgb * (1.0 + (rnd - 0.5) * variation * nb.b);
#ifdef TOON
	c = mix(c, c * vec3(1.35, 1.75, 1.25) + vec3(0.0, 0.012, 0.010), nb.b); // barren blir gröna, som i prop_toon
	ROUGHNESS = 0.70; // märket som säger åt tuschen att det är en gran
#else
	ROUGHNESS = 1.0; SPECULAR = 0.3;
#endif
	METALLIC = 0.0;
	ALBEDO = c; snowy = smoothstep(0.10, 0.25, c.b); // barren och stammen är mörka, snön aldrig
	ALPHA = a.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}

#ifdef TOON
void light() { // samma solsida och skuggsida som prop_toon
	float nl = dot(NORMAL, LIGHT);
	float s = mix(smoothstep(0.02, 0.09, nl) * smoothstep(0.35, 0.55, ATTENUATION), snow_light(nl, ATTENUATION), snowy);
	DIFFUSE_LIGHT += s * 0.85 * LIGHT_COLOR / PI;
}
#endif
