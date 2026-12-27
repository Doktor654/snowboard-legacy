shader_type canvas_item;
// Filmarens objektiv: böjer den vidvinkliga bilden till en riktig fisheye (lika många grader per bildpunkt), med linsens mörka hörn.
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear;
uniform float half_tan = 1.28; // tangens för halva kameravinkeln i höjdled

void fragment() {
	float wide = SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	vec2 p = (SCREEN_UV - 0.5) * vec2(wide, 1.0) * 2.0;
	float r = length(p); float k = 1.6667 / atan(1.6667 * half_tan);
	vec2 src = p / max(r, 0.0001) * tan(min(r / k, 1.5)) / half_tan;
	vec3 c = texture(screen, src / vec2(wide, 1.0) * 0.5 + 0.5).rgb;
	COLOR = vec4(c * mix(0.02, 1.0, 1.0 - smoothstep(1.45, 1.55, r)), 1.0);
}
