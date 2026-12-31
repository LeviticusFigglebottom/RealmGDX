shader_type spatial;
// Voxel surfaces: vertex colour carries the palette shade with baked AO (linear).
// UV.x is the sway weight from VoxelVolume (leaves, grass tufts, reeds, flowers); UV2 is the voxel centre.
// UV.y is the surface kind (VoxelPalette.Surface): how that material reacts to conditions.
// Sunlight is dimmed under the voxel clouds (shared cloud lattice), so cloud shadows sweep the land.
// Wetness comes from the world simulation (VoxelConditions, a 3D grid of half-metre cells), sampled on
// the air side of each face. Each material reacts its own way: sand and soil darken and stay matte,
// stone darkens a touch and gains a faint sheen only when properly wet, wood and thatch darken,
// grass barely changes. Dry surfaces look exactly as before.
render_mode diffuse_lambert, specular_schlick_ggx;

#include "res://shaders/include/clouds.gdshaderinc"
#include "res://shaders/include/corner_shade.gdshaderinc"
#include "res://shaders/include/region_look.gdshaderinc"
#include "res://shaders/include/built_water.gdshaderinc"
#include "res://shaders/include/hand_worked.gdshaderinc"

global uniform vec3 sky_zenith;
global uniform vec3 sky_horizon;

uniform float sway_scale = 1.0;
uniform float sway_hang_root = 0.95; // VoxelPalette sway of hanging strands (their roots carry this weight)
uniform float sky_occlusion = 1.0;   // 0 = off: COLOR.a is the baked sky openness (VoxelVolume.bake_sky)
uniform float sky_floor = 0.28;      // fill left in fully enclosed spots (light scattered in from the sides)
uniform float translucency = 1.0;    // light passing through leaves toward the viewer (0 = off)
uniform float albedo_gain = 1.0;     // overworld: the valley rig lights far harder than the hamlet set, so its voxels sit darker
uniform bool snowy = false;          // a land with snow is laid (RegionBiomeLook.dress_plants): it lies on roofs, walls and sills as on the ground
uniform vec4 leaf_hue = vec4(1.0, 1.0, 1.0, 0.0);      // another land's leaves: a hue, and how far they go to it (RegionBiomeLook.dress_plants)
uniform vec3 room_day = vec3(0.0);   // what a worked room's own walls and boards give back of the day (RoomDaylight.fill); 0 at night
uniform float conditions = 1.0;      // 0 = off: ignore the simulated wetness
uniform sampler3D wetness_grid : filter_linear, repeat_disable;
uniform vec3 grid_origin;            // world position of the grid's (0,0,0) corner
uniform vec3 grid_extent = vec3(1.0);// world size of the grid

varying vec3 world_pos;
varying vec2 on_face;                  // a worked face (FineCraft, UV.x < 0): the place on it, in voxels, along its length and across
varying flat float worked;
varying float foliage;                // 1 on swaying voxels (leaves, grass, reeds, flowers)
varying float openness;               // baked sky openness: outer leaves are open, inner ones enclosed
varying float kind;                   // surface kind (VoxelPalette.Surface)
varying float grime;                 // a building variant's wear (RegionSites._instance_layer), strongest at its foot; 0 elsewhere
varying vec2 piece_at;               // PoiWorked: the place on the stone or board
varying flat vec2 piece_half;        // ... half its size
varying flat int piece;              // ... 0 none, 1 a flat piece, 2 a round wall
varying flat vec3 corner;              // one corner's COLOR, for corner_shade
varying float v_spec;                 // fragment -> light: highlight strength (wet stone sheen)
varying float v_rough;

// How each material reacts to water. x: colour at full soak (multiplier), y: extra colour richness,
// z: sheen when properly wet (0 = never shines). Kinds follow VoxelPalette.Surface.
const vec3 WET[13] = vec3[](
	vec3(0.80, 0.10, 0.00),   // matte
	vec3(0.92, 0.06, 0.10),   // leaf: a faint glisten
	vec3(0.84, 0.08, 0.45),   // stone: darkens a touch, faint sheen when wet through
	vec3(0.70, 0.12, 0.05),   // wood: darkens, stays matte
	vec3(0.88, 0.00, 0.30),   // metal
	vec3(1.00, 0.00, 0.15),   // glass
	vec3(0.55, 0.18, 0.00),   // soil, sand, path: much darker, damp, never shiny
	vec3(0.68, 0.08, 0.00),   // cloth, thatch: soaks dark
	vec3(0.92, 0.00, 0.20),   // skin, mushroom caps
	vec3(0.80, 0.08, 0.30),   // mud
	vec3(0.90, 0.10, 0.03),   // grass, moss: barely changes
	vec3(0.90, 0.10, 0.03),   // hanging moss and roots
	vec3(0.84, 0.08, 0.45)    // seep: stone that water runs down
);
const float HANG = 11.0;     // VoxelPalette.Surface.HANG: strands hanging from a ceiling, tips move
const float SEEP = 12.0;     // VoxelPalette.Surface.SEEP: a wet streak; a slick of water creeps down it

const float WATER = 14.0;    // VoxelPalette.Surface.WATER: still water in a trough, a tub, a canal; on a standing face it falls

#include "res://shaders/canopy_cut.gdshaderinc"   // CanopyFade: tree crowns between the lens and a fight (off unless a material sets canopy_cut)

float patch_h(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

// Small patches of tone on a worked face, as on the people's clothes: long narrow ones along the grain of wood, squarish ones on stone and
// lime. Two sizes, so that some run together. Where a patch is less than a pixel it is its own mean, and nothing shimmers.
vec3 patches(vec2 p, float k) {
	bool wood = abs(k - 3.0) < 0.5;
	bool hard = k > 3.5 && k < 5.5;
	vec2 cell = wood ? vec2(1.5, 0.5) : (hard ? vec2(1.1, 0.8) : vec2(0.62, 0.55));
	vec2 q = p / cell;
	float row = floor(q.y);
	q.x += patch_h(vec2(row, 3.7)) * 7.0;
	vec2 big = floor(q * vec2(0.45, 0.34) + vec2(patch_h(vec2(floor(row * 0.34), 9.1)) * 3.0, 0.0));
	float seen = 1.0 - smoothstep(0.35, 1.0, max(fwidth(p.x) / cell.x, fwidth(p.y) / cell.y));
	float tone = ((patch_h(vec2(floor(q.x), row)) - 0.5) * 0.30 + (patch_h(big + 31.0) - 0.5) * 0.20) * seen * (hard ? 0.6 : 1.0);
	return vec3(1.0 + tone) + vec3(0.4, 0.0, -0.5) * tone * tone * 2.0;
}

void vertex() {
	canopy_foot_y = canopy_foot(MODEL_MATRIX);
	// Rain-splash and grime up the first metre and a half of a worn house's walls: the instance's custom data, 0 for
	// every mesh that has none. VERTEX.y is still the prefab's own height here.
	grime = INSTANCE_CUSTOM.x * (1.0 - smoothstep(0.15, 1.6, VERTEX.y));
	float sway = UV.x;
	foliage = sway > 0.0 ? 1.0 : 0.0;
	worked = sway < 0.0 ? 1.0 : 0.0;
	on_face = UV2;
	openness = COLOR.a;
	corner = COLOR.rgb;
	kind = UV.y;
	piece = sway < -0.9 ? 1 : (sway < -0.1 ? 2 : 0);
	piece_at = UV2;
	float said = floor(-sway - 0.5);
	piece_half = vec2(mod(said, 512.0), floor(said / 512.0)) * 0.0625;      // voxels of an eighth of a metre, halved
	if (sway > 0.0 && abs(kind - HANG) < 0.5) {
		// Hanging strands: VoxelVolume weights a swaying voxel by how many swaying voxels stand under it
		// (capped at four), so here the root at the ceiling carries the most weight and the tip the least.
		// Turned over, the root stays fixed and the last few voxels swing. There is no wind underground,
		// only a slow draught: a lazy pendulum, a shiver on top, phased smoothly over about a metre.
		vec3 wp = (MODEL_MATRIX * vec4(UV2.x, 0.0, UV2.y, 1.0)).xyz;
		float w = clamp((sway_hang_root - sway) / (sway_hang_root * 0.75), 0.0, 1.0);
		w *= w;
		float h = 0.5 + 0.25 * sin(wp.x * 1.1 + 0.3) + 0.25 * sin(wp.z * 1.4 + 1.7);
		float swing = sin(TIME * 0.85 + h * 6.283) * 0.020 + sin(TIME * 2.3 + h * 9.0) * 0.004;
		float cross = sin(TIME * 0.6 + h * 4.0 + 1.3) * 0.010;
		VERTEX.x += w * (swing * 0.8 + cross * 0.6);
		VERTEX.z += w * (swing * 0.6 - cross * 0.8);
	} else if (sway > 0.0) {
		// UV2 = the voxel's centre, so all of its faces get the same offset (no tearing).
		vec3 wp = (MODEL_MATRIX * vec4(UV2.x, 0.0, UV2.y, 1.0)).xyz;
		// Wind, done so nothing ever jumps or slides:
		//  - gusts are soft bands rolling across the land with the wind (wind.w = distance travelled),
		//    so waves visibly pass through grass and crowns instead of everything pulsing together;
		//  - a fixed rhythm with a smooth per-place offset; only the size of the motion follows the
		//    wind, so a change in strength never knocks the motion to a new phase;
		//  - the lean saturates (a gale bends things over, it does not shove them sideways);
		//  - UV.x already carries how far up its plant the voxel is (VoxelVolume), so feet stay put;
		//  - everything varies smoothly in space, so neighbouring voxels never part (no open seams).
		float s = max(wind.z, 0.15) * sway_scale;
		vec2 along_dir = wind.xy;
		vec2 side_dir = vec2(-wind.y, wind.x);
		float along = dot(wp.xz, along_dir);
		float side = dot(wp.xz, side_dir);
		float band = sin((along - wind.w) * 0.22 + sin(side * 0.11) * 1.8) * 0.6
				+ sin((along - wind.w * 1.3) * 0.09 + side * 0.05) * 0.4;
		float gust = smoothstep(-0.2, 0.9, band);
		float local = s * (0.5 + 0.9 * gust);
		float lean = 1.0 - exp(-local * 0.8);
		// Rhythm varies smoothly over about a metre, never voxel to voxel: neighbours share hidden
		// faces, so they must move together or seams open between them.
		float h = 0.5 + 0.25 * sin(wp.x * 1.3 + 0.7) + 0.25 * sin(wp.z * 1.7 + 2.1);
		const float f = 2.1;   // one shared rhythm: per-place speeds would drift neighbours apart over time
		float osc = sin(TIME * f + along * 0.5 + h * 6.283);
		float flutter = sin(TIME * f * 3.1 + h * 6.0);
		float amp = local * (0.6 + 0.4 * gust);
		float k = sway;
		float push = k * (lean * 0.045 + amp * 0.010 * osc + amp * 0.004 * flutter);
		VERTEX.xz += along_dir * push + side_dir * k * amp * 0.006 * sin(TIME * f * 1.37 + h * 4.0);
		VERTEX.y -= k * lean * lean * 0.012;                          // bent tips dip a little
	}
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	if (canopy_cut_test(world_pos, FRAGCOORD.xy, CAMERA_POSITION_WORLD, IN_SHADOW_PASS)) {
		discard;
	}
	vec3 alb = corner_shade(COLOR.rgb, corner, 0.45, 2.2) * albedo_gain;
	if (worked > 0.5) {
		alb *= patches(on_face, kind);
	}
	if (grime > 0.001) {
		// Broken up by the voxel, in uneven streaks, so it reads as dirt and not as a gradient.
		vec3 vx = floor(world_pos * 16.0 + 0.01);
		float streak = fract(sin(dot(vx.xz, vec2(12.9898, 78.233))) * 43758.5453);
		alb *= mix(vec3(1.0), vec3(0.60, 0.55, 0.46), clamp(grime * (0.35 + 0.65 * streak), 0.0, 0.8));
	}
	if (foliage > 0.5) {
		alb = mix(alb, dot(alb, vec3(0.3, 0.59, 0.11)) * leaf_hue.rgb, leaf_hue.a);
	}
	float high = 0.0;
	float px = length(fwidth(world_pos)) * 0.7;
	if (piece > 0) {
		vec3 n_p = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
		alb = hand_worked(alb, piece_at, piece_half, piece == 2, abs(kind - 3.0) < 0.5, n_p.y, px, world_pos, high);
	}
	// The height of it as light sees it: its slope on the screen, laid back on the face.
	vec2 rises = vec2(dFdx(high), dFdy(high));
	vec3 dx = dFdx(VERTEX);
	vec3 dy = dFdy(VERTEX);
	if (piece > 0) {
		vec3 r1 = cross(dy, NORMAL);
		vec3 r2 = cross(NORMAL, dx);
		float det = dot(dx, r1);
		NORMAL = normalize(max(abs(det), 1e-9) * NORMAL - sign(det) * (rises.x * r1 + rises.y * r2) * 0.8);
	}
	float rough = 0.92;
	float spec = 0.25;
	if (conditions > 0.5 && (worked < 0.5 || openness > 0.5)) {      // no rain comes into a worked room
		vec3 n_w = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
		vec3 g = (world_pos + n_w * 0.3 - grid_origin) / grid_extent;
		float w = texture(wetness_grid, g).r;
		vec3 r = WET[clamp(int(kind + 0.5), 0, 10)];
		float damp = smoothstep(0.03, 0.6, w);        // colour changes as soon as it is damp
		float film = smoothstep(0.55, 0.95, w);       // sheen only once a water film sits on it
		alb *= mix(1.0, r.x, damp);
		alb = max(mix(vec3(dot(alb, vec3(0.3, 0.59, 0.11))), alb, 1.0 + r.y * damp), vec3(0.0));
		rough = mix(rough, 0.55, r.z * film);
		spec = mix(spec, 0.42, r.z * film);
	}
	if (snowy && openness > 0.45) {
		vec3 n_s = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
		// A thatch's steps are finer than its snow: their fronts are covered with their treads.
		// Hedges and bushes carry it on the leaves that lie flat.
		float holds = foliage > 0.5 ? 0.9 * smoothstep(0.3, 0.6, abs(n_s.y)) : n_s.y > 0.5 ? 1.0 : (abs(kind - 7.0) < 0.5 && abs(n_s.y) < 0.5 ? 0.85 : 0.0);
		// So are a turf mound's: a grave, a sod roof, a bank of moss or earth. Its steep foot sees half the sky and stays bare.
		if (abs(n_s.y) < 0.5 && ((kind > 5.5 && kind < 6.5) || (kind > 8.5 && kind < 10.5))) {
			holds = max(holds, 0.9 * smoothstep(0.55, 0.75, openness));
		}
		if (abs(openness - 0.902) < 0.004) {
			holds = 0.0;               // a room's floor and shelves, what stands under an awning or a gate (VoxelVolume.mark_cover)
		}
		if (holds > 0.0) {
			vec3 vx = floor(world_pos * 16.0 + 0.01) / 16.0;
			float lies = look_snow_roof(world_pos, 0.35) * holds * smoothstep(0.45, 0.65, openness);
			lies *= step(0.12, lk_n(vx.xz * 3.0 + vx.y) * 0.8 + 0.2 * lk_h(vx.xz + vx.y));        // here and there it has slid off
			alb = mix(alb, vec3(0.80, 0.85, 0.92) * albedo_gain * (0.94 + 0.06 * lk_h(vx.xz + vx.y)), lies);
			rough = mix(rough, 0.9, lies);
		}
	}
	if (abs(kind - SEEP) < 0.5) {
		// Water seeping down the stone: always dark and damp; a thin slick creeps downward in uneven
		// pulses (each voxel column has its own pace), catching lamplight as it passes.
		vec2 col = floor(world_pos.xz * 16.0 + 0.5);
		float n = fract(sin(dot(col, vec2(12.9898, 78.233))) * 43758.5453);
		float f = fract(world_pos.y * 1.4 + TIME * (0.16 + 0.08 * n) + n);
		float slick = smoothstep(0.0, 0.08, f) * smoothstep(0.42, 0.1, f);
		alb *= mix(0.6, 0.48, slick);
		rough = mix(0.6, 0.28, slick);
		spec = mix(0.32, 0.5, slick);
	}
	if (abs(kind - WATER) < 0.5) {
		vec3 n_v = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
		vec3 eye = (INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz;
		float pale = smoothstep(0.30, 0.62, dot(COLOR.rgb, vec3(0.3, 0.59, 0.11)));      // a group's white is its foam
		vec3 lean = n_v;
		float froth;
		if (n_v.y > 0.5) {
			vec2 q = world_pos.xz;
			// From afar it is a still, bright sheet: none of its unrest is worked out where it could not be told.
			float close = 1.0 - smoothstep(22.0, 34.0, length(VERTEX));
			vec2 tilt = vec2(0.0);
			if (close > 0.0 && built_water.y < 0.6) {
				tilt = (bw_unrest(q, 0.020) + bw_touched(q) * 0.30) * close;
			}
			lean = normalize(vec3(-tilt.x, 1.0, -tilt.y));
			// It is as deep as the eye makes it: light and dark drift on a bed a hand under the surface.
			vec2 bed = q - eye.xz / max(eye.y, 0.25) * 0.11 + tilt * 0.5;
			alb *= close > 0.0 ? mix(0.80, (0.62 + 0.30 * bw_n(bed * 7.0)) * (1.0 + 0.55 * bw_caustic(bed)), close) : 0.80;
			froth = pale * smoothstep(0.38, 0.62, bw_n(q * 17.0 + vec2(TIME * 0.9, -TIME * 0.7)) * 0.6 + bw_n(q * 37.0 - TIME * 1.3) * 0.4);
		} else {
			// A standing face of it falls: streams that slide down, white threads among them.
			float across = world_pos.x * n_v.z - world_pos.z * n_v.x;
			float run = world_pos.y * 2.2 + TIME * 3.4 * (1.0 - step(0.6, built_water.y));
			float st = bw_n(vec2(across * 13.0, run)) * 0.6 + bw_n(vec2(across * 29.0, run * 2.3)) * 0.4;
			froth = smoothstep(0.62 - 0.30 * pale, 0.80 - 0.25 * pale, st);
			alb *= 0.75 + 0.45 * st;
		}
		float ndv = clamp(dot(lean, eye), 0.0, 1.0);
		float fres = 0.02 + 0.98 * pow(1.0 - ndv, 4.5);
		vec3 rd = reflect(-eye, lean);
		vec3 sky = mix(sky_horizon, sky_zenith, sqrt(clamp(rd.y, 0.0, 1.0)));
		float open_sky = smoothstep(0.1, 0.7, COLOR.a);
		vec2 ice = bw_ice(world_pos.xz + world_pos.y, 0.12, built_water.y) * open_sky;
		alb = mix(alb, vec3(0.80, 0.88, 0.90) * albedo_gain, froth * 0.85);
		alb = mix(alb, mix(vec3(0.60, 0.72, 0.79), vec3(0.24, 0.36, 0.42), ice.y * 0.6) * albedo_gain, ice.x * 0.85);
		EMISSION = sky * fres * 0.42 * open_sky * (1.0 - froth) * (1.0 - 0.8 * ice.x);
		rough = mix(mix(0.12, 0.8, froth), 0.38, ice.x);
		spec = mix(0.5, 0.2, froth) * (1.0 - 0.4 * ice.x);
		NORMAL = normalize((VIEW_MATRIX * vec4(lean, 0.0)).xyz);
	}
	ALBEDO = alb;
	ROUGHNESS = rough;
	SPECULAR = spec;
	v_spec = spec;
	v_rough = rough;
	if (worked > 0.5 && openness <= 0.5) {
		float up = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y;      // less from the floor, where the sun's own patches lie
		EMISSION = alb * room_day * mix(0.55, 1.0, openness * 2.0) * (up > 0.7 ? 0.55 : 1.0);
	}
	// Enclosed places (forest floor, under eaves and docks) get less sky fill; sunlight is untouched.
	AO = mix(1.0, mix(sky_floor, 1.0, smoothstep(0.0, 0.8, COLOR.a)), sky_occlusion);
	AO_LIGHT_AFFECT = 0.0;
}

void light() {
	float shade = 1.0;
	if (LIGHT_IS_DIRECTIONAL) {
		shade = cloud_shadow(world_pos, normalize((INV_VIEW_MATRIX * vec4(LIGHT, 0.0)).xyz));
		if (worked > 0.5 && openness <= 0.5) {
			shade *= 1.0 + 1.6 * clamp(room_day.r, 0.0, 1.0);     // an eye used to the room sees the sun on its floor so
		}
	}
	float ndl = clamp(dot(NORMAL, LIGHT), 0.0, 1.0);
	if (foliage > 0.5 && translucency > 0.0) {
		// Sun behind the leaf, viewer in front: light scatters through it. Only outer leaves (open to the
		// sky) carry it, and sunlit ones most, so canopy rims glow and the inside of the crown stays dark.
		float back = pow(clamp(dot(VIEW, -LIGHT), 0.0, 1.0), 3.0);
		float wrap = clamp(dot(-NORMAL, LIGHT) * 0.5 + 0.5, 0.0, 1.0);
		float through = back * wrap * smoothstep(0.25, 0.9, openness);
		vec3 glow = LIGHT_COLOR * shade * translucency * vec3(1.0, 1.08, 0.6) * 0.9 / PI;
		if (LIGHT_IS_DIRECTIONAL) {
			glow *= through * mix(0.35, 1.0, ATTENUATION);   // the sun: as it always was
		} else {
			// A lamp or a torch behind a tuft: its light falls off with distance like any other (ATTENUATION carries
			// the falloff for omni and spot lights), at half strength, and never more than a tint: without this a
			// watchman's lantern 7 m off blew the grass between him and the eye to flat yellow.
			glow *= through * ATTENUATION * 0.5;
			float peak = max(glow.r, max(glow.g, glow.b));
			glow *= peak > 0.06 ? 0.06 / peak : 1.0;
		}
		DIFFUSE_LIGHT += glow;
	}
	DIFFUSE_LIGHT += ndl * ATTENUATION * LIGHT_COLOR / PI * shade;
	vec3 h = normalize(VIEW + LIGHT);
	float spec = pow(clamp(dot(NORMAL, h), 0.0, 1.0), mix(8.0, 64.0, 1.0 - v_rough)) * v_spec * 0.35;
	SPECULAR_LIGHT += spec * ndl * ATTENUATION * LIGHT_COLOR / PI * shade;
}
