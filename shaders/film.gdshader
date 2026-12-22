shader_type canvas_item;
// Provläge: fisheye och videoband, ritas efter bildfiltret. Används bara av tests/scenes/shot_stil.gd.
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear;
uniform float fish = 0.0;
uniform float half_diag = 1.09; // halva bildvinkeln över diagonalen, radianer
uniform float vhs = 0.0;
float h(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
	vec2 uv = SCREEN_UV; vec2 px = SCREEN_PIXEL_SIZE; float asp = px.y / px.x;
	vec3 c;
	if (fish > 0.0) {
		vec2 q = (uv - 0.5) * 2.0 * vec2(asp, 1.0) / length(vec2(asp, 1.0)); float r = length(q);
		float s = tan(r * half_diag) / tan(half_diag) / max(r, 0.0001);
		vec2 u = 0.5 + (uv - 0.5) * mix(1.0, s, 0.75 * fish);
		c = texture(screen, u).rgb;
		vec3 b = 0.25 * (texture(screen, u + px * vec2(1, 0)).rgb + texture(screen, u - px * vec2(1, 0)).rgb + texture(screen, u + px * vec2(0, 1)).rgb + texture(screen, u - px * vec2(0, 1)).rgb);
		c = clamp(c + (c - b) * 0.7, 0.0, 1.0);
		c *= 1.0 - smoothstep(0.80, 0.93, r) * 0.96; // svarta hörn som på en riktig fisheye
	} else {
		float line = floor(uv.y / px.y / 3.0);
		vec2 u = uv + vec2((h(vec2(line, floor(TIME * 24.0))) - 0.5) * 0.0010 + 0.018 * smoothstep(0.965, 1.0, uv.y) * h(vec2(line, 3.0)), 0.0);
		c = texture(screen, u).rgb; float y = dot(c, vec3(0.299, 0.587, 0.114));
		vec3 k = vec3(0.0); // färgen smetar åt höger, ljuset är skarpt
		for (int i = 0; i < 6; i++) { k += texture(screen, u - vec2(px.x * (float(i) * 2.6 - 3.0), 0.0)).rgb; }
		k /= 6.0; c = y + (k - dot(k, vec3(0.299, 0.587, 0.114))) * 1.25;
		c *= 0.93 + 0.07 * sin(uv.y / px.y * 2.0944);
		c += (h(vec2(floor(uv.x / px.x / 2.0), line) + fract(TIME) * 60.0) - 0.5) * 0.06;
		c = mix(c, vec3(0.9), step(0.9965, h(vec2(line, floor(TIME * 12.0)))) * step(h(vec2(floor(uv.x * 40.0), line)), 0.4) * 0.5);
		c *= step(abs(uv.x - 0.5) * asp, 0.6667); // 4:3
	}
	COLOR = vec4(c, 1.0);
}
