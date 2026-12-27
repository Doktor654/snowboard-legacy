shader_type spatial;
render_mode diffuse_burley, cull_disabled, alpha_to_coverage_and_one;
// Slingor på genomskinlig botten, annars som hair.gdshader. COLOR.r = ljus, COLOR.g = topparna. UV2 = avstånd till mössans och kepsens kant.
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform vec3 color = vec3(0.26, 0.145, 0.065);
uniform vec3 tip = vec3(0.26, 0.145, 0.065);
uniform float gain = 1.85;
uniform int hat = 0;
uniform bool goggles = false; // luggen göms bakom glaset
uniform bool hood = false; // huva över håret: COLOR.a > 0.5 är det som hänger ut nedanför
void fragment() {
	if (hood && COLOR.a < 0.5) { discard; }
	if ((hat == 1 && UV2.x > 0.0) || (hat == 2 && 1.0 - UV2.y > 0.0)) { discard; }
	if (goggles && COLOR.b > 0.5) { discard; }
	vec4 t = texture(tex, UV);
	vec3 c = mix(color, tip, COLOR.g) * COLOR.r * t.rgb * gain;
	ALBEDO = c;
	ALPHA = t.a;
	ALPHA_SCISSOR_THRESHOLD = 0.45;
	ALPHA_ANTIALIASING_EDGE = 0.5;
	ALPHA_TEXTURE_COORDINATE = UV * vec2(textureSize(tex, 0));
	ROUGHNESS = 0.63; SPECULAR = 0.22; // 0.63 har bara hår: tuschen känner igen det på det
	vec3 n = FRONT_FACING ? NORMAL : -NORMAL;
	NORMAL = n;
	float rim = pow(1.0 - clamp(dot(n, VIEW), 0.0, 1.0), 3.0);
	EMISSION = c * rim * vec3(1.0, 0.85, 0.65) * 0.22;
	BACKLIGHT = c * 0.25;
}
