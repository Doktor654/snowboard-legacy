shader_type canvas_item;
// Bildfiltret. Värdena kommer från den valda looken i scripts/world/atmosphere.gd
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_nearest;
uniform float sharpen = 0.5;
uniform float saturation = 0.90;
uniform float contrast = 0.35;
uniform vec3 dark = vec3(0.10, 0.12, 0.17); // färgen svart dras mot
uniform vec3 light = vec3(1.0, 0.955, 0.86); // färgen vitt dras mot
uniform float tint = 0.27;
uniform float vignette = 0.42;
uniform float grain = 0.0425;
uniform float numb = 0.0; // 1 = just kraschat, färgen är borta
uniform float rush = 0.0; // tecknade fartstreck, 0..1
uniform float rush_t = 0.0;
uniform vec2 rush_mid = vec2(0.5); // dit man är på väg
float h(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

// Skärpa som anpassar sig: svag där kontrasten redan är hög, och den får knappt gå utanför grannarnas
// ljusaste och mörkaste värde. Därför blir det inga ljusa ränder runt åkaren och träden.
vec3 crisp(ivec2 p) {
	vec3 c = texelFetch(screen, p, 0).rgb;
	if (sharpen <= 0.0) { return c; }
	ivec2 m = textureSize(screen, 0) - 1;
	vec3 n = texelFetch(screen, clamp(p + ivec2(0, -1), ivec2(0), m), 0).rgb; vec3 s = texelFetch(screen, clamp(p + ivec2(0, 1), ivec2(0), m), 0).rgb;
	vec3 w = texelFetch(screen, clamp(p + ivec2(-1, 0), ivec2(0), m), 0).rgb; vec3 e = texelFetch(screen, clamp(p + ivec2(1, 0), ivec2(0), m), 0).rgb;
	vec3 lo = min(c, min(min(n, s), min(w, e))); vec3 hi = max(c, max(max(n, s), max(w, e)));
	float amp = sqrt(clamp(min(lo.g, 1.0 - hi.g) / max(hi.g, 0.01), 0.0, 1.0));
	float k = -amp * 0.2 * sharpen;
	return clamp((c + (n + s + w + e) * k) / (1.0 + 4.0 * k), lo - 0.012, hi + 0.012);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec3 c = max(crisp(ivec2(FRAGCOORD.xy)), vec3(0.0));
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	float chroma = max(c.r, max(c.g, c.b)) - min(c.r, min(c.g, c.b));
	float sat = saturation > 1.0 ? 1.0 + (saturation - 1.0) * (1.0 - 0.75 * chroma) : saturation; // det som redan är färgstarkt höjs minst
	c = clamp(mix(vec3(l), c, sat), 0.0, 1.0);
	c = mix(c, c * c * (3.0 - 2.0 * c), contrast);
	if (numb > 0.0) {
		float k = dot(c, vec3(0.299, 0.587, 0.114)); k = mix(k, k * k * (3.0 - 2.0 * k), 0.5);
		c = mix(c, mix(vec3(k), c, 0.07), numb);
	}
	c = mix(c, mix(dark, light, c), tint);
	float g = h(floor(FRAGCOORD.xy) + fract(TIME * 7.13) * 91.0) - 0.5;
	c += g * grain * (1.0 - 0.55 * l);
	if (rush > 0.0) { // kilar som far utåt från färdriktningen: vit kärna med tuschkant, aldrig över åkaren
		vec2 q = (uv - rush_mid) * vec2(1.15, 1.0); float r = length(q); float px = SCREEN_PIXEL_SIZE.y;
		float white = 0.0; float ink = 0.0;
		for (int i = 0; i < 2; i++) {
			float n = i == 0 ? 46.0 : 29.0; float a = (atan(q.y, q.x) / 6.28319 + 0.5) * n; float id = floor(a);
			float t = rush_t * (0.85 + 0.5 * h(vec2(id, n))) + h(vec2(id, n + 3.0)); vec2 s = vec2(id + n * 7.0, mod(floor(t), 97.0)); // nytt streck varje varv
			if (h(s) > 0.18 + 0.42 * rush) { continue; }
			float head = mix(0.42, 1.35, fract(t)); float tail = max(head - mix(0.26, 0.60, h(s + 5.0)), 0.36 + 0.10 * h(s + 9.0));
			float k = clamp((r - tail) / max(head - tail, 0.01), 0.0, 1.0); // 0 vid spetsen, 1 ytterst
			float w = mix(0.0016, 0.0050, h(s + 13.0)) * (0.5 + 0.5 * rush) * smoothstep(0.0, 0.75, k) * (1.0 - smoothstep(0.86, 1.0, k)) * smoothstep(0.05, 0.22, head - tail);
			float d = abs(fract(a) - (0.3 + 0.4 * h(s + 17.0))) / n * 6.28319 * r; float on = step(tail, r) * step(r, head) * step(0.0004, w);
			white = max(white, on * (1.0 - smoothstep(w - px, w + px * 0.5, d))); ink = max(ink, on * (1.0 - smoothstep(w + 1.6 * px, w + 3.2 * px, d)));
		}
		c = mix(c, vec3(0.05, 0.07, 0.16), ink * 0.85); c = mix(c, vec3(1.0), white);
	}
	float v = length((uv - 0.5) * vec2(1.05, 0.9));
	c *= 1.0 - smoothstep(0.42, 0.86, v) * vignette;
	COLOR = vec4(c, 1.0);
}
