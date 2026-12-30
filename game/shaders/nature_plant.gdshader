shader_type spatial;
// The small plants of the ground (world/nature/plant_meshes.gd): one material for every kind, drawn as MultiMeshes by
// world/nature/ground_carpet.gd.
//  - INSTANCE_CUSTOM.rgb = the turf's colour under the plant (linear), .a = the plant's own number 0..1;
//  - COLOR.a says how far the plant takes the turf's colour, so grass always belongs to the ground it stands on;
//  - UV.x = how far wind and passing bodies move the vertex, UV.y = kind (0 leaf, 1 petal, 2 night glow, 3 lies flat);
//  - `reach`: a plant grows in between x and y metres and dies away between z and w; each plant ends at its own
//    distance, so a sward thins out into the turf's colour and nothing ever pops;
//  - a plant right before the lens sinks into the ground (`clear_lens`), save round a player's own feet (`players`), or a
//    lens low behind him would look through one blade;
//  - `pushers`: bodies near the lens (people, horses, beasts); plants lean away from them and lie down under them.
render_mode cull_disabled, diffuse_lambert, specular_schlick_ggx;

#include "res://shaders/include/clouds.gdshaderinc"
#include "res://shaders/include/region_look.gdshaderinc"
#include "res://shaders/include/ground_pool.gdshaderinc"

global uniform float sky_night;

const float TINT_UNPACK = 2.5;
const int PUSHERS = 16;
const float SNOW_DEEP = 0.15;

uniform float albedo_gain = 0.5;
uniform float wind_gain = 1.0;
uniform bool snowy = false;                  // snow lies somewhere about (RegionBiomeLook.dress_plants)
uniform vec2 year = vec2(0.0);               // the season (GroundCarpet.year_of): x 0..1 through autumn, from 1 on winter
uniform vec4 pushers[16];                    // xyz a body's feet, w its reach (m; 0 = empty row)
uniform int pusher_count = 0;
uniform vec4 players[4];                     // the players' heads, w 1 when the row is used (GroundCarpet)
uniform vec2 clear_lens = vec2(0.7, 1.5);    // metres from the lens to a plant (up to 0.8 m of its height): none inside x, all beyond y
instance uniform vec4 reach = vec4(0.0, 0.0, 50.0, 70.0);
instance uniform float wades = 0.0;          // 1: a plant of wet feet (ground_plants.json `wade`); only such stand in the pools of a wet land's hollows

varying float v_kind;
varying float v_up;
varying vec3 v_world;
varying vec3 v_n;

void vertex() {
	vec3 org = MODEL_MATRIX[3].xyz;
	float rnd = INSTANCE_CUSTOM.a;
	float dist = distance(org, CAMERA_POSITION_WORLD);
	// Its own last distance: most plants end early, a few carry on to the edge. The survivors stand broader, so the
	// sward keeps its cover while it thins.
	float last = mix(reach.w, reach.z, rnd);
	float s = 1.0 - smoothstep(last * 0.82, last, dist);
	if (reach.y > 0.0) {
		s *= smoothstep(reach.x, reach.y, dist + (rnd - 0.5) * 3.0);
	}
	vec3 to_lens = org - CAMERA_POSITION_WORLD;
	to_lens.y = max(-to_lens.y - 0.8, max(to_lens.y, 0.0));
	float gone = 1.0 - smoothstep(clear_lens.x, clear_lens.y, length(to_lens));
	if (gone > 0.0) {
		for (int i = 0; i < 4; i++) {
			if (players[i].w > 0.5) {
				gone *= smoothstep(0.5, 0.9, distance(org.xz, players[i].xz));
			}
		}
		s *= 1.0 - gone;
	}
	if (UV.y > 0.5 && UV.y < 1.5) {
		// Petals fall one plant after the other in the last of autumn, and winter has none.
		s *= 1.0 - smoothstep(0.60 + 0.30 * rnd, 0.68 + 0.30 * rnd, year.x);
	}
	if (region_look && wades < 0.5 && s > 0.0) {
		float damp = 0.0;
		float frost = 0.0;
		look_skin(org, damp, frost);
		if (damp >= 0.3) {
			if (snowy) {
				damp *= 1.0 - look_snow(org) * (1.0 - frost);         // as the ground does: snow covers an unfrozen hollow
			}
			s *= damp >= 0.3 ? 1.0 - smoothstep(POOL_AT + 0.005, POOL_AT + 0.025, pool_low(org.xz, damp, 0.0, 0.0)) : 1.0;
		}
	}
	float broad = 1.0 + 0.55 * smoothstep(reach.z * 0.5, reach.w, dist);
	vec3 p = VERTEX * s * vec3(broad, 1.0, broad);
	float bend = UV.x * s;
	vec3 wp = (MODEL_MATRIX * vec4(p, 1.0)).xyz;
	if (bend > 0.0) {
		// The voxel shader's wind: soft gust bands rolling over the land, a steady rhythm, a saturating lean.
		float str = max(wind.z, 0.15) * wind_gain;
		vec2 a_dir = wind.xy;
		vec2 s_dir = vec2(-wind.y, wind.x);
		float along = dot(org.xz, a_dir);
		float side = dot(org.xz, s_dir);
		float band = sin((along - wind.w) * 0.22 + sin(side * 0.11) * 1.8) * 0.6 + sin((along - wind.w * 1.3) * 0.09 + side * 0.05) * 0.4;
		float gust = smoothstep(-0.2, 0.9, band);
		float local = str * (0.45 + 0.95 * gust);
		float lean = 1.0 - exp(-local * 0.8);
		float ph = rnd * 6.283;
		float osc = sin(TIME * (1.9 + rnd * 0.5) + along * 0.5 + ph);
		float flut = sin(TIME * 6.3 + ph * 2.0 + wp.x * 3.0);
		vec2 off = a_dir * (lean * 0.30 + local * (0.075 * osc + 0.016 * flut)) + s_dir * local * 0.05 * sin(TIME * 2.6 + ph);
		wp.xz += off * bend;
		wp.y -= dot(off, off) * bend * 0.8;
		if (dist < 40.0) {
			for (int i = 0; i < min(pusher_count, PUSHERS); i++) {
				vec3 d = org - pushers[i].xyz;
				float rad = pushers[i].w;
				float len = length(d.xz);
				if (len < rad && abs(d.y) < 1.6) {
					float f = 1.0 - smoothstep(rad * 0.25, rad, len);
					vec2 away = len > 0.02 ? d.xz / len : vec2(1.0, 0.0);
					wp.xz += away * f * min(bend * 1.5, 0.55);
					wp.y -= (wp.y - org.y) * f * 0.62;
				}
			}
		}
	}
	float laden = 0.0;
	if (snowy && region_look) {
		// A flower bows under the first snow and whitens, and soon it is under it; its dry stalk still stands.
		if (UV.y > 0.5 && UV.y < 2.5) {
			float much = look_snow_much(org, 0.0) + (rnd - 0.5) * 0.10;
			laden = smoothstep(0.20, 0.36, much);
			wp.y = mix(wp.y, mix(org.y, wp.y, 0.72), laden);
			wp.y = mix(wp.y, org.y - 0.25, smoothstep(0.40, 0.52, much));
		}
		// The snow is as deep as a hand: clover and what else lies flat goes under it, and only what stands higher is still seen.
		// Low fronds are weighed down as well: arched a hand over the ground, they lay on the white like cut leaves.
		wp.y -= SNOW_DEEP * (2.0 - smoothstep(0.24, 0.50, p.y)) * look_snow(org) * smoothstep(0.30, 0.95, look_snow_much(org, 0.0));
	}
	VERTEX = (inverse(MODEL_MATRIX) * vec4(wp, 1.0)).xyz;
	v_world = wp;
	v_kind = UV.y;
	v_up = clamp(p.y / 0.4, 0.0, 1.0);
	vec3 tint = INSTANCE_CUSTOM.rgb;
	vec3 own = COLOR.rgb;
	if (UV.y > 0.5 && UV.y < 1.5) {
		own *= 0.86 + 0.28 * rnd;                  // no two blooms quite the same
		own = mix(own, own.gbr, 0.06 * (rnd - 0.5));
		own = mix(own, vec3(0.80, 0.84, 0.90), laden * 0.72);
	} else {
		own *= 0.82 + 0.36 * rnd;
	}
	COLOR.rgb = mix(own, tint * COLOR.rgb * TINT_UNPACK * (0.90 + 0.20 * rnd), COLOR.a);
	v_n = normalize(mat3(VIEW_MATRIX) * mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	NORMAL = normalize(v_n);                       // a blade is lit alike from both its sides
	ALBEDO = COLOR.rgb * albedo_gain;
	ROUGHNESS = 0.9;
	SPECULAR = 0.2;
	AO = v_kind > 2.5 ? 0.9 : mix(0.42, 1.0, v_up);
	AO_LIGHT_AFFECT = 0.35;
	if (v_kind > 1.5 && v_kind < 2.5) {
		EMISSION = COLOR.rgb * (0.10 + 1.5 * sky_night);
	}
}

void light() {
	float shade = 1.0;
	if (LIGHT_IS_DIRECTIONAL) {
		shade = cloud_shadow(v_world, normalize((INV_VIEW_MATRIX * vec4(LIGHT, 0.0)).xyz));
	}
	float ndl = clamp(dot(NORMAL, LIGHT), 0.0, 1.0);
	// Leaves and petals are thin: a low sun behind them shines through.
	float back = pow(clamp(dot(VIEW, -LIGHT), 0.0, 1.0), 3.0);
	float thin = v_kind > 2.5 ? 0.0 : (v_kind > 0.5 ? 1.2 : 0.8);
	vec3 glow = LIGHT_COLOR * shade * ATTENUATION * back * thin * v_up * vec3(1.0, 1.05, 0.65) * 0.7 / PI;
	if (!LIGHT_IS_DIRECTIONAL) {
		glow *= 0.4;
		float peak = max(glow.r, max(glow.g, glow.b));
		glow *= peak > 0.06 ? 0.06 / peak : 1.0;
	}
	DIFFUSE_LIGHT += glow + ndl * ATTENUATION * LIGHT_COLOR / PI * shade;
}
