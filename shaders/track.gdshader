shader_type canvas_item;
render_mode unshaded, blend_mix;
// Målar ett spår i spårkartan. UV.x = meter från spårets mitt (plus = höger om färden), UV.y = fårans halva bredd.
// Färgen bär värden: r = djup, g = vilken kant som skär (0.5 = platt), b = hur uppriven snön är, a = meter längs spåret
uniform float deepest = 0.12; // meter ner vid fullt djup
uniform float span = 0.30; // som SPAN i snow.gdshader
uniform float big = 0.0; // 1 = djupsnö: breda mjuka fåror med höga vallar
varying vec4 v;
varying vec2 pos;
float h2(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float vn(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y); }
void vertex() { v = COLOR; }
void fragment() {
	float x = UV.x; float hw = UV.y;
	float along = v.a;
	float d = v.r * deepest;
	float e = v.g * 2.0 - 1.0;
	float churn = v.b;
	float ax = abs(x);
	float n1 = vn(vec2(along * 7.0, sign(x) * 9.0 + 3.0)); float n2 = vn(vec2(along * 21.0, x * 26.0));
	float q = ax - hw + (n1 - 0.5) * (0.012 + 0.05 * churn) * (1.0 + 0.9 * big); // under noll = nere i fåran
	float inside = 1.0 - smoothstep(mix(-0.028, -0.11, big), mix(0.012, 0.07, big), q);
	// i en carve är fåran djupast mot kanten som skär och planar ut mot andra sidan
	float t = clamp(x * sign(e) / max(hw, 0.01) * 0.5 + 0.5, 0.0, 1.0);
	float deep = mix(1.0, 0.25 + 0.95 * t * t, abs(e));
	float streak = (vn(vec2(x * 46.0, along * 0.9)) - 0.5) * 0.016 * smoothstep(0.1, 0.5, v.r) * (0.35 + churn);
	float floor_ = (-d * mix(deep, 0.55 + 0.45 * deep, big) + streak + (n2 - 0.5) * 0.02 * churn * (1.0 + 2.0 * big)) * inside;
	// upplagd snö längs kanten, mest på utsidan av svängen
	float out_ = mix(1.0, x * sign(e) < 0.0 ? 1.5 : 0.35, abs(e));
	float width = (0.030 + 0.045 * v.r + 0.03 * churn) * (1.0 + 1.5 * big);
	float n3 = vn(vec2(along * 2.3, sign(x) * 5.0));
	n1 = mix(n1, n3, 0.75 * big); // längre vågor i vallen
	float berm = exp(-pow((q - width * 0.9) / width, 2.0)) * out_ * (0.45 + 1.1 * n1 * n2 + 0.25 * n2);
	float h = floor_ + berm * d * mix(0.62, 0.42, big);
	float cover = max(inside, clamp(berm * 1.4, 0.0, 1.0));
	COLOR = vec4(0.5 + h / span, max(inside, cover * 0.8) * smoothstep(0.0, 0.22, v.r), clamp(berm * (0.35 + 0.65 * v.r) + inside * churn * (0.25 + 0.6 * n2), 0.0, 1.0), cover * smoothstep(0.0, 0.06, v.r));
}
