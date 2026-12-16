shader_type spatial;
// Chimney smoke for the voxel valley: each MultiMesh instance is one quarter-metre cube that rises from its
// chimney, leans with the wind, grows a little, then shrinks to nothing and starts again. Opaque and unshaded but
// for the sky's colour, so it needs no sorting and costs one draw call for every chimney in the valley.
// INSTANCE_CUSTOM: r = phase, g = speed, b and a = a fixed drift for this puff.
render_mode unshaded, shadows_disabled;

uniform float rise = 4.2;
uniform vec3 tint : source_color = vec3(0.62, 0.61, 0.60);

global uniform vec4 wind;

varying float life;

void vertex() {
	float t = fract(TIME * 0.11 * INSTANCE_CUSTOM.g + INSTANCE_CUSTOM.r);
	life = t;
	// Size: opens quickly, holds, closes at the top. Snapped to eighths so the cube steps rather than swells.
	float s = smoothstep(0.0, 0.18, t) * (1.0 - smoothstep(0.62, 1.0, t)) * (0.7 + 0.9 * t);
	s = floor(s * 8.0 + 0.5) / 8.0;
	vec3 drift = vec3(wind.x, 0.0, wind.y) * (0.5 + wind.z) * t * t * 2.2;
	drift.x += (INSTANCE_CUSTOM.b - 0.5) * 0.7 * t;
	drift.z += (INSTANCE_CUSTOM.a - 0.5) * 0.7 * t;
	VERTEX = VERTEX * s + vec3(0.0, 0.1 + t * rise, 0.0) + drift;
}

void fragment() {
	ALBEDO = mix(tint * 0.78, tint * 1.12, life) * mix(0.85, 1.0, step(0.5, NORMAL.y));
}
