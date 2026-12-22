shader_type spatial;
render_mode diffuse_burley;
// Speglande lins: ritar en påhittad utsikt (himmel, bergskam, snö, sol) i reflexen och färgar den med beläggningen.
uniform vec3 tint : source_color = vec3(1.0, 0.42, 0.10);
uniform vec3 tint_b : source_color = vec3(0.82, 0.12, 0.25);
varying vec3 wn;
float n1(float x) { return fract(sin(x * 127.1) * 43758.5); }
float ridge(float x) {
	float r = 0.0, a = 0.10, f = 2.0;
	for (int i = 0; i < 5; i++) { float k = floor(x * f), t = fract(x * f); r += a * mix(n1(k + float(i) * 17.0), n1(k + 1.0 + float(i) * 17.0), t); a *= 0.5; f *= 2.1; }
	return r;
}
void fragment() {
	vec3 r = normalize((INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz);
	float az = atan(r.x, r.z), el = r.y;
	vec3 sky = mix(vec3(0.95, 0.97, 1.0), vec3(0.16, 0.30, 0.58), smoothstep(0.0, 0.75, el));
	float cl = smoothstep(0.45, 0.75, 0.5 + 0.5 * sin(az * 3.0 + el * 9.0 + 2.0 * sin(el * 14.0 + az)));
	sky = mix(sky, vec3(1.0), cl * 0.35 * smoothstep(0.05, 0.3, el));
	float h = ridge(az * 1.3 + 7.0) + 0.02;
	vec3 mt = mix(vec3(0.10, 0.12, 0.17), vec3(0.62, 0.66, 0.74), smoothstep(-0.04, 0.02, el - h + 0.07));
	float st = sin(el * 60.0 / (0.25 - el) + az * 7.0 + 3.0 * sin(az * 5.0));
	vec3 snow = mix(vec3(0.86, 0.90, 0.97), vec3(0.16, 0.19, 0.26), 1.0 - smoothstep(-0.75, 0.0, el)) * (0.97 + 0.03 * st);
	float w = max(fwidth(el), 0.002);
	vec3 env = mix(mt, sky, smoothstep(h - w, h + w, el));
	env = mix(snow, env, smoothstep(-w, w, el));
	float sun = smoothstep(0.985, 0.996, dot(r, normalize(vec3(0.55, 0.52, -0.35))));
	float fr = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	float ed = 1.0 - smoothstep(0.0, 0.10, UV2.x); // mörkare närmast bågen
	vec3 coat = mix(tint_b, tint, 1.0 - smoothstep(0.22, 0.80, UV.y + fr * 0.2));
	vec3 c = env * mix(coat, vec3(1.0), fr * 0.55) * 0.95;
	c += coat * 0.05;
	c *= 1.0 - 0.55 * ed;
	ALBEDO = coat * 0.06;
	EMISSION = c * (0.42 + 0.50 * dot(env, vec3(0.33))) + vec3(1.0, 0.95, 0.85) * sun * 1.6;
	ROUGHNESS = 0.05; SPECULAR = 0.7;
}
