shader_type spatial;
render_mode unshaded, depth_draw_never, cull_front, shadows_disabled, fog_disabled;
// Tusch runt spöket: kroppen lite större, bara baksidan. Lika tjock på skärmen på alla håll och avstånd.
#include "res://shaders/ghost.gdshaderinc"
uniform vec3 ink : source_color = vec3(0.03, 0.05, 0.22);
void vertex() {
	bend(VERTEX, NORMAL); VERTEX = pull(VERTEX, COLOR.g);
	float z = max(-(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z, 0.5);
	VERTEX += NORMAL * clamp(z * 0.0042, 0.006, 0.07);
}
void fragment() {
	if (gone || (under && COLOR.g > 0.3)) { discard; }
	ALBEDO = ink; ALPHA = 0.96 * fade;
}
