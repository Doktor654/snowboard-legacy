shader_type spatial;
render_mode diffuse_burley, cull_disabled;
// Kläder: textur med alfa som mask (1 = eget tryck, 0 = färgas av tint), vertexfärg = skuggning
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, hint_default_white;
uniform bool use_tex = false;
uniform vec3 tint : source_color = vec3(0.5);
uniform float rough = 0.9;
uniform float metal = 0.0;
uniform float flutter = 0.0;
uniform float wind = 0.0;
uniform float weave = 0.06;
varying vec3 lp;
float h(vec3 p) { return fract(sin(dot(p, vec3(12.9, 78.2, 37.7))) * 43758.5); }
void vertex() {
	lp = VERTEX;
	float w = flutter * wind;
	VERTEX += NORMAL * w * (sin(TIME * 31.0 + VERTEX.y * 21.0 + VERTEX.x * 9.0) + 0.6 * sin(TIME * 47.0 + VERTEX.z * 27.0));
}
void fragment() {
	vec4 t = texture(tex, UV);
	vec3 c = tint;
	if (use_tex) { c = mix(tint * t.rgb * 1.25, t.rgb, smoothstep(0.7, 0.82, t.a)); }
	c *= 1.0 - weave + weave * 2.0 * h(floor(lp * 420.0));
	float ao = COLOR.r;
	ALBEDO = c * mix(vec3(0.34, 0.33, 0.40), vec3(1.0), ao);
	ROUGHNESS = rough; METALLIC = metal;
	SPECULAR = 0.35;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = c * rim * vec3(1.0, 0.82, 0.6) * 0.16;
}
