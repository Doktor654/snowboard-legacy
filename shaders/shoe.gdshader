shader_type spatial;
render_mode diffuse_burley, cull_disabled;
// Skorna (tools/blender/shoes.py). En yta per par: vilken färg en punkt har står i COLOR.a, panelernas kanter ritas ur avstånd så att de blir skarpa.
// COLOR: r = skuggning, g = göms i byxbenet (på plösens topp och sulan 0.4 = dras fram), b = avstånd till panelkant, a = zon/16. UV i meter/1.6. UV2 = märkets ruta eller 2 + avstånd till andra kanten.
uniform vec3 pal[14] : source_color; // ordningen står i shoes.py och scripts/rider/shoes.gd
uniform vec3 mark : source_color = vec3(1.0); // märkets färg
uniform sampler2D logo : filter_linear_mipmap_anisotropic, repeat_disable, hint_default_transparent;
uniform sampler2D leather : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D knit : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 tone = vec3(0.60, 0.335, 0.225); // hudens färg, linjär
uniform bool under = true;
uniform float lager = -0.018; // se cloth.gdshader
uniform float lager_plos = 0.010; // plösens övre del ligger utanpå byxbenet

varying float la;

void vertex() {
	float zon = COLOR.a * 16.0;
	la = abs(zon - 6.0) < 0.5 ? mix(lager, lager_plos, min(COLOR.g * 2.5, 1.0)) : (abs(zon - 3.0) < 0.5 ? mix(lager, -0.002, min(COLOR.g * 2.5, 1.0)) : lager);
	if (!IN_SHADOW_PASS) {
		vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		VERTEX += transpose(mat3(MODEL_MATRIX)) * (PROJECTION_MATRIX[3][3] == 1.0 ? INV_VIEW_MATRIX[2].xyz : normalize(CAMERA_POSITION_WORLD - at)) * la;
	}
}

void fragment() {
	if (under && COLOR.g > 0.5) { discard; }
	int z = int(COLOR.a * 16.0 + 0.5);
	LIGHT_VERTEX = VERTEX - VIEW * la;
	vec2 m = vec2(UV.x, 1.0 - UV.y) * 1.6;
	float sd = (COLOR.b - 0.5) * 0.06, px = max(fwidth(sd), 0.00005);
	vec3 c = z == 12 ? tone : pal[z];
	float r = 0.62, met = 0.0, seam = 0.0;
	if (z == 0 || z == 3 || z == 6 || z == 10) { // andra färgen i samma del
		c = mix(c, pal[z + 1], smoothstep(-px, px, sd));
		if (z == 0) {
			seam = exp(-pow(sd / (0.0008 + px * 0.6), 2.0));
			if (UV2.x > 1.4) {
				float s2 = (UV2.x - 2.0) * 0.06, p2 = max(fwidth(s2), 0.00005);
				c = mix(c, pal[2], smoothstep(-p2, p2, s2)); seam *= step(s2, 0.0);
				seam = max(seam, exp(-pow(s2 / (0.0008 + p2 * 0.6), 2.0)));
			}
			c *= 1.0 - 0.50 * seam * clamp(0.0018 / px, 0.0, 1.0);
		}
	}
	vec2 k = vec2(UV2.x, UV2.y); // glTF vänder redan på höjden
	float ink = texture(logo, k).a * float(k.x > 0.0 && k.x < 1.0 && k.y > 0.0 && k.y < 1.0);
	c = mix(c, mark, ink);
	float near = 1.0 - smoothstep(0.0004, 0.0016, fwidth(m.x) + fwidth(m.y));
	if (z == 10 || z == 11) { // frotté
		vec3 d = texture(knit, m * 30.0).rgb; c *= 1.0 + (d.b - 0.55) * 0.5 * near; NORMAL_MAP = vec3(d.rg, 1.0); NORMAL_MAP_DEPTH = 0.6 * near; r = 0.95;
	} else if (z == 5 || z == 6 || z == 7) {
		r = 0.78;
	} else if (z == 8) { r = 0.32; met = 0.15;
	} else if (z == 13) { r = 0.30; c = tone * vec3(1.12, 1.0, 0.98) + 0.06;
	} else if (z == 12) { r = 0.55;
	} else if (z < 3) {
		vec3 d = texture(leather, m * 11.0).rgb; c *= 1.0 + (d.b - 0.55) * 0.18 * near; NORMAL_MAP = vec3(d.rg, 1.0); NORMAL_MAP_DEPTH = 0.22 * near; r = 0.52;
	} else { r = 0.70; }
	bool hud = z == 12 || z == 13;
	ALBEDO = c * mix(hud ? vec3(0.42, 0.26, 0.24) : vec3(0.24, 0.23, 0.29), vec3(1.0), smoothstep(0.0, 1.0, COLOR.r));
	ROUGHNESS = r; METALLIC = met; SPECULAR = 0.35;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = c * rim * vec3(1.0, 0.82, 0.6) * 0.10 + (hud ? c * vec3(0.075, 0.035, 0.018) : vec3(0.0));
}
