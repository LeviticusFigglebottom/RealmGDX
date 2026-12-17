shader_type spatial;
// Every open fire of the valley in one draw call (VoxelOverworld._build_fires): each instance is one cube of a flame,
// moved and coloured here. The shape, colours and motion are VoxelFlame.pose's; keep the two alike.
// INSTANCE_CUSTOM: r = this cube's phase, g = its tongue (0 the tall middle one, 1 and 2 the side ones), b = the flame's
// own phase, a = the flame's size (1 = a torch in a basket).
render_mode unshaded, shadows_disabled;

const float VOXEL = 0.0625;

varying vec3 glow;

vec3 heat(float u) {
	vec3 a = vec3(1.25, 0.70, 0.20);
	vec3 b = vec3(1.20, 0.42, 0.06);
	vec3 c = vec3(0.95, 0.17, 0.02);
	vec3 d = vec3(0.36, 0.03, 0.005);
	return u < 0.28 ? mix(a, b, u / 0.28) : (u < 0.62 ? mix(b, c, (u - 0.28) / 0.34) : mix(c, d, (u - 0.62) / 0.38));
}

void vertex() {
	float seed = INSTANCE_CUSTOM.r;
	float tongue = floor(INSTANCE_CUSTOM.g * 2.0 + 0.5);
	float own = INSTANCE_CUSTOM.b * 10.0;
	float size = INSTANCE_CUSTOM.a * 4.0;
	float t = TIME + own;
	float u = fract(t * 1.15 + seed);
	float lean = sin(t * 5.3 + u * 4.0) * 0.8 + sin(t * 2.1 + own) * 0.6;
	float turn = own * 3.0 + tongue * 3.1415927;
	float out_by = tongue > 0.5 ? 1.5 : 0.0;
	float tall = (tongue > 0.5 ? 4.2 : 7.0) * (0.88 + 0.12 * sin(t * 7.0 + tongue * 2.0));
	float loose = (1.0 - u) * 1.3;
	vec3 at = vec3(cos(turn) * out_by * (1.0 - 0.6 * u) + (fract(seed * 7.13) - 0.5) * loose + lean * u,
			0.4 + u * tall,
			sin(turn) * out_by * (1.0 - 0.6 * u) + (fract(seed * 13.7) - 0.5) * loose + cos(t * 4.1 + u * 3.0) * 0.5 * u);
	float s = mix(1.9, 0.4, u) * smoothstep(-0.08, 0.16, u);
	VERTEX = (VERTEX * s + at * VOXEL) * size;
	glow = heat(clamp(u + (tongue > 0.5 ? 0.14 : 0.0) + (fract(seed * 5.3) - 0.5) * 0.3, 0.0, 1.0));
}

void fragment() {
	ALBEDO = glow;
}
