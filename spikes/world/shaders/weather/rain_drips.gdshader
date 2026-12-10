shader_type particles;
// Drips: drops that gather on the edges of roofs, eaves, branches and crowns (anywhere the landing
// height falls away sharply), hang and swell for a moment, then fall. Only where the surface is still
// wet (the world's wetness grid), so eaves keep dripping after the rain stops and dry out in time.
#include "res://shaders/weather/weather_common.gdshaderinc"

uniform float radius = 14.0;
uniform float drip = 1.0;                  // overall drip rate (weather)
uniform sampler3D wetness_grid : filter_linear, repeat_disable;
uniform vec3 grid_origin;
uniform vec3 grid_extent = vec3(1.0);

void start() {
	uint s = RANDOM_SEED ^ (INDEX * 49979687u) ^ (NUMBER * 86028121u);
	float a = rnd(s) * TAU;
	float r = sqrt(rnd(s)) * radius;
	vec2 xz = center.xz + vec2(cos(a), sin(a)) * r;
	xz = (floor((xz - land_origin) / land_texel) + 0.5) * land_texel + land_origin;  // column centre
	float w0;
	float h0 = land_at(xz, w0);
	// The lowest of the four neighbours: an edge if the ground drops away by 6+ voxels there.
	vec2 best = vec2(0.0);
	float hn = h0;
	for (int i = 0; i < 4; i++) {
		vec2 d = vec2(i == 0 ? 1.0 : (i == 1 ? -1.0 : 0.0), i == 2 ? 1.0 : (i == 3 ? -1.0 : 0.0));
		float wn;
		float h = land_at(xz + d * land_texel, wn);
		if (h < hn) {
			hn = h;
			best = d;
		}
	}
	vec3 p = vec3(xz.x + best.x * land_texel * 0.55, h0 - 0.03, xz.y + best.y * land_texel * 0.55);
	float wet = texture(wetness_grid, (vec3(xz.x, h0 + 0.3, xz.y) - grid_origin) / grid_extent).r;
	bool edge = w0 < 0.5 && h0 - hn > 6.0 * voxel_scale;
	if (!edge || rnd(s) > drip * smoothstep(0.25, 0.8, wet)) {
		ACTIVE = false;
	}
	TRANSFORM = mat4(1.0);
	TRANSFORM[3].xyz = p;
	VELOCITY = vec3(0.0);
	CUSTOM = vec4(0.0, 0.2 + 0.7 * rnd(s), 0.0, 0.0);   // y = how long it hangs
	COLOR = vec4(1.0, 1.0, 1.0, 0.85);
}

void process() {
	CUSTOM.x += DELTA;
	float hang = CUSTOM.y;
	float sw = 1.0;
	if (CUSTOM.x < hang) {
		VELOCITY = vec3(0.0);
		sw = mix(0.35, 1.0, CUSTOM.x / hang);   // swelling on the edge
	} else {
		VELOCITY.y -= 9.8 * DELTA;
		VELOCITY.xz = wind_push * 0.25;
	}
	float water;
	if (TRANSFORM[3].y < land_at(TRANSFORM[3].xz, water)) {
		ACTIVE = false;
	}
	float stretch = CUSTOM.x < hang ? 0.45 * sw : clamp(0.5 - VELOCITY.y * 0.12, 0.5, 1.3);
	TRANSFORM[0].xyz = vec3(sw, 0.0, 0.0);
	TRANSFORM[1].xyz = vec3(0.0, stretch, 0.0);
	TRANSFORM[2].xyz = vec3(0.0, 0.0, sw);
}
