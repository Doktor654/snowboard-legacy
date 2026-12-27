// Spöket: samma ytor som åkaren men i en färg. Tre pass: djup (så att inget syns inuti), tusch runt om och raster på.
uniform float fade = 1.0;
uniform bool under = false; // ligger under jackan
uniform bool gone = false; // ytor som bara stör i en färg, som hårstrån
uniform bool bent = false; // brädans böjning, som i board.gdshader
uniform bool stiff = false;
uniform vec3 curve[33];
uniform bool strap = false; // axelremmar: ändarna följer saken på ryggen (back.gdshader)
uniform mat4 tug = mat4(1.0);

vec3 spot(float z) {
	float t = clamp((z + 0.8) / 1.6, 0.0, 1.0) * 32.0;
	int i = min(int(t), 31);
	return mix(curve[i], curve[i + 1], t - float(i));
}

void bend(inout vec3 v, inout vec3 n) {
	if (!bent) { return; }
	float z0 = stiff ? sign(v.z) * 0.265 : v.z;
	vec3 c = spot(z0);
	mat2 r = mat2(vec2(cos(c.z), sin(c.z)), vec2(-sin(c.z), cos(c.z)));
	v.yz = c.xy + r * vec2(v.y, v.z - z0); n.yz = r * n.yz;
}

vec3 pull(vec3 v, float much) { return strap ? mix(v, (tug * vec4(v, 1.0)).xyz, much) : v; }
