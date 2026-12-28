// Snö: manchester i pisten, vinddrivor utanför, spår med djup, kanter och uppriven snö, glitter och mjukt ljus.
// Spårkartan: r = höjd (0.5 = orörd), g = uppkört (0 = orörd pist), b = lösa klumpar
uniform sampler2D track_map : filter_linear, repeat_disable, hint_default_black;
uniform sampler2D fine_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wind_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D broken_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float toon = 0.0; // raster i skuggorna, sätts av Comic
uniform vec4 track_rect;
uniform vec3 sun_dir = vec3(0.7357, 0.3584, -0.5748); // mot solen
uniform vec3 snow_color : source_color = vec3(0.80, 0.825, 0.875);
uniform vec3 deep_color : source_color = vec3(0.60, 0.72, 0.90);
uniform float sparkle = 1.0;
uniform float SPAN = 0.30; // meter mellan svart och vitt i höjdkanalen
uniform float shade_dist = 60.0; // spårens skuggor räknas så här långt bort (kvaliteten sänker den)
uniform float glitter_dist = 70.0; // glittret räknas så här långt bort
#ifdef DEEP
// Djupsnö: närmast åkaren ritas snön av ett fint nät som trycks ner i spåren. Där har den vanliga marken ett hål.
uniform sampler2D height_map : filter_nearest, repeat_disable; // r = höjd, g = 1 där marken är ett stup, ba = lutning. En punkt per halvmeter
uniform float ice_s = 99999.0; // härifrån är det is
uniform vec4 patch_rect; // mitten x z, halva storleken x z
const vec2 HM = vec2(-37.5, 0.5); // första kolumnen, meter per punkt
bool in_patch(vec2 p) {
	ivec2 c = ivec2(floor((p - vec2(HM.x, track_rect.y)) / HM.y));
	vec2 d = abs(p - patch_rect.xy) - patch_rect.zw;
#ifndef PATCH
	d += 0.5; // näten går om lott en ruta, så att det aldrig blir glipor
#endif
	ivec2 z = textureSize(height_map, 0);
	if (d.x > 0.0 || d.y > 0.0 || c.x < 0 || c.y < 0 || c.x >= z.x - 1 || c.y >= z.y - 1) return false;
	return texelFetch(height_map, c, 0).g < 0.5;
}
#endif
varying vec3 wp;
varying float groom;
varying vec4 facet; // glittrets lutning i vyrymd, styrka i w
varying float raster; // ljusfläckarna mellan prickarna i skuggan
varying float dotr; // avstånd till närmaste rasterprick, och hur mjuk kanten ska vara
varying float dota;
uniform float lamp_calm = 0.0; // 1 = prickarna i lampljus suddas ut där de är mindre än bildpunkterna, i stället för att flimra
uniform vec3 raster_color = vec3(0.10, 0.20, 0.42);
varying float shade; // skugga från spårens egna kanter

float hash(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
vec3 hash3(vec2 p) { vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973)); q += dot(q, q.yxz + 33.33); return fract((q.xxy + q.yzz) * q.zyx); }

float th(vec2 uv) { return (texture(track_map, uv).r - 0.5) * SPAN; }

#ifdef PATCH
void vertex() {
	vec2 p = VERTEX.xz + patch_rect.xy;
	vec2 q = clamp((p - vec2(HM.x, track_rect.y)) / HM.y, vec2(0.0), vec2(textureSize(height_map, 0)) - 1.0);
	ivec2 i = min(ivec2(floor(q)), textureSize(height_map, 0) - 2); vec2 f = q - vec2(i);
	vec4 t = mix(mix(texelFetch(height_map, i, 0), texelFetch(height_map, i + ivec2(1, 0), 0), f.x), mix(texelFetch(height_map, i + ivec2(0, 1), 0), texelFetch(height_map, i + ivec2(1, 1), 0), f.x), f.y);
	vec2 e = smoothstep(vec2(0.0), vec2(2.5), patch_rect.zw - abs(VERTEX.xz));
	vec2 uv = (p - track_rect.xy) / track_rect.zw;
	NORMAL = normalize(vec3(t.b, sqrt(max(1.0 - dot(t.ba, t.ba), 0.0001)), t.a));
	VERTEX = vec3(p.x, t.r + textureLod(track_map, uv, 0.0).r * SPAN * e.x * e.y - 0.5 * SPAN * e.x * e.y, p.y);
	wp = VERTEX; groom = 0.0;
}
#else
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; groom = COLOR.r; }
#endif

void fragment() {
#ifdef PATCH
	if (!in_patch(wp.xz)) discard;
#elif defined(DEEP)
	if (in_patch(wp.xz)) discard;
#endif
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float dist = length(wp - CAMERA_POSITION_WORLD);
	float foot = max(length(dFdx(wp.xz)), length(dFdy(wp.xz))); // meter per bildpunkt
	vec2 g = vec2(0.0);

	// spåren: höjdskillnad ger lutning, och kanterna skuggar ner i fåran
	vec2 uv = (wp.xz - track_rect.xy) / track_rect.zw;
	float h = 0.0; float used = 0.0; float loose = 0.0; shade = 1.0;
	if (uv.x > 0.0 && uv.x < 1.0 && uv.y > 0.0 && uv.y < 1.0) {
		vec2 e = max(track_rect.zw / vec2(textureSize(track_map, 0)), vec2(clamp(foot * 0.6, 0.0, 0.35)));
		vec2 eu = e / track_rect.zw;
		vec3 c0 = texture(track_map, uv).rgb;
		vec3 l = texture(track_map, uv - vec2(eu.x, 0.0)).rgb; vec3 r = texture(track_map, uv + vec2(eu.x, 0.0)).rgb;
		vec3 d = texture(track_map, uv - vec2(0.0, eu.y)).rgb; vec3 u = texture(track_map, uv + vec2(0.0, eu.y)).rgb;
		vec3 m = (c0 * 2.0 + l + r + d + u) / 6.0;
		h = (m.r - 0.5) * SPAN; used = m.g; loose = m.b;
		g += vec2(r.r - l.r, u.r - d.r) * SPAN / (2.0 * e);
		if (dist < shade_dist) {
			vec3 lt = sun_dir - n * dot(sun_dir, n);
			float rise = dot(sun_dir, n) / max(length(lt), 0.05);
			vec2 ld = normalize(lt.xz) / track_rect.zw;
			float occ = 0.0;
			for (int i = 1; i <= 6; i++) {
				float s = 0.028 * float(i) * (1.0 + 0.18 * float(i)) * (SPAN / 0.30);
				occ = max(occ, th(uv + ld * s) - h - s * rise);
			}
			shade = 1.0 - smoothstep(0.0, 0.012, occ) * 0.85 * (1.0 - smoothstep(shade_dist * 0.58, shade_dist, dist));
		}
	}

	// pistmaskinens räfflor: rundade åsar, lite trasiga här och var
	vec3 fine = texture(fine_tex, wp.xz * 0.62).rgb;
	vec3 wind = texture(wind_tex, wp.xz * 0.071).rgb;
	vec3 wide = texture(wind_tex, wp.zx * 0.019 + 0.37).rgb;
	float wear = smoothstep(0.30, 0.62, wide.b * 0.6 + wind.b * 0.5);
	float fw = fwidth(wp.x);
	float ridge = groom * (1.0 - smoothstep(0.009, 0.034, fw)) * (1.0 - smoothstep(0.05, 0.45, used)) * mix(0.55, 1.0, wear);
	float k = wp.x * 96.0 + (fine.b - 0.5) * 0.9;
	g.x += (cos(k) * 0.34 + cos(k * 2.0) * 0.10) * ridge;
	float valley = (0.5 - 0.5 * sin(k)) * ridge;
	// skarven mellan två maskindrag: en låg sträng lös snö
	float seam = abs(fract(wp.x / 5.2) - 0.5) * 5.2;
	float string = groom * (1.0 - smoothstep(0.03, 0.15, seam + (wind.b - 0.5) * 0.12)) * (1.0 - used);
	loose = max(loose, string * 0.65);

	// drivor, yta på nära håll och uppriven snö
	float open = mix(1.0, 0.22, groom) * (1.0 - used * 0.75);
	g += (wind.rg - 0.5) * 0.9 * open + (wide.gr - 0.5) * mix(0.55, 0.30, groom);
	float near = 1.0 - smoothstep(0.012, 0.10, foot);
	g += (fine.rg - 0.5) * mix(0.85, 0.50, groom) * near;
	vec3 rough_ = texture(broken_tex, wp.xz * 0.83).rgb;
	float crumb = smoothstep(0.02, 0.55, loose);
	g += (rough_.rg - 0.5) * 2.2 * crumb * (1.0 - smoothstep(0.03, 0.16, foot));

	n = normalize(vec3(n.x - g.x, n.y, n.z - g.y));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);

	float pit = clamp(-h / (0.25 * SPAN), 0.0, 1.0);
	vec3 c = mix(snow_color, deep_color, clamp(pit * 0.62 + valley * 0.20, 0.0, 0.85));
	c *= 1.0 + (wide.b - 0.5) * 0.10 + (wind.b - 0.5) * 0.10 * open + (fine.b - 0.5) * 0.14 * near;
	c *= mix(1.0, 0.90 + 0.22 * rough_.b, crumb);
	c *= 1.0 - 0.045 * smoothstep(0.1, 0.8, used) * (1.0 - crumb);
	ALBEDO = c;
#ifdef DEEP
	c = mix(c, vec3(0.52, 0.72, 1.0) * mix(0.95, 1.0, fine.b), smoothstep(0.15, 0.9, pit) * 0.55); // ljuset som går genom djup snö blir blått
	ALBEDO = c;
	float icy = smoothstep(ice_s, ice_s + 5.0, -wp.z + (wide.b - 0.5) * 9.0 + (wind.b - 0.5) * 3.0);
	if (icy > 0.0) { // sjön: blank blå is med sprickor och tunna stråk av snö
		vec2 q = wp.xz * 0.11; float cr = 1.0;
		for (int i = 0; i < 2; i++) { vec2 w2 = q + (texture(wind_tex, q * 0.13 + float(i) * 0.4).rg - 0.5) * 1.6; vec2 id = abs(fract(w2 * (1.0 + float(i) * 1.3)) - 0.5); cr = min(cr, min(id.x, id.y) / (0.012 + foot * 0.12) + float(i) * 0.35); }
		cr = mix(cr, 2.0, smoothstep(0.03, 0.18, foot));
		vec3 blue = mix(vec3(0.30, 0.60, 0.90), vec3(0.45, 0.78, 0.98), smoothstep(0.3, 0.7, wide.b));
		blue = mix(vec3(0.86, 0.95, 1.0), blue, smoothstep(0.6, 1.1, cr));
		ALBEDO = mix(ALBEDO, mix(blue, vec3(0.88, 0.93, 1.0), smoothstep(0.54, 0.66, wide.g * 0.5 + wind.b * 0.5) * 0.8), icy);
		NORMAL = normalize(mix(NORMAL, (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz, icy * 0.85));
	}
	ROUGHNESS = 0.99; // tuschen känner igen djupsnön på det
	pit *= 0.35;
#else
	ROUGHNESS = 0.95;
#endif
	AO = clamp(1.0 - pit * 0.42 - valley * 0.22 + max(h, 0.0) * 2.0, 0.0, 1.0);
	AO_LIGHT_AFFECT = 0.25;

	raster = 0.0; dotr = 0.35; dota = 1.0;
	if (toon > 0.0 && dist < 50.0) {
		vec2 rg = mat2(vec2(0.7071, 0.7071), vec2(-0.7071, 0.7071)) * wp.xz / (0.055 * exp2(floor(log2(max(dist, 2.0) / 3.0))));
		float ra = clamp(dist * 0.022, 0.06, 0.5);
		dotr = length(fract(rg) - 0.5); dota = mix(ra, 1.0, smoothstep(30.0, 50.0, dist));
		if (lamp_calm > 0.0) { vec2 fw = fwidth(rg); dota = max(dota, smoothstep(0.12, 0.42, max(fw.x, fw.y))); }
		raster = smoothstep(-ra, ra, length(fract(rg) - 0.5) - 0.40) * (1.0 - smoothstep(18.0, 50.0, dist)) * toon;
	}

	// glitter: små iskristaller med egen lutning. Rutan växer med avståndet, och varje glimt ritas som en rund
	// prick på en dryg bildpunkt oavsett hur platt man ser snön
	facet = vec4(0.0);
	if (dist < glitter_dist) {
	float size = exp2(ceil(log2(max(foot * 2.4, 0.009))));
	vec2 cell = floor(wp.xz / size);
	vec3 rnd = hash3(cell + size * 917.0);
	vec2 q = (fract(wp.xz / size) - 0.5 - (rnd.xy - 0.5) * 0.6) * size;
	vec2 jx = dFdx(wp.xz); vec2 jy = dFdy(wp.xz);
	float det = jx.x * jy.y - jx.y * jy.x;
	vec2 px = vec2(q.x * jy.y - q.y * jy.x, q.y * jx.x - q.x * jx.y) / (abs(det) > 1e-12 ? det : 1e-12);
	float dot_ = 1.0 - smoothstep(0.5, 1.45, length(px));
	vec3 tilt = normalize(n + (hash3(cell.yx + 71.3 + size * 311.0) - 0.5) * vec3(1.6, 0.9, 1.6));
	facet = vec4(normalize((VIEW_MATRIX * vec4(tilt, 0.0)).xyz), dot_ * smoothstep(0.2, 1.0, rnd.z) * (1.0 - smoothstep(glitter_dist * 0.36, glitter_dist, dist)) * mix(1.0, 0.75, groom) * sparkle);
	}
}

void light() {
	float nl = dot(NORMAL, LIGHT);
	float w = clamp((nl + 0.16) / 1.16, 0.0, 1.0);
	if (!LIGHT_IS_DIRECTIONAL) { // gatlyktor och neon: en pöl av färg som löses upp i rasterprickar
		float a = smoothstep(0.02, 0.62, ATTENUATION * (0.55 + 0.45 * w));
		if (toon > 0.5) { a = mix(a * 0.45, 1.0, smoothstep(-dota * 0.7, dota * 0.7, a * 1.25 - dotr)) * smoothstep(0.0, 0.06, a) * mix(1.0, a, dota * 0.6); }
		DIFFUSE_LIGHT += a * LIGHT_COLOR / PI;
		SPECULAR_LIGHT += smoothstep(0.972, 0.997, dot(facet.xyz, normalize(LIGHT + VIEW))) * facet.w * ATTENUATION * LIGHT_COLOR * 3.0;
	} else {
	float lit = ATTENUATION * shade;
	vec3 scatter = mix(vec3(1.0, 0.74, 0.60), vec3(1.0), smoothstep(0.0, 0.42, w));
	DIFFUSE_LIGHT += w * scatter * lit * LIGHT_COLOR / PI;
	DIFFUSE_LIGHT += raster * (1.0 - ATTENUATION) * raster_color;
	vec3 hv = normalize(LIGHT + VIEW);
	float day = lit * clamp(nl * 4.0, 0.0, 1.0);
	// blänk i skaren när man tittar mot solen
	SPECULAR_LIGHT += pow(max(dot(NORMAL, hv), 0.0), 22.0) * 0.11 * day * LIGHT_COLOR;
	float s = smoothstep(0.978, 0.997, dot(facet.xyz, hv));
	SPECULAR_LIGHT += s * facet.w * day * LIGHT_COLOR * 4.5;
	}
}
