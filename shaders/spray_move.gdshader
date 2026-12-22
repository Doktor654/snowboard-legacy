shader_type particles;
render_mode disable_velocity, disable_force;
// Rörelsen för snösprutets alla lager. Startar längs brädans kant, bromsas av luften och stannar på snön.
// Ut: COLOR.rgb = fart i m/s, COLOR.a = täthet. CUSTOM = (vridning, ålder 0..1, slump, storlek i m)
uniform vec3 path_a; // kantens mitt förra bilden
uniform vec3 path_b; // och nu
uniform vec3 axis = vec3(0.0, 0.0, 1.0); // brädans riktning gånger halva längden
uniform vec2 along = vec2(-1.0, 1.0); // vilken del av kanten som kastar
uniform vec3 ground_n = vec3(0.0, 1.0, 0.0);
uniform vec3 carry; // fart som följer med åkaren
uniform vec3 out_dir = vec3(1.0, 0.0, 0.0);
uniform vec2 out_speed = vec2(1.0, 3.0);
uniform vec2 up_speed = vec2(0.5, 2.0);
uniform float both = 0.0; // andel som kastas åt motsatt håll
uniform float scatter = 0.3;
uniform vec2 size = vec2(0.01, 0.02);
uniform float grow = 0.0; // hur många gånger större vid slutet
uniform float density = 1.0;
uniform float fade = 0.45; // ålder då den börjar tona bort
uniform float drag = 2.0;
uniform float gravity = 9.8;
uniform float swirl = 0.0;
uniform float bounce = 0.0;
uniform float lift = 0.0; // hur högt över snön den vilar, i radier

uint hash(uint x) { x = ((x >> uint(16)) ^ x) * uint(0x45d9f3b); x = ((x >> uint(16)) ^ x) * uint(0x45d9f3b); return (x >> uint(16)) ^ x; }
float rand(inout uint s) { s = hash(s + uint(1)); return float(s & uint(0xFFFFFF)) / 16777215.0; }

void start() {
	uint s = hash(NUMBER * uint(3) + uint(1) + RANDOM_SEED);
	if (rand(s) > AMOUNT_RATIO) { ACTIVE = false; }
	float u = mix(along.x, along.y, rand(s));
	vec3 g = mix(path_a, path_b, rand(s)) + axis * u;
	float sz = mix(size.x, size.y, pow(rand(s), 2.0));
	float side = rand(s) < both ? -1.0 : 1.0;
	float k = rand(s); // samma tal styr fart ut och upp, så att sprutet blir en solfjäder och inte en boll
	vec3 v = out_dir * side * mix(out_speed.x, out_speed.y, k * sqrt(k)) + ground_n * mix(up_speed.x, up_speed.y, k * mix(0.45, 1.0, rand(s)));
	vec3 r = vec3(rand(s), rand(s), rand(s)) * 2.0 - 1.0;
	v += r * scatter * (0.4 + length(v) * 0.5);
	VELOCITY = v + carry * mix(0.75, 1.05, rand(s));
	USERDATA1 = vec4(ground_n, dot(g, ground_n));
	USERDATA2 = vec4(mix(0.7, 1.35, rand(s)), rand(s) * 6.283, rand(s), 0.0);
	CUSTOM = vec4(rand(s) * 6.283, 0.0, rand(s), sz);
	TRANSFORM = mat4(1.0);
	TRANSFORM[3].xyz = g + ground_n * sz * lift + out_dir * side * 0.02;
	COLOR = vec4(VELOCITY, 0.0);
}

void process() {
	CUSTOM.y += DELTA / LIFETIME * USERDATA2.x;
	if (CUSTOM.y >= 1.0) { ACTIVE = false; }
	float sz = CUSTOM.w * (1.0 + grow * sqrt(CUSTOM.y));
	vec3 p = TRANSFORM[3].xyz;
	vec3 air = vec3(0.25, 0.0, 0.35); // svag vind uppför backen
	if (swirl > 0.0) {
		vec3 q = p * 1.7 + USERDATA2.y * 0.25;
		air += vec3(sin(q.y * 1.3 + q.z + TIME * 1.1), sin(q.x * 1.1 - q.z * 0.9 + TIME * 0.8) * 0.6, sin(q.x + q.y * 1.7 - TIME * 0.9)) * swirl;
	}
	VELOCITY = air + (VELOCITY - air) * exp(-drag * USERDATA2.x * DELTA);
	VELOCITY.y -= gravity * DELTA;
	p += VELOCITY * DELTA;
	vec3 n = USERDATA1.xyz;
	float d = dot(p, n) - USERDATA1.w - sz * lift;
	if (d < 0.0) { // på snön: studsa lite, glid ut och försvinn
		p -= n * d;
		float vn = dot(VELOCITY, n);
		vec3 t = VELOCITY - n * vn;
		if (vn < 0.0) { VELOCITY = t * exp(-7.0 * DELTA) * (vn < -0.8 ? 0.72 : 1.0) - n * vn * (vn < -0.8 ? bounce * USERDATA2.z : 0.0); }
		CUSTOM.y += DELTA * 1.3;
	} else {
		CUSTOM.x += (USERDATA2.z - 0.5) * DELTA * 9.0 / (1.0 + swirl * 20.0);
	}
	TRANSFORM[0].xyz = vec3(sz, 0.0, 0.0); TRANSFORM[1].xyz = vec3(0.0, sz, 0.0); TRANSFORM[2].xyz = vec3(0.0, 0.0, sz);
	TRANSFORM[3].xyz = p;
	COLOR = vec4(VELOCITY, density * smoothstep(0.0, 0.05, CUSTOM.y) * (1.0 - smoothstep(fade, 1.0, CUSTOM.y)));
}
