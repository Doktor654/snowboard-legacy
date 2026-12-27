shader_type spatial;
render_mode diffuse_burley, cull_disabled;
// Saker på ryggen (assets/models/back.glb) och deras remmar. Kanalerna förklaras i tools/blender/back.py.
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable, hint_default_white;
uniform vec3 tint : source_color = vec3(1.0);
uniform vec3 front : source_color = vec3(0.1);
uniform vec3 accent : source_color = vec3(1.0, 0.5, 0.1);
uniform vec3 seen : source_color = vec3(0.12, 0.35, 0.24); // burken som skymtar genom plasten
uniform float thin = 0.0; // hur mycket den skymtar
uniform float rough = 0.6;
uniform float metal = 0.0;
uniform float lift = 0.0; // eget ljus, så att maten syns även i skuggan
uniform float glow = 0.0; // ljuset runt basarna
uniform float pulse = 0.0; // hur långt ut konerna är, meter
uniform float wind = 0.0;
uniform float flap = 0.0; // hur långt lös plast och salladsblad fladdrar, meter
uniform float swing = 0.0; // hänger åt sidan: meter i sidled per meter nedanför fästet
uniform float hang = 0.0; // fästets höjd i sakens rum
uniform bool strap = false; // rem: rand i mitten av UV.x
uniform mat4 tug = mat4(1.0); // remmens ändar följer saken när den gungar (COLOR.g = hur mycket)
uniform float lager = 0.0; // samma sak som i cloth.gdshader
uniform float lager_low = 0.0; // sakens nedre del, under höjden low_at: ska vinna mot badrockens skärp
uniform float low_at = 0.0;
uniform float lager_under = 0.0; // för den bit av remmen som går under huvan (COLOR.b)

varying float lag;

void vertex() {
	lag = strap ? mix(lager, lager_under, COLOR.b) : mix(lager_low, lager, smoothstep(-0.05, 0.05, VERTEX.y - low_at));
	if (strap) {
		VERTEX = mix(VERTEX, (tug * vec4(VERTEX, 1.0)).xyz, COLOR.g);
	} else {
		VERTEX.x -= COLOR.g * pulse; // -x är ut från ryggen
		VERTEX.z += swing * max(hang - VERTEX.y, 0.0);
	}
	if (flap > 0.0 && !strap) { // remmarnas alfa är bara ett märke: 1 = under huvan
		float w = COLOR.a * flap * min(wind, 1.7);
		vec3 q = VERTEX;
		VERTEX += NORMAL * w * (sin(TIME * 23.0 + q.y * 16.0 + q.z * 11.0) + 0.55 * sin(TIME * 37.0 - q.z * 24.0 + q.y * 9.0));
		VERTEX.x -= w * 0.8 * sin(TIME * 17.0 + q.z * 9.0);
	}
	if (lag != 0.0 && !IN_SHADOW_PASS) {
		vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		VERTEX += transpose(mat3(MODEL_MATRIX)) * (PROJECTION_MATRIX[3][3] == 1.0 ? INV_VIEW_MATRIX[2].xyz : normalize(CAMERA_POSITION_WORLD - at)) * lag;
	}
}

void fragment() {
	LIGHT_VERTEX = VERTEX - VIEW * lag;
	vec3 c; vec3 e = vec3(0.0);
	if (strap) {
		c = mix(tint, accent, smoothstep(0.17, 0.13, abs(UV.x - 0.5)));
	} else {
		vec3 t = texture(tex, UV).rgb;
		vec3 base = UV2.x < 0.12 ? vec3(1.0) : (UV2.x < 0.37 ? tint : (UV2.x < 0.62 ? front : accent));
		if (UV2.y > 0.5) { // mask: röd = märke, grön = mörkt, blå = lampor
			c = mix(mix(base, vec3(0.012, 0.012, 0.014), t.g), accent, max(t.r, t.b));
			e = accent * t.b * glow;
		} else {
			c = base * t;
			e = UV2.x > 0.62 ? c * COLOR.b * glow : vec3(0.0);
		}
		c = mix(c, c * seen * 1.9, COLOR.b * thin);
	}
	ALBEDO = c * mix(vec3(0.24, 0.23, 0.29), vec3(1.0), smoothstep(0.0, 1.0, COLOR.r));
	ROUGHNESS = rough; METALLIC = metal; SPECULAR = 0.4;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = e + c * lift + c * rim * vec3(1.0, 0.82, 0.6) * 0.14;
}
