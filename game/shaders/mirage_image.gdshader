shader_type spatial;
// A thing seen in hot air (bodies/sk/live.gd): only from afar. It stands a little off the ground and trembles, and under it hangs its
// likeness on its head (`down` 1). Come nearer than 55 m and it thins; at 30 it was never there.
render_mode blend_mix, depth_prepass_alpha, cull_back, unshaded, shadows_disabled;

global uniform vec3 sky_horizon;

uniform float down = 0.0;
uniform float lift = 1.5;

varying float far;
varying float high;

void vertex() {
	vec3 mid = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	far = distance(mid.xz, CAMERA_POSITION_WORLD.xz);
	high = VERTEX.y;
	float t = TIME * 1.9;
	float shake = (sin(t + VERTEX.y * 2.1) + sin(t * 1.63 + VERTEX.y * 4.7)) * 0.10;
	if (down > 0.5) {
		VERTEX.y = lift - VERTEX.y * 0.42;            // squeezed, as air near the sand squeezes it
		NORMAL.y = -NORMAL.y;
		shake *= 1.8;
	} else {
		VERTEX.y += lift;
	}
	VERTEX.xz += normalize(vec2(CAMERA_POSITION_WORLD.z - mid.z, mid.x - CAMERA_POSITION_WORLD.x) + vec2(0.001)) * shake;
}

void fragment() {
	float seen = smoothstep(30.0, 55.0, far);
	float torn = down > 0.5 ? 0.62 - 0.05 * high : 0.92;
	float line = 0.86 + 0.14 * sin(high * 9.0 - TIME * 3.0);
	ALBEDO = mix(COLOR.rgb * (0.75 + 0.25 * abs(NORMAL.y)) * 1.6, sky_horizon, 0.28 + 0.12 * down);
	ALPHA = clamp(seen * torn * line, 0.0, 1.0);
}
