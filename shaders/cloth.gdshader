shader_type spatial;
render_mode diffuse_burley, cull_disabled;
// Kläder och utrustning. COLOR: r = skuggning, g = göms under jackan, b = veckens krön/dalar, a = ribb.
// UV är meter/1.6, UV2.x = avstånd till närmaste söm i meter, UV2.y = läge längs sömmen.
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, hint_default_white;
uniform bool use_tex = false; // egen bild rakt av (bräda): alfa = eget tryck, resten färgas
uniform vec3 tint : source_color = vec3(0.5);
uniform float rough = 0.9;
uniform float metal = 0.0;
uniform float flutter = 0.0;
uniform float wind = 0.0;
group_uniforms tyg;
uniform bool cloth = false;
uniform sampler2D detail : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rib_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wear_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float detail_scale = 18.0; // rutor per meter
uniform float detail_amt = 0.6;
uniform float rib_scale = 16.0;
uniform float worn = 0.5;
uniform vec3 stitch : source_color = vec3(0.8, 0.75, 0.6);
uniform float stitch_amt = 0.0;
uniform vec3 rib_tint : source_color = vec3(0.5);
uniform float rib_own = 0.0;
uniform bool under = false; // ligger under jackan
uniform sampler2D map_tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable, hint_default_transparent; // hela plaggets mönster
uniform vec4 map_rect = vec4(0.0); // nedre vänstra hörnet och storlek i meter
uniform bool map_back = false; // bara handryggen
uniform float sleeve_end = 9.0; // ärmen kapas här (under vanten)
uniform sampler2D print_a : source_color, filter_linear_mipmap_anisotropic, repeat_disable, hint_default_transparent;
uniform vec4 rect_a = vec4(0.0); // mitt och storlek i meter
uniform sampler2D print_b : source_color, filter_linear_mipmap_anisotropic, repeat_disable, hint_default_transparent;
uniform vec4 rect_b = vec4(0.0);

uniform float lager = 0.0; // plaggets plats i lagren: så många meter närmare kameran ritas det, så att det som ska ligga under aldrig sticker igenom

varying vec2 flat_m; // plan yta för trycken på bröst och rygg, i meter

void vertex() {
	flat_m = vec2(CUSTOM0.x, 1.0 - CUSTOM0.y) * 1.6;
	float w = flutter * wind * (1.0 - COLOR.a);
	VERTEX += NORMAL * w * (sin(TIME * 31.0 + VERTEX.y * 21.0 + VERTEX.x * 9.0) + 0.6 * sin(TIME * 47.0 + VERTEX.z * 27.0));
	if (lager != 0.0 && !IN_SHADOW_PASS) { // rakt mot kameran: samma plats på skärmen, bara djupet ändras
		vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		VERTEX += transpose(mat3(MODEL_MATRIX)) * (PROJECTION_MATRIX[3][3] == 1.0 ? INV_VIEW_MATRIX[2].xyz : normalize(CAMERA_POSITION_WORLD - at)) * lager;
	}
}

vec4 decal(sampler2D s, vec4 r, vec2 m) {
	vec2 k = (m - r.xy) / max(r.zw, vec2(0.001)) + 0.5;
	vec4 t = texture(s, vec2(k.x, 1.0 - k.y));
	return (r.z > 0.0 && k.x > 0.0 && k.x < 1.0 && k.y > 0.0 && k.y < 1.0) ? t : vec4(0.0);
}

void fragment() {
	if (under && COLOR.g > 0.3) { discard; }
	LIGHT_VERTEX = VERTEX - VIEW * lager; // skuggorna räknas där tyget egentligen är
	float ao = COLOR.r;
	vec3 c = tint;
	float r = rough;
	if (use_tex) { vec4 t = texture(tex, UV); c = mix(tint * t.rgb * 1.25, t.rgb, smoothstep(0.7, 0.82, t.a)); }
	if (cloth) {
		vec2 m = vec2(UV.x, 1.0 - UV.y) * 1.6;
		if (m.y > 0.0 && m.y < 0.62 && 0.74 - m.y > sleeve_end) { discard; }
		float rb = smoothstep(0.35, 0.65, COLOR.a);
		vec2 du = m * detail_scale;
		vec3 d = texture(detail, du).rgb;
		vec3 e = texture(rib_tex, m * rib_scale).rgb;
		d = mix(d, e, rb);
		c = mix(c, mix(c, rib_tint, rib_own), rb);
		vec3 w = texture(wear_tex, m * 1.3).rgb;
		vec3 w2 = texture(wear_tex, m * 5.1 + 0.37).rgb;
		if (map_rect.z > 0.0) {
			vec2 mk = (m - map_rect.xy) / map_rect.zw;
			vec4 mp = texture(map_tex, vec2(mk.x, 1.0 - mk.y));
			if (mk.x < -0.002 || mk.x > 1.002 || /* lite marginal, annars prickar det i sömmen fram på mössor och kepsar */ mk.y < 0.0 || mk.y > 1.0) { mp.a = 0.0; }
			c = mix(c, mp.rgb, mp.a * (map_back ? smoothstep(0.65, 0.35, COLOR.b) : 1.0));
		}
		// tryck, lite krackelerat på vecken
		vec4 p = decal(print_a, rect_a, flat_m);
		vec4 pb = decal(print_b, rect_b, flat_m);
		p = mix(p, pb, step(p.a, pb.a));
		float crack = smoothstep(0.30, 0.46, w2.g + 0.35 * (1.0 - abs(COLOR.b - 0.5) * 2.0));
		c = mix(c, p.rgb, p.a * mix(1.0, crack, worn) * (1.0 - rb));
		// tyg: krön bleks och nöts, dalar samlar smuts
		float hi = smoothstep(0.55, 0.95, COLOR.b), lo = smoothstep(0.45, 0.05, COLOR.b);
		c *= mix(1.0, 0.80 + 0.40 * w.r, worn);
		c = mix(c, c * 1.22 + 0.022, hi * worn * (0.4 + w2.g));
		c = mix(c, c * vec3(0.66, 0.61, 0.56), clamp(lo * 0.8 + smoothstep(0.62, 0.85, w.b) * 0.35, 0.0, 1.0) * worn);
		float sharp = 1.0 - smoothstep(0.25, 0.9, max(length(dFdx(du)), length(dFdy(du))) * 24.0 * 0.12);
		c *= 1.0 + (d.b - 0.55) * 0.55 * detail_amt * mix(0.35, 1.0, sharp);
		// sömmar
		float s = UV2.x, l = 1.0 - UV2.y, px = max(fwidth(s), 0.00005);
		float cr = exp(-pow(s / (0.0011 + px * 0.6), 2.0));
		c *= 1.0 - 0.45 * cr * clamp(0.0022 / px, 0.0, 1.0);
		float row = 1.0 - smoothstep(0.0005, 0.0005 + px * 1.2, abs(abs(s) - 0.0032));
		float dash = smoothstep(0.16, 0.24, abs(fract(l / 0.0052) - 0.5) * 1.0 + 0.0);
		dash = mix(dash, 0.55, smoothstep(0.0008, 0.0026, fwidth(l)));
		c = mix(c, mix(c, stitch, 0.75), row * dash * stitch_amt * clamp(0.0011 / px, 0.0, 1.0));
		NORMAL_MAP = vec3(d.rg, 1.0);
		NORMAL_MAP_DEPTH = detail_amt * sharp * 1.1;
		r = clamp(rough + (w.g - 0.5) * 0.12, 0.05, 1.0);
	}
	ALBEDO = c * mix(vec3(0.24, 0.23, 0.29), vec3(1.0), smoothstep(0.0, 1.0, ao));
	ROUGHNESS = r; METALLIC = metal; SPECULAR = 0.35;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = c * rim * vec3(1.0, 0.82, 0.6) * (cloth ? 0.10 : 0.16);
}
