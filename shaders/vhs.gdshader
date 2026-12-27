shader_type canvas_item;
// Filmarens band: 4:3, darr och brus. Ingen oskärpa: färgen glider lite i sidled mot det skarpa, som på ett riktigt band.
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear;
uniform sampler2D noise_tex : repeat_enable, filter_nearest; // två kanaler slump
uniform float clock = 0.0; // bandets egen klocka
uniform float jolt = 0.0; // 1 = bandet hoppar till vid ett klipp

float rnd(vec2 p) { return texture(noise_tex, p).r; }

void fragment() {
	float wide = SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	vec2 p = (SCREEN_UV - 0.5) * vec2(wide, 1.0) * 2.0;
	float line = floor((p.y * 0.5 + 0.5) * 240.0);
	float tick = floor(clock * 30.0);
	// raderna darrar en aning, och längst ner tappar huvudet spåret
	float low = smoothstep(0.945, 1.0, p.y);
	float roll = fract(clock * 0.11); float band = smoothstep(0.05, 0.0, abs(p.y * 0.5 + 0.5 - roll * 1.3)) * 0.35;
	float shake = (rnd(vec2(line / 64.0, tick * 0.37)) - 0.5) * (0.0022 + 0.004 * band + 0.05 * jolt) + low * (0.05 + 0.07 * (rnd(vec2(line / 64.0, tick * 0.61)) - 0.5));
	vec2 q = p; q.x += shake + jolt * 0.05 * sin(p.y * 7.0 + clock * 40.0);
	bool inside = abs(p.x) < 1.3333;
	vec2 uv = q / vec2(wide, 1.0) * 0.5 + 0.5;
	vec3 c = texture(screen, uv).rgb;
	vec2 slip = vec2((0.0024 + 0.0012 * sin(clock * 0.9) + 0.012 * band + 0.02 * jolt) / wide, 0.0);
	vec3 b = texture(screen, uv + slip).rgb; vec3 e = texture(screen, uv - slip).rgb;
	float y = dot(c, vec3(0.299, 0.587, 0.114));
	vec3 tone = vec3(b.r - dot(b, vec3(0.299, 0.587, 0.114)), 0.0, e.b - dot(e, vec3(0.299, 0.587, 0.114)));
	tone.g = -(0.299 * tone.r + 0.114 * tone.b) / 0.587;
	c = vec3(y) + tone * 1.12;
	c = mix(c, c * c * (3.0 - 2.0 * c), 0.25);
	c = c * vec3(0.93, 0.95, 0.96) + vec3(0.040, 0.034, 0.050); // videosvart är aldrig riktigt svart
	c *= 1.0 - 0.07 * mod(line, 2.0);
	vec2 g = floor(p * 240.0) / 64.0;
	c += (rnd(g * vec2(0.5, 1.0) + vec2(tick * 0.137, tick * 0.311)) - 0.5) * 0.075;
	float drop = step(0.9985 - 0.02 * band - 0.2 * low - 0.35 * jolt, rnd(vec2(line / 64.0 + 0.3, tick * 0.173))) * step(0.62, rnd(vec2(floor(p.x * 22.0) / 64.0 + tick * 0.21, line / 64.0)));
	c = mix(c, vec3(0.86), drop * 0.75);
	COLOR = vec4(inside ? clamp(c, 0.0, 1.0) : vec3(0.0), 1.0);
}
