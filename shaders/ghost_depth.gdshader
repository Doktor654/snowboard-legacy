shader_type spatial;
render_mode unshaded, depth_draw_always, cull_disabled, shadows_disabled, fog_disabled;
// Spökets första pass: bara djup, ingen färg.
#include "res://shaders/ghost.gdshaderinc"
void vertex() { bend(VERTEX, NORMAL); VERTEX = pull(VERTEX, COLOR.g); }
void fragment() {
	if (gone || (under && COLOR.g > 0.3)) { discard; }
	ALBEDO = vec3(0.0); ALPHA = 0.0;
}
