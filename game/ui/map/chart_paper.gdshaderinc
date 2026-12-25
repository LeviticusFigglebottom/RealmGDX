// The map's vellum: warm, unevenly stained, with fine fibres. `p` in 1/1024 of a sheet.

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 345.45));
	p += dot(p, p + 34.345);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x), mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x), f.y);
}

vec3 paper(vec2 p) {
	float stain = 0.55 * vnoise(p / 210.0) + 0.3 * vnoise(p / 74.0 + 9.0) + 0.15 * vnoise(p / 21.0 + 3.0);
	float fibre = vnoise(vec2(p.x * 0.9, p.y * 0.12)) * 0.5 + vnoise(vec2(p.x * 0.14, p.y * 1.1) + 17.0) * 0.5;
	vec3 c = mix(vec3(0.905, 0.825, 0.655), vec3(0.80, 0.69, 0.50), smoothstep(0.38, 0.85, stain));
	return c * (0.965 + 0.055 * fibre) - 0.012 * hash21(floor(p * 1.7));
}
