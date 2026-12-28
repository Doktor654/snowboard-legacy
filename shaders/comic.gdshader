shader_type spatial;
render_mode unshaded, blend_premul_alpha, fog_disabled, depth_test_disabled, depth_draw_never, cull_disabled, shadows_disabled;
// Serietidningslook ovanpå den färdiga 3D-bilden: tusch, kantljus, tvådelat ljus, raster i skuggor och smällen vid stora trick.
// Snön känns igen på sin ytråhet (0.95 i snow.gdshader).
// Läggs rakt ovanpå bilden utan att läsa den (ALBEDO + bilden * (1 - ALPHA)), det sparar en hel kopia per bildruta.
// Rastret i snöns skuggor ritas i snow.gdshader.
// Ritas före allt genomskinligt (render_priority -128), så att snösprut och glas hamnar ovanpå tuschen.
uniform sampler2D depth_tex : hint_depth_texture, repeat_disable, filter_nearest;
uniform sampler2D nr_tex : hint_normal_roughness_texture, repeat_disable, filter_nearest;
uniform sampler2D noise_tex : filter_linear, repeat_enable; // två oberoende brus, 64 rutor
uniform float deep = 0.0; // 1 = djupsnö: vallarna runt åkaren är snö även när de sticker upp (ytråhet 0.99 i snow_deep)
uniform float ink = 0.0; // tusch runt åkaren
uniform float ink_world = 0.0; // tusch runt träd och liftar
uniform float ink_width = 2.0; // bildpunkter vid 1080 rader
uniform float rim = 0.0;
uniform float cel = 0.0;
uniform float dots = 0.0; // raster i skuggorna
uniform float burst = 0.0;
uniform float burst_spin = 0.0;
uniform float near_plane = 0.08;
uniform vec3 rider; // åkarens mitt
uniform vec3 ground_p; // punkt på snön under åkaren
uniform vec3 ground_n = vec3(0.0, 1.0, 0.0);
// de andra åkarna i bild, se Comic.crew
uniform int crew_n = 0;
uniform vec4 crew_at[8]; // mitt, djup
uniform vec4 crew_on[8]; // plats på skärmen, radie
uniform vec4 crew_snow[8]; // snöns plan under dem
uniform vec3 rim_color = vec3(1.30, 0.66, 0.16);
uniform vec3 rim_dir = vec3(0.7357, 0.3584, -0.5748); // där kantljuset kommer ifrån
uniform vec3 sun_dir = vec3(0.7357, 0.3584, -0.5748);
uniform vec3 b1 : source_color = vec3(1.0, 0.2, 0.4);
uniform vec3 b2 : source_color = vec3(0.1);
uniform vec3 b3 : source_color = vec3(0.2, 0.8, 0.9);

uniform vec3 ink_col = vec3(0.012, 0.010, 0.018);
uniform vec4 murk = vec4(0.0); // dimmans början, slut, kurva och täthet: tuschen försvinner i den som allt annat
float clear(float z) { return murk.y > 0.0 ? 1.0 - pow(smoothstep(murk.x, murk.y, z), murk.z) * murk.w : 1.0; }

float h2(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float vn(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y); }

vec2 wn2(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); return texture(noise_tex, (i + f * f * (3.0 - 2.0 * f) + 0.5) / 64.0).rg; }

// lägger färgen f med täckning a ovanpå det som redan finns i lagret
void over(inout vec4 o, vec3 f, float a) { o = vec4(mix(o.rgb, f, a), o.a + (1.0 - o.a) * a); }

void vertex() { POSITION = vec4(VERTEX.xy * 2.0, 1.0, 1.0); }

vec3 at(vec2 uv, mat4 inv) {
	vec4 v = inv * vec4(uv * 2.0 - 1.0, texture(depth_tex, uv).r, 1.0);
	return v.xyz / v.w;
}
// 1 = åkaren: nära hens mitt och ovanför snön
float who(vec3 w, vec3 c, vec4 g) {
	return step(length((w - c) * vec3(1.0, 0.9, 1.0)), 1.45) * smoothstep(0.035, 0.06, dot(w, g.xyz) - g.w);
}

// hår känns igen på ytråheten (hair.gdshader)
bool har(float r) { return abs(r - 0.63) < 0.006; }

void fragment() {
	vec2 uv = SCREEN_UV; vec2 px = 1.0 / VIEWPORT_SIZE; float k = VIEWPORT_SIZE.y / 1080.0;
	float raw = texture(depth_tex, uv).r;
	bool sky = raw <= 0.0;
	vec3 v = at(uv, INV_PROJECTION_MATRIX);
	vec4 nr = texture(nr_tex, uv);
	vec4 o = vec4(0.0);
	vec4 rv = VIEW_MATRIX * vec4(rider, 1.0); vec4 q4 = PROJECTION_MATRIX * rv;
	vec2 mid = q4.xy / q4.w * 0.5 + 0.5;
	// bara rutan runt åkaren behöver de dyra kollarna
	vec2 fromr = (uv - mid) * VIEWPORT_SIZE / VIEWPORT_SIZE.y;
	bool close = rv.z < 0.0 && length(fromr) < 0.5 * abs(PROJECTION_MATRIX[1][1]) * 1.7 / max(-rv.z - 1.0, 0.4);
	vec3 w = (INV_VIEW_MATRIX * vec4(v, 1.0)).xyz;
	vec3 c = rider; vec4 g = vec4(ground_n, dot(ground_p, ground_n));
	bool drift = deep > 0.5 && nr.a > 0.975;
	float me = close && !sky && !drift ? who(w, c, g) : 0.0;
	float slim = 1.0; // de andra får tunnare tusch långt bort, annars blir de svarta fläckar
	if (me < 0.5 && crew_n > 0) { // spelaren går alltid först, sedan den av de andra som ligger närmast på skärmen
		float near = close ? length(fromr) / (0.5 * abs(PROJECTION_MATRIX[1][1]) * 1.7 / max(-rv.z - 1.0, 0.4)) : 1.0;
		for (int i = 0; i < crew_n; i++) {
			vec2 f = (uv - crew_on[i].xy) * VIEWPORT_SIZE / VIEWPORT_SIZE.y;
			float r = length(f) / max(crew_on[i].z, 0.0001);
			if (r < near) { near = r; close = true; c = crew_at[i].xyz; g = crew_snow[i]; rv.z = -crew_at[i].w; slim = clamp(13.0 / crew_at[i].w, 0.22, 1.0); me = sky || drift ? 0.0 : who(w, c, g); }
		}
	}
	vec3 n = nr.xyz * 2.0 - 1.0; // i vyrymd
	vec3 wn = normalize((INV_VIEW_MATRIX * vec4(n, 0.0)).xyz);
	float snow = sky ? 0.0 : (1.0 - me) * (drift ? 1.0 : 1.0 - smoothstep(0.008, 0.02, abs(nr.a - 0.95))) * step(0.35, wn.y);

	if (me > 0.5) { // ljus och skugga i två tydliga fält, med raster i den djupaste skuggan
		float sun = dot(wn, sun_dir);
		o = vec4(vec3(0.004, 0.006, 0.022), 0.20) * cel * (1.0 - smoothstep(0.02, 0.10, sun - 0.12));
		float shade = smoothstep(0.10, -0.55, sun);
		if (dots > 0.0 && shade > 0.02) {
			vec2 g = mat2(vec2(0.7071, 0.7071), vec2(-0.7071, 0.7071)) * (uv - mid) * VIEWPORT_SIZE / (7.0 * k);
			float r = length(fract(g) - 0.5);
			over(o, vec3(0.002, 0.002, 0.010), 0.55 * dots * (1.0 - smoothstep(-0.14 / k, 0.14 / k, r - 0.33 * sqrt(shade))) * (1.0 - smoothstep(3.0, 4.6, -v.z))); // bara på nära håll, annars grumlar det kläderna
		}
	}
	// linjen vinglar lite och är olika tjock, som ritad för hand
	vec2 p1 = FRAGCOORD.xy / k; vec2 wob = (wn2(p1 / 23.0) - 0.5) * 1.6;
	float vary = 0.55 + 0.9 * wn2(p1 / 61.0 + 9.0).r;
	if (rim > 0.0 && me > 0.5) { // varm kant mot solen, bara där bakgrunden tar vid
		vec3 sv = (VIEW_MATRIX * vec4(rim_dir, 0.0)).xyz; vec2 sd = normalize(sv.xy * vec2(1.0, -1.0) + vec2(0.0001));
		float wide = clamp(24.0 / max(-v.z, 1.0), 2.5, 9.0) * k;
		vec3 q = at(uv + sd * px * wide, INV_PROJECTION_MATRIX);
		over(o, rim_color, smoothstep(0.15, 0.4, v.z - q.z) * smoothstep(-0.25, 0.3, dot(wn, rim_dir) + 0.25) * rim);
	}
	if (burst > 0.0 && me < 0.5) { // smällen: taggig stjärna i brädans färger bakom åkaren
		vec2 q = (uv - mid) * VIEWPORT_SIZE / VIEWPORT_SIZE.y; float r = length(q); float a = atan(q.y, q.x) + burst_spin;
		float sp = abs(fract(a / 6.2832 * 13.0) - 0.5) * 2.0; float id = floor(a / 6.2832 * 13.0 + 0.5);
		float R = burst * (0.20 + 0.12 * h2(vec2(mod(id, 13.0), 4.0)) ) ;
		float edge = r - R * mix(0.62, 1.35, pow(1.0 - sp, 1.3)) - (vn(q * 34.0) - 0.5) * 0.012;
		vec2 hd = mat2(vec2(0.7071, 0.7071), vec2(-0.7071, 0.7071)) * q * 62.0;
		vec3 f = mix(b3, b1, smoothstep(-0.05, 0.05, length(fract(hd) - 0.5) - 0.62 * (1.0 - r / R)));
		f = mix(f, b2, smoothstep(-0.014, -0.010, edge));
		over(o, f, smoothstep(0.002, -0.002, edge));
		// klotter runt om: korta streck som pekar utåt
		float ln = abs(fract(a / 6.2832 * 26.0 + 0.25 * vn(q * 9.0)) - 0.5) / 26.0 * 6.2832 * r;
		float seg = smoothstep(R * 1.42, R * 1.46, r) * smoothstep(R * 1.75, R * 1.70, r);
		over(o, mod(id, 2.0) > 0.5 ? b1 : b2, seg * smoothstep(0.0058, 0.0040, ln));
	}
	vec2 base = uv + wob * px * k;
	float d0 = max(texture(depth_tex, base).r, 0.0000001);
	float line = 0.0;
	if (ink > 0.0 && close) {
		float dn = 0.0; float nn = 0.0; float me_n = me;
		vec3 v0 = at(base, INV_PROJECTION_MATRIX); vec4 b0 = texture(nr_tex, base); vec3 n0 = normalize(b0.xyz * 2.0 - 1.0);
		// På håll får håret tunnare tusch, annars fylls krullen i: ingen linje inne i håret och en smal utanför
		float fin = smoothstep(2.2, 3.6, -rv.z); float mitt = har(b0.a) ? 1.0 - fin : 1.0;
		for (int i = 0; i < 8; i++) {
			float a = float(i) * 0.7854; vec2 e = vec2(cos(a), sin(a)) * px * ink_width * clamp(3.4 / -rv.z, 0.55, 1.2) * slim * k * vary; // smalare när hen är längre bort
			vec3 q = at(base + e, INV_PROJECTION_MATRIX);
			if (me < 0.5 && fin > 0.0 && q.z > v0.z + 0.1 && har(texture(nr_tex, base + e).a)) { e *= 1.0 - 0.5 * fin; q = at(base + e, INV_PROJECTION_MATRIX); }
			dn = max(dn, abs(q.z - v0.z) / max(min(-q.z, -v0.z), 0.5) * (q.z < v0.z ? mitt : 1.0));
			if (deep < 0.5 || texture(nr_tex, base + e).a < 0.975) me_n = max(me_n, who((INV_VIEW_MATRIX * vec4(q, 1.0)).xyz, c, g));
			if (i % 2 == 0) { nn = max(nn, 1.0 - dot(n0, normalize(texture(nr_tex, base + e * 0.7).xyz * 2.0 - 1.0))); }
		}
		line = me_n * max(smoothstep(0.022, 0.040, dn), me * smoothstep(0.55, 0.95, nn) * 0.75 * mix(0.35, 1.0, mitt) * smoothstep(0.35, 0.8, slim)) * ink * mix(0.75, 1.0, slim);
	}
	if (ink_world > 0.0 && me < 0.5) {
		// Hus, skyltar, rails och hinder (märkta med ytråhet 0.80, granar 0.70) får en fet linje utanför sin kant: ligger en sådan sak
		// framför den här punkten inom linjens bredd? Två ringar, den yttre bara för det som är nära.
		float out_ = 0.0;
		for (int i = 0; i < 8; i++) {
			bool wide = i < 4;
			float a = float(i) * 1.5708 + (wide ? 0.4 : 1.1); vec2 e = base + vec2(cos(a), sin(a)) * px * k * vary * (wide ? 4.4 : 2.4);
			float de = texture(depth_tex, e).r;
			if (de > d0 * 1.04) {
				float mark = texture(nr_tex, e).a; float z = near_plane / de;
				if (abs(mark - 0.80) < 0.012) { out_ = max(out_, (wide ? 1.0 - smoothstep(16.0, 26.0, z) : 1.0 - smoothstep(80.0, 180.0, z)) * clear(z)); }
				else if (!wide && abs(mark - 0.70) < 0.012) { out_ = max(out_, (1.0 - smoothstep(35.0, 75.0, z)) * clear(z)); } // granar
			}
		}
		line = max(line, out_ * ink_world);
		if (snow < 0.5 && !sky) {
			// allt annat, och veck och hörn: linjen ligger innanför kanten, så vajrar och käppar blir inte tjockare
			float z = near_plane / d0; bool bold = abs(nr.a - 0.80) < 0.012;
			float fade = (1.0 - smoothstep(45.0, 200.0, z)) * clear(z);
			if (fade > 0.0) {
				float dd = 0.0; float nn = 0.0; vec3 n0 = normalize(texture(nr_tex, base).xyz * 2.0 - 1.0);
				float th = ink_width * 0.75 * clamp(16.0 / z, 0.45, 1.0) * k * vary;
				for (int i = 0; i < 4; i++) {
					vec2 e = (i < 2 ? vec2(0.8, 0.6) : vec2(-0.6, 0.8)) * (i % 2 == 0 ? 1.0 : -1.0) * px * th;
					dd = max(dd, 1.0 - texture(depth_tex, base + e).r / d0);
					if (z < 90.0) { nn = max(nn, 1.0 - dot(n0, normalize(texture(nr_tex, base + e).xyz * 2.0 - 1.0))); }
				}
				float fold = smoothstep(0.35, 0.7, nn) * (bold ? 0.95 * (1.0 - smoothstep(45.0, 90.0, z)) : 0.6 * (1.0 - smoothstep(12.0, 40.0, z)));
				line = max(line, max(smoothstep(0.05, 0.12, dd), fold) * ink_world * fade);
			}
		}
	}
	over(o, ink_col, clamp(line, 0.0, 1.0));
	ALBEDO = o.rgb; ALPHA = o.a;
}
