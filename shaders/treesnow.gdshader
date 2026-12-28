shader_type spatial;
render_mode diffuse_burley;
#include "res://shaders/treesnow.gdshaderinc"
void fragment() {
	if (tree_keep < 1.0 && fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715)))) >= tree_keep) discard;
	ALBEDO = snow_albedo(up, COLOR.r); ROUGHNESS = 1.0; SPECULAR = 0.3; METALLIC = 0.0;
}
