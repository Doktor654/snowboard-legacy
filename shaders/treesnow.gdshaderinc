// Snökuddarna på granarnas grenar (modellen: tools/blender/trees.py). COLOR.r = skuggning,
// UV säger hur kudden göms mellan barren när granen har mindre snö, se tree_melt.
#include "res://shaders/treeload.gdshaderinc"
uniform float sway = 1.0;
uniform float tree_fade = 0.0; // samma som i prop.gdshader
uniform float level = -1.0; // 0-3 tvingar en nivå (när bilderna bakas)
global uniform vec3 tree_eye;
varying float tree_keep;
varying float up;

void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	tree_keep = tree_fade > 0.0 ? 1.0 - smoothstep(tree_fade, tree_fade + 10.0, distance(tree_eye, o)) : 1.0;
	VERTEX = tree_melt(VERTEX, UV, level < 0.0 ? tree_level(o) : level);
	if (tree_keep <= 0.0 || PROJECTION_MATRIX[3][3] > 0.5 && tree_fade > 0.0) VERTEX = vec3(0.0); // borta, eller i skuggpasset: grenarna kastar redan skuggan
	float rnd = fract(sin(dot(o.xz, vec2(12.98, 78.23))) * 43758.5);
	if (sway > 0.0) VERTEX.xz *= max(smoothstep(0.8, 4.6, distance(CAMERA_POSITION_WORLD.xz, o.xz)), 0.04);
	VERTEX.x += sway * VERTEX.y * VERTEX.y * 0.0009 * sin(TIME * 1.3 + rnd * 20.0);
	up = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz).y;
}
