shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, shadows_disabled;
// Voxel water for the overworld (VoxelOverworld._build_water): a stepped surface on the 0.5 m lattice.
// Still water is tinted by depth in four steps and carries slow ripple lines; nothing on it is decided cell by
// cell, so it never reads as a checkerboard. Under the falls the pool is darker and foam gathers in blobs of
// several voxels that thin out downstream. A falling face is the river's dark water under long white ropes that
// crowd together on the way down and end in a band of foam at the pool.
// COLOR.r = depth (0 shallow, 1 deep), COLOR.g = churn (1 on a cascade, less in a plunge pool).

uniform vec3 deep_color : source_color = vec3(0.045, 0.13, 0.17);
uniform vec3 shallow_color : source_color = vec3(0.16, 0.34, 0.33);
uniform vec3 foam_color : source_color = vec3(0.80, 0.88, 0.90);
uniform float gain = 0.6;
uniform float pool_y = -1.6;        // the water level at the foot of the falls
uniform float fall_top_y = 10.95;    // the upper river

varying vec3 wpos;
varying vec3 wnrm;

float h21(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), f.x), mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = NORMAL;
}

void fragment() {
	float depth = COLOR.r;
	float churn = COLOR.g;
	vec3 col = mix(shallow_color, deep_color, depth);
	float alpha = mix(0.58, 0.95, depth);
	float rough = 0.30;
	if (abs(wnrm.y) < 0.5) {
		// A falling face: the river's own dark water, with long white ropes over it. A rope is two to four 1/8 m
		// voxels wide and runs three metres or more before it breaks. Ropes are thin at the lip, crowd together on
		// the way down and close into a band of foam where the fall meets the pool, so the fall reads as one body
		// of water with a bright foot, never as a pale wall or a chequer.
		float across = floor((wpos.x + wpos.z) * 8.0);
		float band = floor(across / 4.0);
		float wide = 1.0 + floor(h21(vec2(band, 11.0)) * 2.99);
		float in_rope = step(across - band * 4.0, wide - 1.0);
		// Only about one band in three carries a rope; the rest is dark sheet with a thin pale thread now and then.
		float roped = step(h21(vec2(band, 7.0)), 0.34);
		float speed = 5.0 + 3.0 * h21(vec2(band, 3.0));
		float run = floor((wpos.y * 8.0 + TIME * speed) / 40.0);
		float drop = clamp((fall_top_y - wpos.y) / max(fall_top_y - pool_y, 0.1), 0.0, 1.0);    // 0 at the lip, 1 at the pool
		float white = roped * in_rope * step(mix(0.55, 0.08, drop), h21(vec2(band, run)));
		float thread = (1.0 - roped) * step(across - band * 4.0, 0.0) * step(0.62, h21(vec2(band, run + 17.0))) * step(0.3, drop);
		// Broad darker and lighter panels, metres wide, so the sheet has body.
		float panel = floor(vnoise(vec2(floor(across / 12.0) * 0.7, 2.0)) * 3.0) / 2.0;
		vec3 sheet = mix(deep_color, shallow_color, 0.25 + 0.35 * panel) * 1.1;
		// Whole-voxel flecks ride down the sheet, very sparse.
		float fleck = step(0.985, h21(vec2(across, floor((wpos.y * 8.0 + TIME * (speed + 2.0)) / 3.0))));
		vec3 spray = vec3(1.0, 0.985, 0.95);        // warm white: the fall faces away from the sun and takes the sky's blue
		col = mix(sheet, spray * 1.25, max(white, max(fleck, thread) * 0.45));
		// Foam at the foot: the lowest metre and a half boils white, in two stepped bands with a ragged top.
		float foot = wpos.y - pool_y;
		float ragged = floor(h21(vec2(floor(across / 2.0), floor(TIME * 3.0))) * 3.0) / 8.0;
		if (foot < 0.5 + ragged) {
			col = spray * 1.6;
		} else if (foot < 1.25 + ragged * 2.0) {
			col = mix(col, spray * 1.5, 0.6);
		}
		alpha = 1.0;
		rough = 0.55;
	} else {
		vec2 cell = floor(wpos.xz * 8.0) / 8.0;
		// Ripple lines: contours of a slow noise field, a voxel or two wide and metres long.
		float r = vnoise(cell * vec2(0.55, 1.6) + vec2(TIME * 0.035, TIME * 0.02)) + 0.5 * vnoise(cell * vec2(1.7, 0.6) - TIME * 0.025);
		float line = 1.0 - smoothstep(0.0, 0.028, abs(fract(r * 3.0) - 0.5));
		col = mix(col, col * 1.55 + vec3(0.012, 0.02, 0.02), line * mix(0.55, 0.2, churn));
		// The plunge pool: darker where the water is driven down, foam in blobs that break up downstream.
		float pool = smoothstep(0.15, 0.6, churn);
		col *= mix(1.0, 0.78, pool);
		// Foam sits on the quarter-metre lattice: rafts of several cells, never single flecks.
		vec2 fc = floor(wpos.xz * 4.0) / 4.0;
		float blob = vnoise(fc * 0.45 + vec2(TIME * 0.05, -TIME * 0.12)) * 0.75 + vnoise(fc * 1.1 + vec2(-TIME * 0.06, TIME * 0.14)) * 0.25;
		// Dense only in the first metres from the foot; further out a few rafts drift off and thin away.
		float c4 = churn * churn * churn * churn;
		float foam = step(mix(1.02, 0.46, c4) - 0.08 * churn, blob);
		col = mix(col, foam_color * mix(0.80, 1.0, blob), foam * mix(0.75, 1.0, c4));
		alpha = mix(alpha, 0.97, max(foam, pool * 0.5));
		rough = mix(0.30, 0.6, max(foam, churn));
	}
	ALBEDO = col * gain;
	ALPHA = alpha;
	ROUGHNESS = rough;
	SPECULAR = 0.42;
	METALLIC = 0.0;
}
