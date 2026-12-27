shader_type spatial;
render_mode diffuse_burley, cull_disabled;
// Bräda och bindningar: samma ljus som cloth.gdshader, men går att böja. Kurvan räknas i board_flex.gd.
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, hint_default_white;
uniform bool use_tex = false; // egen bild rakt av: alfa = eget tryck, resten färgas
uniform vec3 tint : source_color = vec3(0.5);
uniform float rough = 0.9;
uniform float metal = 0.0;
group_uniforms bend;
uniform bool bent = false;
uniform bool stiff = false; // bindningarna böjs inte, de följer med där de är skruvade
uniform bool turned = false; // saker med spetsig nos vänds ett halvt varv för goofy, se rides.gd
uniform vec3 curve[33]; // y, z, vinkel runt x, från z = -0.8 till 0.8

vec3 spot(float z) {
	float t = clamp((z + 0.8) / 1.6, 0.0, 1.0) * 32.0;
	int i = min(int(t), 31);
	return mix(curve[i], curve[i + 1], t - float(i));
}

void vertex() {
	if (turned) { VERTEX.xz = -VERTEX.xz; NORMAL.xz = -NORMAL.xz; }
	if (bent) {
		float z0 = stiff ? sign(VERTEX.z) * 0.265 : VERTEX.z;
		vec3 c = spot(z0);
		mat2 r = mat2(vec2(cos(c.z), sin(c.z)), vec2(-sin(c.z), cos(c.z)));
		VERTEX.yz = c.xy + r * vec2(VERTEX.y, VERTEX.z - z0);
		NORMAL.yz = r * NORMAL.yz;
	}
}

void fragment() {
	vec3 c = tint;
	if (use_tex) { vec4 t = texture(tex, UV); c = mix(tint * t.rgb * 1.25, t.rgb, smoothstep(0.7, 0.82, t.a)); }
	ALBEDO = c * mix(vec3(0.24, 0.23, 0.29), vec3(1.0), smoothstep(0.0, 1.0, COLOR.r));
	ROUGHNESS = rough; METALLIC = metal; SPECULAR = 0.35;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = c * rim * vec3(1.0, 0.82, 0.6) * 0.16;
}
