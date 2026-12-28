// Hur mycket snö en gran bär. Delas av den riktiga granen (treesnow), bilden på avstånd (impostor) och bakningen.
// Sex nivåer: 0-1 lite, 2-3 lagom, 4-5 mycket. SnowLoad delar ut dem, och varje nivå är bakad som en egen rad i tree_impostor.png.
// tree_melt drar in kuddar som har rasat till sin gömma mellan barren. uv.x = kuddens slumptal, uv.y = gömmans höjd
vec3 tree_melt(vec3 v, vec2 uv, float lv) {
	int l = int(lv + 0.5);
	float left = l < 2 ? (l == 0 ? 0.38 : 0.46) : (l < 4 ? (l == 2 ? 0.64 : 0.74) : (l == 4 ? 1.02 : 1.4)); // så stor del av kuddarna är kvar
	float h = l == 1 || l == 3 ? 1.0 - uv.x : uv.x; // varannan nivå har tappat snön på andra ställen
	float k = smoothstep(0.0, 0.22, left - h) * (l < 2 ? 0.90 : (l < 4 ? 0.96 : (l == 4 ? 1.02 : 1.09)));
	return mix(vec3(v.x * 0.3, uv.y, v.z * 0.3), v, k);
}
// Snöns färg: vit ovanpå, kall blå på undersidan. u = ytans lutning uppåt (-1 till 1), ao = skuggningen i nätet
vec3 snow_albedo(float u, float ao) {
	return mix(vec3(0.46, 0.62, 0.90), vec3(0.85, 0.89, 0.955), smoothstep(-0.25, 0.45, u)) * mix(vec3(0.84, 0.90, 0.97), vec3(1.0), smoothstep(0.35, 0.80, u)) * mix(vec3(0.50, 0.58, 0.74), vec3(1.0), ao);
}
// Snön tar emot ljuset mjukare än barren: gränsen mellan sol och skugga är en kort övertoning
float snow_light(float nl, float shadow) { return smoothstep(-0.04, 0.30, nl) * smoothstep(0.20, 0.75, shadow); }
