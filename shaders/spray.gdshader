shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, specular_disabled, skip_vertex_transform, shadows_disabled;
// Utseendet för snösprutet: vänds mot kameran, dras ut i fartens riktning, ljussätts och tonar bort mot marken
uniform sampler2D atlas : filter_linear_mipmap, repeat_disable;
uniform sampler2D depth_tex : hint_depth_texture, repeat_disable, filter_nearest;
uniform vec3 color : source_color = vec3(0.95, 0.965, 1.0);
uniform float streak = 0.0; // sekunder av rörelse som syns
uniform vec3 seen_from; // kamerans fart
uniform float soft = 0.1; // meter
uniform vec2 near_fade = vec2(0.3, 0.8);
uniform float erode = 0.0; // hur mycket molnen löses upp i trådar
uniform float fill = 0.6; // ljus på skuggsidan
uniform float glow = 0.6; // hur mycket ljus som lyser igenom
varying float age;
varying float dens;
varying vec2 rot;
varying vec3 mid;

void vertex() {
	mid = (VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0)).xyz;
	float sz = length(MODEL_MATRIX[0].xyz);
	float px = -mid.z / (PROJECTION_MATRIX[1][1] * VIEWPORT_SIZE.y * 0.5); // en bildpunkt i meter
	dens = COLOR.a;
	vec2 c = VERTEX.xy * 2.0;
	vec2 m = (VIEW_MATRIX * vec4(COLOR.rgb - seen_from, 0.0)).xy * streak;
	float ml = min(length(m), sz * 8.0);
	if (streak > 0.0) { // korn tunnare än en bildpunkt ritas en bildpunkt breda men svagare
		float w = max(sz, px * 1.1);
		dens *= sz / w * mix(1.0, 0.6, clamp(ml / (w * 6.0), 0.0, 1.0));
		vec2 d = ml > 0.0001 ? normalize(m) : vec2(1.0, 0.0);
		rot = vec2(1.0, 0.0);
		VERTEX = mid + vec3(d * c.x * (w + ml * 0.5) + vec2(-d.y, d.x) * c.y * w, 0.0);
	} else {
		rot = vec2(cos(INSTANCE_CUSTOM.x), sin(INSTANCE_CUSTOM.x));
		VERTEX = mid + vec3(c.x * rot.x - c.y * rot.y, c.x * rot.y + c.y * rot.x, 0.0) * sz;
	}
	NORMAL = vec3(0.0, 0.0, 1.0);
	age = INSTANCE_CUSTOM.y;
	float f = floor(INSTANCE_CUSTOM.z * 3.999);
	UV = (vec2(UV.x, UV.y) * 0.96 + 0.02 + vec2(mod(f, 2.0), floor(f * 0.5))) * 0.5;
}

void fragment() {
	vec4 t = texture(atlas, UV);
	float a = t.a;
	a *= mix(1.0, smoothstep(age * 1.05 - 0.15, age * 1.05 + 0.45, t.b), erode);
	vec4 s = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depth_tex, SCREEN_UV).r, 1.0);
	float gap = VERTEX.z - s.z / s.w;
	a *= smoothstep(0.0, soft, gap + soft * 0.15) * smoothstep(near_fade.x, near_fade.y, -VERTEX.z);
	vec2 q = (t.rg - 0.5) * 2.0; q.y = -q.y;
	NORMAL = normalize(vec3(q.x * rot.x - q.y * rot.y, q.x * rot.y + q.y * rot.x, sqrt(max(1.0 - dot(q, q), 0.04))));
	ALBEDO = color;
	ROUGHNESS = 1.0;
	ALPHA = clamp(a * dens, 0.0, 1.0);
}

void light() {
	float w = clamp((dot(NORMAL, LIGHT) + 0.75) / 1.75, 0.0, 1.0); // lös snö släpper igenom ljus: skuggsidan är aldrig mörk
	float through = pow(max(dot(-VIEW, LIGHT), 0.0), 5.0) * glow;
	DIFFUSE_LIGHT += (mix(fill, 1.1, w * w) + through) * ATTENUATION * LIGHT_COLOR / PI;
}
