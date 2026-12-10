shader_type particles;
// Splash crowns: little rings of voxels that pop up and out where rain lands on solid ground, roofs,
// leaves and rocks alike (water gets rings in the water shader instead). Placed straight on the
// landing map, so they appear wherever the rain really reaches. CUSTOM.x = age (s) for the draw shader.
#include "res://shaders/weather/weather_common.gdshaderinc"

uniform float radius = 13.0;

void start() {
	uint s = RANDOM_SEED ^ (INDEX * 15485863u) ^ (NUMBER * 32452843u);
	float a = rnd(s) * TAU;
	float r = pow(rnd(s), 0.75) * radius;    // a little denser near the eye
	vec2 xz = center.xz + vec2(cos(a), sin(a)) * r;
	float water;
	float y = land_at(xz, water);
	if (water > 0.5 || y < -1000.0) {
		ACTIVE = false;
	}
	float turn = rnd(s) * TAU;
	float sc = 0.7 + 0.6 * rnd(s);
	TRANSFORM = mat4(vec4(cos(turn) * sc, 0, sin(turn) * sc, 0), vec4(0, sc, 0, 0), vec4(-sin(turn) * sc, 0, cos(turn) * sc, 0), vec4(xz.x, y + 0.002, xz.y, 1.0));
	VELOCITY = vec3(0.0);
	CUSTOM = vec4(0.0);
	COLOR = vec4(1.0);
}

void process() {
	CUSTOM.x += DELTA;
}
