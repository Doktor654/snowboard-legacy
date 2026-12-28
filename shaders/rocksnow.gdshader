shader_type spatial;
render_mode specular_disabled;
// Snökuddarna på stenar, hyllor och klippkrön (SnowLoad). Samma snö som på granarna.
#include "res://shaders/treeload.gdshaderinc"
uniform float toon = 1.0;
varying float up;
void vertex() { up = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz).y; }
void fragment() {
	ALBEDO = snow_albedo(up, 1.0); METALLIC = 0.0;
	ROUGHNESS = 0.70; // tunn tusch som på granarna, inte marksnö (0.95)
}
void light() {
	float nl = dot(NORMAL, LIGHT);
	DIFFUSE_LIGHT += mix(max(nl, 0.0) * ATTENUATION, snow_light(nl, ATTENUATION) * 0.85, toon) * LIGHT_COLOR / PI;
}
