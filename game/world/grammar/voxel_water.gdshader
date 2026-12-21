shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, shadows_disabled;
// Voxel water for the overworld (VoxelOverworld._build_water): a stepped surface on the 0.5 m lattice.
// Still water is tinted by depth in four steps and carries slow ripple lines; nothing on it is decided cell by
// cell, so it never reads as a checkerboard. Under the falls the pool is darker and foam gathers in blobs of
// several voxels that thin out downstream. A falling face is the river's dark water in sliding columns, a glassy
// lip, and white only at its foot where it lands on a ledge or the pool.
// COLOR.r = depth (0 shallow, 1 deep), COLOR.g = churn (1 on a cascade, less in a plunge pool), COLOR.b = how far
// along a ledge (0 where the water lands). UV on a falling face = (foot height, lip height).

uniform vec3 deep_color : source_color = vec3(0.045, 0.13, 0.17);
uniform vec3 shallow_color : source_color = vec3(0.16, 0.34, 0.33);
uniform vec3 foam_color : source_color = vec3(0.80, 0.88, 0.90);
uniform float gain = 0.6;
uniform float pool_y = -1.6;        // the water level at the foot of the falls
uniform float fall_top_y = 10.95;    // the upper river

#include "res://shaders/include/region_look.gdshaderinc"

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
	vec3 sc_ = shallow_color;
	vec3 dc_ = deep_color;
	if (region_look) {
		look_water(wpos.xz, sc_, dc_);   // region water only (RegionBiomeLook)
	}
	float depth = COLOR.r;
	float churn = COLOR.g;
	vec3 col = mix(sc_, dc_, depth);
	float alpha = mix(0.58, 0.95, depth);
	float rough = 0.30;
	if (abs(wnrm.y) < 0.5) {
		// A falling face. UV.x is the height it lands at, UV.y the lip it pours from. The body is the river's own
		// dark water in columns two to four voxels wide that slide down at their own pace, a little lighter or
		// darker than each other (never white). The lip carries a glassy lighter curl a voxel or two deep. White
		// is only where the water lands: a band of broken foam at the foot whose ragged top boils up and down
		// per column, and short spits of spray thrown back up the face from it.
		float foot_y = UV.x;
		float lip_y = UV.y;
		float tall = max(lip_y - foot_y, 0.25);
		float from_foot = wpos.y - foot_y;
		float from_lip = lip_y - wpos.y;
		float across = floor((wpos.x + wpos.z) * 8.0);
		float band = floor(across / 3.0);
		float speed = 4.0 + 2.5 * h21(vec2(band, 3.0));
		float seg = floor((wpos.y * 8.0 + TIME * speed * 8.0) / (10.0 + 14.0 * h21(vec2(band, 5.0))));
		float tone = h21(vec2(band, seg));
		vec3 body = mix(dc_ * 1.05, mix(dc_, sc_, 0.55), floor(tone * 3.0) / 2.0);
		// A pale thread now and then: one column in nine, a short run, never a stripe down the whole face.
		float thread = step(0.89, h21(vec2(band, 21.0))) * step(0.55, h21(vec2(band, seg + 9.0)));
		col = mix(body, foam_color * 0.85, thread * 0.55);
		// The lip: the water bends over glassy and light before it falls.
		float lip = 1.0 - step(0.19, from_lip);
		col = mix(col, mix(sc_, foam_color, 0.25) * 1.25, lip * 0.85);
		// The foot: foam in whole voxels, its top ragged by column and boiling with time.
		float boil = floor(h21(vec2(floor(across / 2.0), floor(TIME * 4.0 + h21(vec2(band, 1.0)) * 7.0))) * 6.0) / 8.0;
		float foam_h = clamp(tall * 0.16, 0.35, 0.9) + boil;
		vec3 spray = vec3(0.93, 0.95, 0.95);
		if (from_foot < foam_h) {
			col = spray * mix(1.0, 0.86, step(0.6, h21(vec2(across, floor(wpos.y * 8.0)))));
		} else if (from_foot < foam_h + 0.6) {
			// Spits of spray thrown back up the face: sparse pairs of voxels.
			float spit = step(0.8, h21(vec2(floor(across / 2.0), floor((wpos.y * 8.0 - TIME * 10.0) / 2.0))));
			col = mix(col, spray, spit * 0.85);
		}
		alpha = 1.0;
		rough = 0.35;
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
		if (churn > 0.99) {
			// A ledge: white where the fall above lands on it (COLOR.b near 0), settling to dark fast water
			// with a few rafts by the time it reaches the next lip.
			float land = 1.0 - smoothstep(0.15, 0.6, COLOR.b);
			foam = step(mix(0.78, 0.15, land), blob);
			col = mix(dc_ * 1.1, col, 0.4);
		}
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
