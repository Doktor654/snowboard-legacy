shader_type spatial;
render_mode diffuse_burley;
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform vec3 tint : source_color = vec3(1.0);
uniform float rough = 0.85;
uniform float metal = 0.0;
uniform float sway = 0.0;
uniform float variation = 0.0;
uniform float frost = 0.25;
uniform float glow = 0.0;
varying float rnd;
varying vec3 wn;
varying vec3 wp;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	rnd = fract(sin(dot(o.xz, vec2(12.98, 78.23))) * 43758.5);
	VERTEX.x += sway * VERTEX.y * VERTEX.y * 0.0009 * sin(TIME * 1.3 + rnd * 20.0);
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec3 c = texture(tex, UV).rgb * tint;
	c *= 1.0 + (rnd - 0.5) * variation;
	float ao = COLOR.r;
	float n = fract(sin(dot(floor(wp * 9.0), vec3(3.1, 7.7, 5.3))) * 4375.5);
	c = mix(c, vec3(0.88, 0.9, 0.95), frost * smoothstep(0.45, 0.9, wn.y) * step(0.25, n));
	ALBEDO = c * mix(vec3(0.42, 0.42, 0.52), vec3(1.0), ao);
	ROUGHNESS = rough; METALLIC = metal; SPECULAR = 0.3;
	EMISSION = c * glow;
}
