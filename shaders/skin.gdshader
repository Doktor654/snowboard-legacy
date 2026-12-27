shader_type spatial;
render_mode diffuse_burley;
// Hud. Ansiktet har målade masker (rodnad, skugga, läpp, stubb, hårbotten, bryn, linjer, fräknar), händerna har bara vertexfärg.
uniform sampler2D mask_a : filter_linear_mipmap_anisotropic, hint_default_black;
uniform sampler2D mask_b : filter_linear_mipmap_anisotropic, hint_default_black;
uniform sampler2D mask_c : filter_linear_mipmap_anisotropic, hint_default_black;
uniform sampler2D pore : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool face = false;
uniform vec3 tone = vec3(0.60, 0.335, 0.225); // linjära värden
uniform vec3 hair = vec3(0.26, 0.145, 0.065);
uniform float stub = 0.0;
uniform float scalp = 1.0;
uniform float freckles = 0.0;
uniform float makeup = 0.0;
uniform float neck = 0.0;
uniform int veil = 0; // tyg för ansiktet, huden under göms: 1 duk, 2 huva med ögonöppning, 3 rånarluva, 4 huva under hakan, 5 tub
uniform float cut_lo = 0.0; // armen är gömd under ärmen
uniform float cut_hi = 2.0; // och under vanten
uniform float lager = 0.0; // se cloth.gdshader
void vertex() {
	if (lager != 0.0 && !IN_SHADOW_PASS) {
		vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		VERTEX += transpose(mat3(MODEL_MATRIX)) * (PROJECTION_MATRIX[3][3] == 1.0 ? INV_VIEW_MATRIX[2].xyz : normalize(CAMERA_POSITION_WORLD - at)) * lager;
	}
}
bool bare(float an, float z) { // hud som syns i huvans öppningar, med marginal
	if (veil == 2) { return an < 0.86 && abs(z - 0.1035) < 0.026; }
	if (veil == 3) { return an < 0.70 && (abs(z - 0.1035) < 0.0205 || abs(z - 0.0415) < 0.019); }
	if (veil == 4) { return an < 1.05; }
	return z > (an < 0.8 ? 0.070 : mix(0.070, 0.108, smoothstep(0.8, 1.5, an)) - 0.034 * smoothstep(1.75, 2.6, an));
}
void fragment() {
	LIGHT_VERTEX = VERTEX - VIEW * lager;
	float ao = COLOR.r;
	vec3 base = tone, c;
	float dark = 1.0 - smoothstep(0.24, 0.40, base.r);
	vec3 warm = base * vec3(1.06, 0.66, 0.60), deep = base * vec3(0.60, 0.43, 0.37);
	float rough = 0.56, d = 1.0;
	if (face) {
		float an = abs(UV.x - 0.5) * 6.2832;
		float fz = COLOR.g * 0.30 - 0.09;
		if (veil > 1 && (COLOR.b > 0.5 || !bare(an, fz))) { discard; }
		if (veil == 1 && an < 1.5 && COLOR.g * 0.30 - 0.09 < mix(0.066, 0.040, smoothstep(0.0, 0.9, an))) { discard; }
		if (COLOR.g * 0.30 - 0.09 < mix(-0.10, -0.027, smoothstep(0.75, 1.15, an)) + 0.016 * smoothstep(1.9, 2.5, an)) { discard; } // nacken innanför kragen
		vec3 a = texture(mask_a, UV).rgb, b = texture(mask_b, UV).rgb, m = texture(mask_c, UV).rgb;
		float ear = COLOR.b;
		c = mix(base, warm, clamp(a.r + ear * 0.55, 0.0, 1.0) * mix(0.62, 0.45, dark));
		c = mix(c, deep, a.g * (1.0 - ear));
		c *= 1.0 + (m.b - 0.5) * 0.5;
		c = mix(c, base * vec3(0.58, 0.40, 0.32), m.g * freckles * 0.8);
		vec3 lip = base * mix(mix(vec3(0.86, 0.56, 0.54), vec3(0.84, 0.40, 0.41), makeup), vec3(1.02, 0.70, 0.70), dark);
		c = mix(c, lip, a.b * 0.88);
		c = mix(c, min(hair * 0.5, vec3(0.09)), b.b * mix(0.45, 0.30, makeup));
		c = mix(c, deep * 0.30, m.r);
		c = mix(c, hair * 0.4 + base * 0.10, b.r * stub * 0.75);
		c = mix(c, hair * 0.40 + base * 0.03, b.g * (1.0 - ear) * scalp);
		rough = mix(0.55, 0.36, a.b); rough = mix(rough, 0.46, a.r);
		NORMAL_MAP = texture(pore, UV * vec2(28.0, 14.0)).rgb;
		NORMAL_MAP_DEPTH = 0.35 * (1.0 - a.b) * (1.0 - smoothstep(1.0, 3.0, length(VERTEX)));
	} else {
		float u = COLOR.g * 0.6;
		if (u < cut_lo || u > cut_hi) { discard; }
		float w = (COLOR.b - 0.5) * 2.0;
		c = mix(base, warm, clamp(w * 1.4, 0.0, 1.0));
		c = mix(c, base * vec3(1.10, 0.98, 0.94) + 0.05, COLOR.a * 0.75);
		c = mix(c, deep, neck);
		if (neck > 0.0) { ao = max(ao, 0.80); } // bröstet vid halsen: den instängda skuggan blev en rödbrun fläck
		rough = mix(0.60, 0.32, COLOR.a);
	}
	ALBEDO = c * mix(vec3(0.42, 0.26, 0.24), vec3(1.0), smoothstep(0.0, 0.95, ao));
	ROUGHNESS = rough; SPECULAR = 0.42;
	BACKLIGHT = c * vec3(0.22, 0.09, 0.06);
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.5);
	EMISSION = c * rim * vec3(1.0, 0.72, 0.5) * 0.10 + c * vec3(0.075, 0.035, 0.018); // ljus som sprids i huden
}
