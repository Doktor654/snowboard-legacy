shader_type spatial;
render_mode specular_disabled;
// Snö: manchester i pisten, puder utanför, spår ur spårkartan, glitter och mjukt ljus
uniform sampler2D track_map : filter_linear, repeat_disable, hint_default_black;
uniform sampler2D noise_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 track_rect;
uniform vec3 snow_color : source_color = vec3(0.80, 0.82, 0.865);
uniform vec3 deep_color : source_color = vec3(0.50, 0.60, 0.78);
varying vec3 wp;
varying float groom;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; groom = COLOR.r; }
float trk(vec2 uv) { return texture(track_map, uv).r; }
void fragment() {
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float dist = length(wp - CAMERA_POSITION_WORLD);
	vec2 g = vec2(0.0);
	// spår: höjdskillnad -> normal och skugga
	vec2 uv = (wp.xz - track_rect.xy) / track_rect.zw;
	float t = 0.0;
	if (uv.x > 0.0 && uv.x < 1.0 && uv.y > 0.0 && uv.y < 1.0) {
		float w = 1.0 + dist * 0.05;
		vec2 e = vec2(0.045, 0.055) * w;
		vec2 eu = e / track_rect.zw;
		t = trk(uv);
		float l = trk(uv - vec2(eu.x, 0.0)); float r = trk(uv + vec2(eu.x, 0.0));
		float d = trk(uv - vec2(0.0, eu.y)); float u = trk(uv + vec2(0.0, eu.y));
		g += vec2(r - l, u - d) * -0.085 / (2.0 * e);
		t = (t * 2.0 + l + r + d + u) / 6.0;
	}
	// pistmaskinens räfflor
	float fw = fwidth(wp.x);
	float ridge = groom * (1.0 - smoothstep(0.009, 0.036, fw)) * (1.0 - smoothstep(0.02, 0.25, t));
	g.x += cos(wp.x * 96.0) * 0.32 * ridge;
	float lane = smoothstep(0.0, 0.10, abs(fract(wp.x / 5.2) - 0.5) - 0.02);
	// puder: mjuka drivor
	vec3 n1 = texture(noise_tex, wp.xz * 0.045).rgb - 0.5;
	vec3 n2 = texture(noise_tex, wp.xz * 0.31).rgb - 0.5;
	vec3 n3 = texture(noise_tex, wp.xz * 1.9).rgb - 0.5;
	float near = 1.0 - smoothstep(20.0, 90.0, dist);
	g += n1.xy * mix(0.55, 0.12, groom) + n2.xy * mix(0.50, 0.16, groom) + n3.xy * 0.22 * near;
	n = normalize(vec3(n.x - g.x, n.y, n.z - g.y));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	vec3 c = mix(snow_color, deep_color, clamp(t * 0.62, 0.0, 0.75));
	c *= 1.0 - 0.05 * groom * (1.0 - lane) + n1.b * 0.10;
	c = mix(c, c * vec3(0.97, 0.955, 0.93), groom * 0.5);
	ALBEDO = c;
	ROUGHNESS = 0.95;
	// glitter som byter med blickvinkeln
	vec2 cell = floor(wp.xz * 38.0);
	float sp = hash(cell + floor(dot(VIEW, vec3(23.0, 31.0, 17.0)) * 2.0));
	EMISSION = vec3(1.0, 0.93, 0.8) * step(0.9965, sp) * (1.0 - smoothstep(6.0, 26.0, dist)) * 0.55;
	AO = 1.0 - t * 0.45;
	AO_LIGHT_AFFECT = 0.3;
}
void light() {
	float nl = dot(NORMAL, LIGHT);
	float w = clamp((nl + 0.18) / 1.18, 0.0, 1.0);
	vec3 scatter = mix(vec3(1.0, 0.72, 0.56), vec3(1.0), smoothstep(0.0, 0.45, w));
	DIFFUSE_LIGHT += w * scatter * ATTENUATION * LIGHT_COLOR / PI;
	vec3 h = normalize(LIGHT + VIEW);
	SPECULAR_LIGHT += pow(max(dot(NORMAL, h), 0.0), 24.0) * 0.10 * ATTENUATION * LIGHT_COLOR * clamp(nl * 3.0, 0.0, 1.0);
}
