shader_type spatial;
render_mode specular_disabled;
// Snö: manchester i pisten, vinddrivor utanför, spår med djup, kanter och uppriven snö, glitter och mjukt ljus.
// Spårkartan: r = höjd (0.5 = orörd), g = uppkört (0 = orörd pist), b = lösa klumpar
uniform sampler2D track_map : filter_linear, repeat_disable, hint_default_black;
uniform sampler2D fine_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wind_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D broken_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D paint_map : filter_linear, repeat_disable, hint_default_transparent; // sprayfärg, förmultiplicerad
uniform float paint = 1.0;
uniform float toon = 0.0; // raster i skuggorna, sätts av Comic
uniform vec4 track_rect;
uniform vec3 sun_dir = vec3(0.7357, 0.3584, -0.5748); // mot solen
uniform vec3 snow_color : source_color = vec3(0.80, 0.825, 0.875);
uniform vec3 deep_color : source_color = vec3(0.60, 0.72, 0.90);
uniform float sparkle = 1.0;
const float SPAN = 0.30; // meter mellan svart och vitt i höjdkanalen
varying vec3 wp;
varying float groom;
varying vec4 facet; // glittrets lutning i vyrymd, styrka i w
varying float raster; // ljusfläckarna mellan prickarna i skuggan
varying float dull; // 1 = täckt av sprayfärg, som inte blänker som snö
varying float shade; // skugga från spårens egna kanter

float hash(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
vec3 hash3(vec2 p) { vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973)); q += dot(q, q.yxz + 33.33); return fract((q.xxy + q.yzz) * q.zyx); }

void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; groom = COLOR.r; }

float th(vec2 uv) { return (texture(track_map, uv).r - 0.5) * SPAN; }

void fragment() {
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float dist = length(wp - CAMERA_POSITION_WORLD);
	float foot = max(length(dFdx(wp.xz)), length(dFdy(wp.xz))); // meter per bildpunkt
	vec2 g = vec2(0.0);

	// spåren: höjdskillnad ger lutning, och kanterna skuggar ner i fåran
	vec2 uv = (wp.xz - track_rect.xy) / track_rect.zw;
	vec4 spray = vec4(0.0); vec2 ux = dFdx(uv) * 0.33; vec2 uy = dFdy(uv) * 0.33;
	float h = 0.0; float used = 0.0; float loose = 0.0; shade = 1.0;
	if (uv.x > 0.0 && uv.x < 1.0 && uv.y > 0.0 && uv.y < 1.0) {
		vec2 e = max(track_rect.zw / vec2(textureSize(track_map, 0)), vec2(clamp(foot * 0.6, 0.0, 0.35)));
		vec2 eu = e / track_rect.zw;
		vec3 c0 = texture(track_map, uv).rgb;
		vec3 l = texture(track_map, uv - vec2(eu.x, 0.0)).rgb; vec3 r = texture(track_map, uv + vec2(eu.x, 0.0)).rgb;
		vec3 d = texture(track_map, uv - vec2(0.0, eu.y)).rgb; vec3 u = texture(track_map, uv + vec2(0.0, eu.y)).rgb;
		vec3 m = (c0 * 2.0 + l + r + d + u) / 6.0;
		if (paint > 0.0) {
			spray = 0.25 * (texture(paint_map, uv + ux + uy) + texture(paint_map, uv - ux - uy) + texture(paint_map, uv + ux - uy) + texture(paint_map, uv - ux + uy));
		}
		h = (m.r - 0.5) * SPAN; used = m.g; loose = m.b;
		g += vec2(r.r - l.r, u.r - d.r) * SPAN / (2.0 * e);
		if (dist < 60.0) {
			vec3 lt = sun_dir - n * dot(sun_dir, n);
			float rise = dot(sun_dir, n) / max(length(lt), 0.05);
			vec2 ld = normalize(lt.xz) / track_rect.zw;
			float occ = 0.0;
			for (int i = 1; i <= 6; i++) {
				float s = 0.028 * float(i) * (1.0 + 0.18 * float(i));
				occ = max(occ, th(uv + ld * s) - h - s * rise);
			}
			shade = 1.0 - smoothstep(0.0, 0.012, occ) * 0.85 * (1.0 - smoothstep(35.0, 60.0, dist));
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

	float pit = clamp(-h / 0.075, 0.0, 1.0);
	vec3 c = mix(snow_color, deep_color, clamp(pit * 0.62 + valley * 0.20, 0.0, 0.85));
	c *= 1.0 + (wide.b - 0.5) * 0.10 + (wind.b - 0.5) * 0.10 * open + (fine.b - 0.5) * 0.14 * near;
	c *= mix(1.0, 0.90 + 0.22 * rough_.b, crumb);
	c *= 1.0 - 0.045 * smoothstep(0.1, 0.8, used) * (1.0 - crumb);
	float painted = 0.0;
	if (spray.a > 0.004) { // färgen är tunnare på korniga ställen, och räfflorna syns igenom
		float cover = clamp(smoothstep(0.10, 0.85, spray.a + (fine.b - 0.5) * 0.5 * near) , 0.0, 1.0);
		vec3 col = pow(spray.rgb / spray.a, vec3(2.2));
		c = mix(c, col * (0.80 + 0.35 * fine.b) * (1.0 - 0.30 * valley), cover * 0.96);
		painted = cover;
	}
	ALBEDO = c;
	dull = 1.0 - painted * 0.92;
	ROUGHNESS = 0.95;
	AO = clamp(1.0 - pit * 0.42 - valley * 0.22 + max(h, 0.0) * 2.0, 0.0, 1.0);
	AO_LIGHT_AFFECT = 0.25;

	raster = 0.0;
	if (toon > 0.0 && dist < 50.0) {
		vec2 rg = mat2(vec2(0.7071, 0.7071), vec2(-0.7071, 0.7071)) * wp.xz / (0.055 * exp2(floor(log2(max(dist, 2.0) / 3.0))));
		float ra = clamp(dist * 0.022, 0.06, 0.5);
		raster = smoothstep(-ra, ra, length(fract(rg) - 0.5) - 0.40) * (1.0 - smoothstep(18.0, 50.0, dist)) * toon;
	}

	// glitter: små iskristaller med egen lutning. Rutan växer med avståndet, och varje glimt ritas som en rund
	// prick på en dryg bildpunkt oavsett hur platt man ser snön
	float size = exp2(ceil(log2(max(foot * 2.4, 0.009))));
	vec2 cell = floor(wp.xz / size);
	vec3 rnd = hash3(cell + size * 917.0);
	vec2 q = (fract(wp.xz / size) - 0.5 - (rnd.xy - 0.5) * 0.6) * size;
	vec2 jx = dFdx(wp.xz); vec2 jy = dFdy(wp.xz);
	float det = jx.x * jy.y - jx.y * jy.x;
	vec2 px = vec2(q.x * jy.y - q.y * jy.x, q.y * jx.x - q.x * jx.y) / (abs(det) > 1e-12 ? det : 1e-12);
	float dot_ = 1.0 - smoothstep(0.5, 1.45, length(px));
	vec3 tilt = normalize(n + (hash3(cell.yx + 71.3 + size * 311.0) - 0.5) * vec3(1.6, 0.9, 1.6));
	facet = vec4(normalize((VIEW_MATRIX * vec4(tilt, 0.0)).xyz), dot_ * smoothstep(0.2, 1.0, rnd.z) * (1.0 - smoothstep(25.0, 70.0, dist)) * mix(1.0, 0.75, groom) * sparkle);
}

void light() {
	float nl = dot(NORMAL, LIGHT);
	float w = clamp((nl + 0.16) / 1.16, 0.0, 1.0);
	float lit = ATTENUATION * shade;
	vec3 scatter = mix(vec3(1.0, 0.74, 0.60), vec3(1.0), smoothstep(0.0, 0.42, w));
	DIFFUSE_LIGHT += w * scatter * lit * LIGHT_COLOR / PI;
	DIFFUSE_LIGHT += raster * (1.0 - ATTENUATION) * vec3(0.10, 0.20, 0.42);
	vec3 hv = normalize(LIGHT + VIEW);
	float day = lit * clamp(nl * 4.0, 0.0, 1.0);
	// blänk i skaren när man tittar mot solen
	SPECULAR_LIGHT += pow(max(dot(NORMAL, hv), 0.0), 22.0) * 0.11 * day * dull * LIGHT_COLOR;
	float s = smoothstep(0.978, 0.997, dot(facet.xyz, hv));
	SPECULAR_LIGHT += s * facet.w * day * dull * LIGHT_COLOR * 4.5;
}
