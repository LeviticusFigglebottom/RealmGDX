shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, shadows_disabled;
// Voxel water for the overworld (VoxelOverworld._build_water): a stepped surface on the 0.5 m lattice.
// Still water is tinted by depth in four steps and carries slow ripple lines; nothing on it is decided cell by
// cell, so it never reads as a checkerboard. Under the falls the pool is darker and foam gathers in blobs of
// several voxels that thin out downstream. A falling face is long white ropes, two or three voxels wide, sliding
// down in runs of six rows or more with blue water between them.
// COLOR.r = depth (0 shallow, 1 deep), COLOR.g = churn (1 on a cascade, less in a plunge pool).

uniform vec3 deep_color : source_color = vec3(0.045, 0.13, 0.17);
uniform vec3 shallow_color : source_color = vec3(0.16, 0.34, 0.33);
uniform vec3 foam_color : source_color = vec3(0.80, 0.88, 0.90);
uniform float gain = 0.6;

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
		// A falling face: a pale sheet with long white ropes. A rope is two to four 1/8 m voxels wide and runs
		// three metres or more before it breaks; between ropes the sheet is only a shade darker, so the fall
		// reads as one body of water and never as a chequer.
		float across = floor((wpos.x + wpos.z) * 8.0);
		float band = floor(across / 4.0);
		float wide = 2.0 + floor(h21(vec2(band, 11.0)) * 2.99);
		float in_rope = step(across - band * 4.0, wide - 1.0);
		float speed = 5.0 + 3.0 * h21(vec2(band, 3.0));
		float run = floor((wpos.y * 8.0 + TIME * speed) / 28.0);
		float white = in_rope * step(0.22, h21(vec2(band, run)));
		vec3 sheet = mix(shallow_color, foam_color, 0.62);
		// Whole-voxel flecks ride down the sheet, sparse.
		float fleck = step(0.93, h21(vec2(across, floor((wpos.y * 8.0 + TIME * (speed + 2.0)) / 3.0))));
		col = mix(sheet, foam_color * 1.12, max(white, fleck * 0.6));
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
		col *= mix(1.0, 0.62, pool);
		// Foam sits on the quarter-metre lattice: rafts of several cells, never single flecks.
		vec2 fc = floor(wpos.xz * 4.0) / 4.0;
		float blob = vnoise(fc * 0.9 + vec2(TIME * 0.07, -TIME * 0.2)) * 0.7 + vnoise(fc * 2.3 + vec2(-TIME * 0.1, TIME * 0.24)) * 0.3;
		float foam = step(mix(1.02, 0.30, churn * churn), blob);
		col = mix(col, foam_color * mix(0.86, 1.1, blob), foam);
		alpha = mix(alpha, 0.97, max(foam, pool * 0.5));
		rough = mix(0.30, 0.6, max(foam, churn));
	}
	ALBEDO = col * gain;
	ALPHA = alpha;
	ROUGHNESS = rough;
	SPECULAR = 0.42;
	METALLIC = 0.0;
}
