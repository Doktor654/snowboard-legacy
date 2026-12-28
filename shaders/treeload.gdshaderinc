// Hur mycket snö en gran bär. Delas av den riktiga granen (treesnow) och bilden på avstånd (impostor), så att de alltid är överens.
// Fyra nivåer, 0 = lite, 3 = fullastad. Varje nivå är bakad som en egen rad i tree_impostor.png.
uniform float snow_load = 0.7; // banans mängd 0-1, sätts av SnowLoad
uniform float snow_spread = 0.6; // hur olika granarna är
float tree_level(vec3 o) {
	float r = fract(sin(dot(o.xz, vec2(41.31, 17.93))) * 24634.63);
	return floor(clamp(snow_load + (r - 0.5) * snow_spread, 0.0, 1.0) * 3.999);
}
// Drar in kuddar som har rasat till sin gömma mellan barren. uv.x = kuddens slumptal, uv.y = gömmans höjd
vec3 tree_melt(vec3 v, vec2 uv, float lv) {
	float left = lv < 0.5 ? 0.40 : (lv < 1.5 ? 0.62 : (lv < 2.5 ? 0.86 : 1.4)); // så stor del av kuddarna är kvar
	float k = smoothstep(0.0, 0.22, left - uv.x) * (lv < 0.5 ? 0.90 : (lv < 1.5 ? 0.95 : (lv < 2.5 ? 1.0 : 1.09)));
	return mix(vec3(v.x * 0.3, uv.y, v.z * 0.3), v, k);
}
// Snöns färg: vit ovanpå, kall blå på undersidan. u = ytans lutning uppåt (-1 till 1), ao = skuggningen i nätet
vec3 snow_albedo(float u, float ao) {
	return mix(vec3(0.46, 0.62, 0.90), vec3(0.85, 0.89, 0.955), smoothstep(-0.25, 0.45, u)) * mix(vec3(0.84, 0.90, 0.97), vec3(1.0), smoothstep(0.35, 0.80, u)) * mix(vec3(0.50, 0.58, 0.74), vec3(1.0), ao);
}
