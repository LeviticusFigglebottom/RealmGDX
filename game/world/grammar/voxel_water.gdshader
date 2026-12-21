shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, shadows_disabled, specular_schlick_ggx;
// Voxel water, everywhere outdoors: WaterSurface's mesh (Belorgard, the region's pages), one material a place.
// Flat water: its colour goes from a see-through shallow to the deep with the real depth; streaks and riffles of 1/8 m
// voxels are carried along the current (two-phase, so they never stretch), slack water only breathes with the wind; it
// takes the sky by the angle it is seen at, and the dark of the bank where it lies close under one; foam gathers along
// the banks of fast water, behind piers, under the wheel and below a fall. Clear, murky (duckweed) and icy water come from
// the biome (region_look: the water's clarity, the snow flag). A falling face is the river's dark water in sliding
// columns, a glassy lip, and white only at its foot. The wet rim is a dark film on the ground beside the water.
// No screen or depth texture is read, so it costs no extra pass.
// Vertex data: water_surface.gd.

global uniform vec3 sky_zenith;
global uniform vec3 sky_horizon;

uniform vec3 deep_color : source_color = vec3(0.045, 0.150, 0.165);
uniform vec3 shallow_color : source_color = vec3(0.20, 0.38, 0.32);
uniform vec3 foam_color : source_color = vec3(0.80, 0.88, 0.90);
uniform float gain = 0.6;
uniform float sky_gain = 0.42;       // how much of the sky the surface gives back
uniform float clarity = 0.7;         // 0 a bog .. 1 a mountain tarn
uniform float pool_y = -1.6;         // the water level at the foot of the falls
uniform float fall_top_y = 10.95;    // the upper river

#include "res://shaders/include/region_look.gdshaderinc"

varying vec3 wpos;
varying vec3 wnrm;
varying vec2 flow;

float h21(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), f.x), mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), f.x), f.y);
}

// Noise drawn out along `dir`: three taps down the current.
float streak(vec2 p, vec2 dir) {
	return (vnoise(p * 1.9 - dir * 0.75) + vnoise(p * 1.9) + vnoise(p * 1.9 + dir * 0.75)) / 3.0;
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = NORMAL;
	flow = UV2;
}

void fragment() {
	vec3 sc_ = shallow_color;
	vec3 dc_ = deep_color;
	float clear = clarity;
	float icy = 0.0;
	if (region_look) {
		vec2 more = look_water(wpos.xz, sc_, dc_);   // region water only (RegionBiomeLook)
		clear = more.x;
		icy = more.y;
	}
	float depth = COLOR.r;
	float churn = COLOR.g;
	vec3 col = mix(sc_, dc_, depth);
	float alpha = 0.9;
	float rough = 0.30;
	float spec = 0.42;
	vec3 glow = vec3(0.0);
	float dist = length(VERTEX);
	float near = 1.0 - smoothstep(30.0, 110.0, dist);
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
	} else if (COLOR.a < 0.5) {
		// The wet rim: UV.x 0 at the waterline, 1 where the ground is dry again.
		vec2 rc = floor(wpos.xz * 8.0);
		float wet = clamp(1.0 - UV.x + (h21(rc) - 0.5) * 0.30, 0.0, 1.0);
		col = vec3(0.030, 0.026, 0.020);
		alpha = smoothstep(0.15, 0.8, wet) * 0.46 * (1.0 - smoothstep(22.0, 40.0, dist));
		rough = 0.62;
		spec = 0.25;
	} else {
		float bank = UV.x;
		float sp = length(flow);
		float run = smoothstep(0.08, 0.7, sp);
		vec2 dir = sp > 0.03 ? flow / sp : vec2(0.8, 0.6);
		vec2 q = floor(wpos.xz * 8.0) / 8.0 + 0.0625;
		// The current, in two phases half a turn apart: each is carried on, fades out and starts again.
		float period = 2.6;
		float t0 = TIME / period;
		float p0 = fract(t0);
		float p1 = fract(t0 + 0.5);
		float w1 = abs(p0 * 2.0 - 1.0);
		vec2 a0 = q - flow * (p0 - 0.5) * period;
		vec2 a1 = q - flow * (p1 - 0.5) * period + vec2(17.3, 9.1);
		float s = mix(streak(a0, dir), streak(a1, dir), w1);
		s = mix(s, (floor(s * 9.0) + 0.5) / 9.0, near);      // flat facets with crisp edges, as everything here is cut
		// Slack water: contours of a slow swell, a voxel or two wide and metres long.
		float r = vnoise(q * vec2(0.55, 1.6) + vec2(TIME * 0.05, TIME * 0.03)) + 0.5 * vnoise(q * vec2(1.7, 0.6) - TIME * 0.035);
		float line = 1.0 - smoothstep(0.0, 0.03, abs(fract(r * 3.0) - 0.5));
		// How deep it looks: clear water shows its bed, murky water hides it within a hand.
		float metres = depth * 2.4;
		float murk = mix(5.5, 1.15, clear);
		float body = 1.0 - exp(-metres * murk);
		col = mix(sc_, dc_, smoothstep(0.05, 0.95, 1.0 - exp(-metres * mix(3.0, 1.0, clear))));
		// Riffles in four tones, stronger with the current and over a shallow bed.
		float tone = floor(clamp((s - 0.28) * 2.3, 0.0, 0.999) * 4.0) / 3.0;
		float rough_k = run * mix(0.55, 1.0, 1.0 - depth);
		col *= mix(1.0, 0.74 + 0.52 * tone, rough_k * mix(0.35, 1.0, near));
		col = mix(col, col * 1.45 + sc_ * 0.05, line * mix(0.42, 0.10, run) * near);
		// The surface tilts with its riffles: what it gives back of the sky breaks up with them.
		vec2 tilt = dir * (s - 0.5) * mix(0.10, 0.42, run) + vec2(-dir.y, dir.x) * (floor(r * 6.0) / 6.0 - 0.7) * 0.14;
		tilt += (vec2(h21(q), h21(q + 7.7)) - 0.5) * 0.055 * (1.0 - smoothstep(8.0, 30.0, dist));      // a glint breaks into voxels
		vec3 up_v = normalize((VIEW_MATRIX * vec4(normalize(vec3(-tilt.x * near, 1.0, -tilt.y * near)), 0.0)).xyz);
		float ndv = clamp(dot(up_v, VIEW), 0.0, 1.0);
		float fres = 0.03 + 0.97 * pow(1.0 - ndv, 4.0);
		vec3 rd = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, up_v), 0.0)).xyz;
		vec3 sky = mix(sky_horizon, sky_zenith, sqrt(clamp(rd.y, 0.0, 1.0)));
		// Under a bank it mirrors the bank: dark, and a little of the ground's colour.
		float shade = mix(0.34, 1.0, smoothstep(0.2, 3.2, bank + (s - 0.5) * 1.2));
		glow = sky * fres * shade * sky_gain;
		alpha = max(mix(0.16, 0.97, body), fres * 0.9);
		// Foam on the quarter-metre lattice, carried by the current: rafts of several voxels, never single flecks.
		vec2 fc0 = floor((wpos.xz - flow * (p0 - 0.5) * period) * 5.0) / 5.0;
		vec2 fc1 = floor((wpos.xz - flow * (p1 - 0.5) * period + vec2(5.7, 3.1)) * 5.0) / 5.0;
		float blob = mix(vnoise(fc0 * 0.9) * 0.6 + vnoise(fc0 * 2.3) * 0.4, vnoise(fc1 * 0.9) * 0.6 + vnoise(fc1 * 2.3) * 0.4, w1);
		float c4 = churn * churn * churn;
		float foam = step(mix(1.02, 0.36, c4) - 0.10 * churn, blob);
		// Along the banks of moving water a broken line; round slack water only a pale lip that comes and goes.
		float edge = bank + (vnoise(q * 1.4 + 3.0) - 0.5) * 0.34;
		float lap = 0.06 * sin(TIME * 0.9 + vnoise(q * 0.5) * 9.0);
		foam = max(foam, step(edge, 0.10 + 0.34 * run + lap) * step(mix(0.62, 0.44, run), blob) * step(0.12, run));
		float lip = step(edge, 0.10 + lap) * (1.0 - run);
		col = mix(col, foam_color * 0.55, lip * 0.35 * near);
		if (icy > 0.0) {
			// Shore ice on slack water: plates with dark cracks, thinning out where the current runs.
			float cold = icy * (1.0 - smoothstep(0.25, 0.7, sp)) * (1.0 - smoothstep(1.2, 3.4, bank + (vnoise(q * 0.5) - 0.5) * 2.5));
			float plate = step(0.45, cold);
			float crack = 1.0 - smoothstep(0.0, 0.05, abs(vnoise(q * 0.8 + 40.0) - 0.5));
			col = mix(col, mix(vec3(0.62, 0.74, 0.80), vec3(0.20, 0.32, 0.38), crack * 0.7) * (0.92 + 0.08 * h21(floor(q * 2.0))), plate);
			alpha = mix(alpha, 0.95, plate);
			glow *= mix(1.0, 0.35, plate);
			foam *= 1.0 - plate;
		}
		if (clear < 0.45) {
			// Duckweed on still bog water, in rafts that gather to the banks.
			float weed = step(0.56 + 0.10 * smoothstep(0.5, 3.0, bank) + 0.35 * run, vnoise(q * 0.55 + vec2(TIME * 0.006, 0.0)) * 0.7 + vnoise(q * 2.1) * 0.3)
				* smoothstep(0.45, 0.3, clear);
			col = mix(col, vec3(0.13, 0.20, 0.045) * (0.8 + 0.4 * h21(floor(wpos.xz * 8.0))), weed);
			alpha = mix(alpha, 0.98, weed);
			glow *= 1.0 - weed * 0.9;
			rough = mix(rough, 0.9, weed);
		}
		col = mix(col, foam_color * mix(0.78, 1.0, blob), foam * mix(0.62, 1.0, max(c4, run)));
		alpha = mix(alpha, 0.97, foam);
		glow *= 1.0 - foam * 0.8;
		rough = mix(mix(0.24, 0.36, run), 0.62, max(foam, churn * 0.6));
		spec = 0.24;                         // the sky is given back above; the engine's own reflection only helps
		NORMAL = up_v;
	}
	ALBEDO = col * gain;
	EMISSION = glow;
	ALPHA = alpha;
	ROUGHNESS = rough;
	SPECULAR = spec;
	METALLIC = 0.0;
}
