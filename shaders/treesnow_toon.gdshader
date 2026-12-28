shader_type spatial;
render_mode specular_disabled;
#include "res://shaders/treesnow.gdshaderinc"
void fragment() {
	if (tree_keep < 1.0 && fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715)))) >= tree_keep) discard;
	ALBEDO = snow_albedo(up, COLOR.r); METALLIC = 0.0;
	ROUGHNESS = 0.70; // märket som säger åt tuschen att det är en gran, inte marksnö (0.95)
}
void light() {
	DIFFUSE_LIGHT += snow_light(dot(NORMAL, LIGHT), ATTENUATION) * 0.85 * LIGHT_COLOR / PI;
}
