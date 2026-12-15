shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, shadows_disabled;
// Voxel water for the overworld (VoxelOverworld._build_water): a stepped surface on the 0.5 m lattice. Everything
// moves in whole cells: still water drifts slow light cells downstream, falls and rapids drop white voxel streaks.
// COLOR.r = depth (0 shallow, 1 deep), COLOR.g = churn (1 on a cascade, less in a plunge pool or under a bridge).

uniform vec3 deep_color : source_color = vec3(0.07, 0.20, 0.25);
uniform vec3 shallow_color : source_color = vec3(0.20, 0.42, 0.40);
uniform vec3 foam_color : source_color = vec3(0.82, 0.90, 0.92);
uniform float gain = 0.6;

varying vec3 wpos;
varying vec3 wnrm;

float h21(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = NORMAL;
}

void fragment() {
	float depth = COLOR.r;
	float churn = COLOR.g;
	vec3 col = mix(shallow_color, deep_color, depth);
	float alpha = mix(0.62, 0.90, depth);
	if (abs(wnrm.y) < 0.5) {
		// A falling face: 1/8 m voxels drop in steps; one column in three carries a white streak.
		vec2 across = floor(vec2(wpos.x + wpos.z, 0.0) * 4.0);
		float speed = 6.0 + 4.0 * h21(across + 3.0);
		float row = floor(wpos.y * 8.0 + floor(TIME * speed));
		float n = h21(vec2(across.x, row));
		// Each quarter-metre column is a white rope of falling voxels with blue gaps; a few columns run clear.
		float rope = step(0.22, h21(across + 7.0));
		float streak = step(0.30, n) * rope;
		col = mix(mix(shallow_color, foam_color, 0.35), foam_color * 1.25, streak);
		alpha = 0.94;
	} else {
		// Flat water: quarter-metre cells; a few lighter cells drift, more of them (and whiter) where it churns.
		vec2 cell = floor(wpos.xz * 4.0);
		float t = floor(TIME * mix(1.2, 5.0, churn));
		float n = h21(cell + vec2(t * 0.37, t * 0.61));
		float glint = step(mix(0.93, 0.40, churn), n);
		col = mix(col, mix(shallow_color * 1.5, foam_color, churn), glint * mix(0.35, 0.95, churn));
		alpha = mix(alpha, 0.95, glint * churn);
	}
	ALBEDO = col * gain;
	ALPHA = alpha;
	ROUGHNESS = mix(0.12, 0.5, churn);
	SPECULAR = 0.5;
	METALLIC = 0.0;
}
