shader_type spatial;
// Tecknad rök: bollar som smälter ihop till ett moln. Ritas i två varv: först alla lite större i bläck, sedan alla fyllda
// ovanpå, så att det bara blir en kant runt hela molnet.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform bool ink_pass = false;
uniform vec3 light_col : source_color = vec3(0.95, 0.95, 0.92);
uniform vec3 shade_col : source_color = vec3(0.83, 0.83, 0.90);
uniform vec3 ink : source_color = vec3(0.10, 0.08, 0.15);
varying float seed;

void vertex() {
	seed = INSTANCE_CUSTOM.r * 40.0;
	float s = length(MODEL_MATRIX[0].xyz);
	vec3 at = (VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0)).xyz;
	s *= smoothstep(0.15, 0.9, -at.z); // krymper nära kameran: aldrig en vägg av rök framför en
	float edge = ink_pass ? clamp(0.0062 * -at.z, 0.0012, 0.05) : 0.0; // kanten är lika tjock på håll som nära
	vec2 v = VERTEX.xy * (s + edge * smoothstep(0.0, 0.006, s));
	VERTEX = (INV_VIEW_MATRIX * vec4(at + vec3(v, 0.0), 1.0)).xyz;
	MODELVIEW_MATRIX = VIEW_MATRIX;
}

float puff(vec2 p) {
	float d = length(p) - 0.60;
	for (int i = 0; i < 5; i++) {
		float a = seed + float(i) * 1.2566 + 0.4 * sin(seed * 3.1 + float(i));
		d = min(d, length(p - vec2(cos(a), sin(a)) * 0.42) - (0.32 + 0.09 * sin(seed * 5.0 + float(i) * 2.3)));
	}
	return d;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0; p.y = -p.y;
	float d = puff(p);
	float w = fwidth(d) + 0.001;
	float lit = smoothstep(-0.02, 0.02, 0.62 - length(p - vec2(-0.20, 0.26)));
	ALBEDO = ink_pass ? ink : mix(shade_col, light_col, lit);
	ALPHA = 1.0 - smoothstep(-w, w, d);
}
