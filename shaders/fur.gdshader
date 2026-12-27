shader_type spatial;
render_mode diffuse_burley, cull_disabled;
// Tecknad päls: varje tofs går från mörk rot till ljus topp. COLOR: r = rot till topp, g = slump per tofs, b = fläckar, a = skugga.
uniform vec3 root : source_color = vec3(0.10, 0.06, 0.04);
uniform vec3 mid : source_color = vec3(0.32, 0.20, 0.12);
uniform vec3 tip : source_color = vec3(0.60, 0.42, 0.26);
uniform vec3 spot : source_color = vec3(0.10, 0.06, 0.04);
uniform float spots = 0.0;

void fragment() {
	float t = clamp(COLOR.r + (COLOR.g - 0.5) * 0.30, 0.0, 1.0);
	vec3 c = mix(mix(root, mid, smoothstep(0.05, 0.50, t)), tip, smoothstep(0.55, 1.0, t));
	c = mix(c, spot * (0.7 + 0.6 * t), COLOR.b * spots * smoothstep(0.1, 0.4, t));
	c *= 0.93 + 0.15 * COLOR.g;
	c *= 1.0 + 0.16 * sin(UV.x * 26.0 + COLOR.g * 40.0) * smoothstep(0.0, 0.5, t); // strån i tofsen
	ALBEDO = c * mix(vec3(0.50, 0.47, 0.55), vec3(1.0), COLOR.a);
	vec3 n = FRONT_FACING ? NORMAL : -NORMAL;
	NORMAL = n;
	ROUGHNESS = 0.95; SPECULAR = 0.10;
	float rim = pow(1.0 - clamp(dot(n, VIEW), 0.0, 1.0), 3.0);
	EMISSION = c * rim * vec3(1.0, 0.85, 0.65) * 0.18;
	BACKLIGHT = c * 0.18;
}
