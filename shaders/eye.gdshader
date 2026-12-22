shader_type spatial;
render_mode diffuse_burley;
// Öga: vinkeln från blickens mitt ligger i COLOR.a, höjden i COLOR.b
uniform vec3 iris = vec3(0.13, 0.27, 0.36);
void fragment() {
	float a = COLOR.a * 120.0;
	float up = (COLOR.b - 0.5) * 2.0;
	vec3 c = vec3(0.72, 0.68, 0.64);
	vec3 ic = iris * (0.50 + 1.0 * pow(clamp(a / 25.0, 0.0, 1.0), 1.6));
	c = mix(c, ic, smoothstep(26.0, 24.0, a));
	c = mix(c, iris * 0.10, smoothstep(3.2, 1.0, abs(a - 24.5)));
	c = mix(c, vec3(0.003), smoothstep(11.5, 10.0, a));
	c *= 1.0 - 0.60 * smoothstep(0.08, 0.26, up);
	ALBEDO = c; ROUGHNESS = 0.09; SPECULAR = 0.55;
	float hl = smoothstep(0.988, 0.995, dot(normalize(NORMAL), normalize(VIEW + vec3(-0.30, 0.42, 0.0))));
	EMISSION = vec3(0.7) * hl * smoothstep(34.0, 20.0, a);
}
