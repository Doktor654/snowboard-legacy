shader_type canvas_item;
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear;
uniform float amount = 1.0;
float h(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
	vec2 uv = SCREEN_UV;
	vec3 c = texture(screen, uv).rgb;
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	c = mix(vec3(l), c, 1.0 - 0.18 * amount); // dova färger
	c = mix(c, c * c * (3.0 - 2.0 * c), 0.35 * amount);
	c = mix(c, mix(vec3(0.10, 0.12, 0.17), vec3(1.0, 0.955, 0.86), c), 0.34 * amount); // blåa skuggor, varma högdagrar
	vec2 px = floor(FRAGCOORD.xy / 1.5);
	float g = h(px + fract(TIME * 7.13) * 91.0) - 0.5;
	c += g * 0.085 * amount * (1.0 - 0.55 * l);
	float v = length((uv - 0.5) * vec2(1.05, 0.9));
	c *= 1.0 - smoothstep(0.42, 0.86, v) * 0.42 * amount;
	COLOR = vec4(c, 1.0);
}
