shader_type particles;
// Raindrops: voxel streaks falling around the camera at terminal speed, slanted by the wind. Each one
// dies on the voxel it would hit (roofs, eaves, crowns, water), so nothing rains through cover.
#include "res://shaders/weather/weather_common.gdshaderinc"

uniform float radius = 18.0;
uniform float fall_speed = 9.0;
uniform float height = 16.0;

void start() {
	uint s = RANDOM_SEED ^ (INDEX * 7919u) ^ (NUMBER * 104729u);
	float a = rnd(s) * TAU;
	float r = sqrt(rnd(s)) * radius;
	float up = 1.0 + rnd(s) * height;
	vec3 p = center + vec3(cos(a) * r, up, sin(a) * r);
	p.xz -= wind_push * (up / fall_speed);   // start upwind so they land around the camera
	float v = fall_speed * (0.85 + 0.3 * rnd(s));
	VELOCITY = vec3(wind_push.x, -v, wind_push.y);
	TRANSFORM = mat4(1.0);
	TRANSFORM[3].xyz = p;
	COLOR = vec4(1.0, 1.0, 1.0, 0.55 + 0.45 * rnd(s));
}

void process() {
	float water;
	if (TRANSFORM[3].y < land_at(TRANSFORM[3].xz, water)) {
		ACTIVE = false;
	}
	mat3 b = along(-VELOCITY, 1.0);
	TRANSFORM[0].xyz = b[0];
	TRANSFORM[1].xyz = b[1];
	TRANSFORM[2].xyz = b[2];
}
