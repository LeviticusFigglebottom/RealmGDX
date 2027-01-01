shader_type sky;
// Realm sky: painted gradient with sunset glow, sun and moon discs, stars, and voxel clouds traced
// cell by cell through the shared cloud lattice (lit faces, self-shadowing, aerial fade).
render_mode use_quarter_res_pass;

#include "res://shaders/include/clouds.gdshaderinc"

uniform vec3 zenith_color : source_color = vec3(0.34, 0.55, 0.85);
uniform vec3 horizon_color : source_color = vec3(0.75, 0.85, 0.93);
uniform vec3 ground_color : source_color = vec3(0.55, 0.6, 0.62);   // haze under the horizon
uniform vec3 glow_color : source_color = vec3(1.0, 0.62, 0.32);     // sunset band around the sun
uniform float glow_strength = 0.0;
uniform vec3 sun_color : source_color = vec3(1.0, 0.95, 0.85);
uniform float sun_energy = 1.0;                                     // drives cloud lighting too
uniform vec3 cloud_lit : source_color = vec3(1.0, 0.98, 0.95);
uniform vec3 cloud_shade : source_color = vec3(0.58, 0.64, 0.74);
uniform float night = 0.0;
uniform vec3 moon_dir = vec3(-0.4, 0.6, -0.5);
uniform bool quarter_res_clouds = true;   // trace clouds at 1/4 resolution (1/16 the pixels)

uniform float cirrus = 0.6;          // high wispy layer, 0 = none (thinned by the weather)
uniform float day_glow = 1.0;        // the sun's aureole by day

vec3 gradient(vec3 d, vec3 sun) {
	float up = max(d.y, 0.0);
	// Deep overhead, paler toward the horizon, a thin bright haze line right at it; the sky away
	// from the sun is a touch deeper than the sky beside it.
	vec3 col = mix(horizon_color, zenith_color, pow(up, 0.42));
	float away = 0.5 - 0.5 * dot(d, sun);
	col = mix(col, zenith_color * 0.9, up * away * 0.25 * (1.0 - night));
	col = mix(col, horizon_color * 1.07 + vec3(0.02), exp(-up * 22.0) * 0.6 * (1.0 - night));
	float sd0 = max(dot(d, sun), 0.0);
	col += sun_color * sun_energy * day_glow * (pow(sd0, 7.0) * 0.06 + pow(sd0, 60.0) * 0.22) * (1.0 - night);
	float toward = max(dot(normalize(vec3(d.x, 0.0, d.z)), normalize(vec3(sun.x, 0.0, sun.z))), 0.0);
	float band = exp(-up * 6.0) * pow(toward, 3.0);
	col = mix(col, glow_color, clamp(band * glow_strength, 0.0, 1.0));
	col += glow_color * pow(max(dot(d, sun), 0.0), 12.0) * 0.35 * (0.3 + glow_strength);
	if (d.y < 0.0) {
		col = mix(col, ground_color, smoothstep(0.0, -0.45, d.y));
	}
	return col;
}

// ---------- night sky ----------
// Painterly and pixel-crisp to match the voxels: square star points, a pixel-art moon.

uniform float aurora = 0.0;                                         // 0 none .. 1 strong (night * activity)
uniform vec3 aurora_low : source_color = vec3(0.25, 1.0, 0.55);     // curtain base
uniform vec3 aurora_high : source_color = vec3(0.65, 0.25, 1.0);    // curtain tops
uniform float star_turn = 0.0;                                      // sky rotation over the night (radians)
uniform float moon_phase = 0.38;                                    // 0 new .. 0.5 full .. 1 new
uniform vec3 airglow : source_color = vec3(0.06, 0.16, 0.12);
uniform float flash = 0.0;                                          // lightning: 0 .. ~1.5 at the peak
uniform vec3 flash_dir = vec3(0.0, 1.0, 0.0);                       // toward the flash, from the eye
uniform vec3 flash_color : source_color = vec3(0.78, 0.84, 1.0);

const vec3 POLE = vec3(0.0, 0.743, 0.669);         // celestial pole (~48 deg latitude, north = -z... art, not astronomy)
const vec3 GALAXY = vec3(0.42, 0.33, -0.845);      // normal of the Milky Way's plane

vec3 rotate_about(vec3 v, vec3 k, float a) {
	return v * cos(a) + cross(k, v) * sin(a) + k * dot(k, v) * (1.0 - cos(a));
}

float galaxy_band(vec3 ds) {
	float b = dot(ds, normalize(GALAXY));
	return exp(-b * b * 16.0);
}

vec3 milky_way(vec3 ds) {
	float b = dot(ds, normalize(GALAXY));
	float band = exp(-b * b * 16.0);
	float core = exp(-b * b * 70.0);
	float clump = cl_noise(ds * 7.0) * 0.6 + cl_noise(ds * 17.0 + 3.1) * 0.4;
	float lanes = smoothstep(0.42, 0.68, cl_noise(ds * 11.0 + 9.0)) * core;   // dark dust lanes along the core
	float glow = band * (0.35 + 0.9 * clump) * (1.0 - lanes * 0.85);
	vec3 col = mix(vec3(0.42, 0.5, 0.95), vec3(1.0, 0.82, 0.62), core * clump);
	return col * glow * 0.11;
}

// One layer of square, pixel-crisp stars on a cell grid of the sky sphere.
vec3 star_layer(vec3 ds, float cells, float keep, float bright, float horizon_tw) {
	vec3 p = ds * cells;
	ivec3 c = ivec3(floor(p));
	float h = cl_hash(c);
	if (h < keep) {
		return vec3(0.0);
	}
	float h2 = cl_hash(c + ivec3(17, 5, 31));
	vec3 o = fract(p) - 0.5 - (vec3(cl_hash(c + 3), cl_hash(c + 7), cl_hash(c + 11)) - 0.5) * 0.5;
	float sq = max(abs(o.x), max(abs(o.y), abs(o.z)));             // square point, like a pixel
	float size = mix(0.14, 0.3, (h - keep) / (1.0 - keep));
	// Colour temperature: most blue-white, some warm, a few deep orange.
	vec3 tint = h2 < 0.6 ? vec3(0.8, 0.88, 1.0) : (h2 < 0.88 ? vec3(1.0, 0.94, 0.82) : vec3(1.0, 0.7, 0.45));
	float tw = 1.0 - horizon_tw * (0.5 + 0.5 * sin(TIME * (2.0 + h2 * 9.0) + h * 80.0));
	return tint * smoothstep(size, size * 0.6, sq) * tw * bright * mix(0.5, 1.4, (h - keep) / (1.0 - keep));
}

vec3 shooting_star(vec3 d) {
	float slot = floor(TIME / 9.0);
	float u = fract(TIME / 9.0) * 9.0 / 0.9;                       // streak lasts 0.9 s per 9 s slot
	ivec3 sc = ivec3(int(slot), 7, 19);
	if (cl_hash(sc) < 0.55 || u > 1.0) {
		return vec3(0.0);
	}
	float az = cl_hash(sc + 1) * 6.2832;
	float el = 0.35 + cl_hash(sc + 2) * 0.6;
	vec3 s0 = vec3(cos(az) * cos(el), sin(el), sin(az) * cos(el));
	vec3 v = normalize(cross(s0, vec3(cl_hash(sc + 3) - 0.5, 0.2, cl_hash(sc + 4) - 0.5)));
	vec3 head = normalize(s0 + v * u * 0.4);
	vec3 tail = normalize(s0 + v * max(u - 0.25, 0.0) * 0.4);
	vec3 ab = head - tail;
	float k = clamp(dot(d - tail, ab) / max(dot(ab, ab), 1e-6), 0.0, 1.0);
	float dist = length(d - (tail + ab * k));
	return vec3(0.9, 0.95, 1.0) * exp(-dist * dist * 4e6) * k * k * sin(u * 3.1416) * 3.0;
}

vec3 night_sky(vec3 d) {
	if (night <= 0.0 || d.y < -0.3) {
		return vec3(0.0);
	}
	vec3 ds = rotate_about(d, POLE, star_turn);
	float lift = smoothstep(-0.02, 0.18, d.y);                     // stars fade into the horizon haze
	float horizon_tw = mix(0.15, 0.7, 1.0 - smoothstep(0.0, 0.5, d.y));
	float band = galaxy_band(ds);
	vec3 col = milky_way(ds);
	col += star_layer(ds, 150.0, 0.9972, 2.6, horizon_tw);
	col += star_layer(ds, 380.0, 0.986 - band * 0.03, 0.55, horizon_tw * 0.5);   // dense dust, thicker in the galaxy
	col += shooting_star(d);
	col *= lift;
	col += airglow * exp(-abs(d.y) * 12.0) * smoothstep(-0.3, 0.0, d.y);   // faint green-teal airglow, fading softly past the horizon
	return col * night;
}

// Aurora curtains: a stack of thin layers above the viewer, each sampling the same waving curtain
// lines, so the curtains have height, sharp green bases, violet tops and vertical rays.
vec3 aurora_light(vec3 d) {
	if (aurora <= 0.001 || d.y < 0.02) {
		return vec3(0.0);
	}
	vec3 acc = vec3(0.0);
	for (int i = 0; i < 22; i++) {
		float hf = float(i) / 21.0;
		float t = (1.0 + hf * 1.4) / d.y;
		vec2 p = d.xz * t;
		float w = p.x * 0.16 + TIME * 0.015;
		float curve = p.y * 0.3 + 1.4 * sin(w) + 0.7 * sin(w * 2.3 + 1.7) + (cl_noise(vec3(p * 0.12, TIME * 0.04)) - 0.5) * 2.2;
		float c1 = curve - 2.2, c2 = curve + 1.4;
		float lines = exp(-c1 * c1 * 5.0) + 0.7 * exp(-c2 * c2 * 3.0);
		float rays = 0.35 + 0.65 * cl_noise(vec3(p.x * 2.2 + curve * 1.5 + TIME * 0.25, 0.0, 0.0));
		float prof = smoothstep(0.0, 0.06, hf) * exp(-hf * 2.6);
		vec3 tint = mix(aurora_low, aurora_high, smoothstep(0.15, 0.85, hf));
		acc += tint * lines * rays * prof * exp(-t * 0.04);
	}
	return acc * aurora * 0.16 * smoothstep(0.02, 0.2, d.y);
}

// Pixel-art moon: a disc on a 22-pixel grid with craters, maria, a phase terminator and earthshine.
vec4 moon(vec3 d, vec3 md) {   // rgb, a = 1 on the disc (hides stars behind it)
	vec3 t1 = normalize(cross(md, vec3(0.0, 1.0, 0.0)));
	vec3 t2 = cross(t1, md);
	float r = 0.032;
	vec2 l = vec2(dot(d, t1), dot(d, t2)) / r;
	float halo = pow(max(dot(d, md), 0.0), 900.0) * 0.5 + pow(max(dot(d, md), 0.0), 60.0) * 0.06;
	vec3 col = vec3(0.55, 0.62, 0.85) * halo;
	float disc = 0.0;
	if (dot(d, md) > 0.0 && dot(l, l) < 1.2) {
		vec2 q = (floor(l * 11.0) + 0.5) / 11.0;
		if (dot(q, q) < 1.0) {
			vec3 n = vec3(q, sqrt(1.0 - dot(q, q)));
			float ph = moon_phase * 6.2832;
			float lit = smoothstep(-0.05, 0.12, dot(n, vec3(sin(ph), 0.0, -cos(ph))));
			float maria = smoothstep(0.45, 0.62, cl_noise(vec3(q * 2.4, 3.0)));
			float crater = smoothstep(0.62, 0.75, cl_noise(vec3(q * 6.0, 9.0)));
			float albedo = 1.0 - maria * 0.32 - crater * 0.18;
			float limb = mix(0.75, 1.0, n.z);
			col = vec3(0.95, 0.94, 0.88) * albedo * limb * mix(0.05, 1.7, lit);
			disc = 1.0;
		}
	}
	return vec4(col, disc);
}

// The sun: a clean, round, soft-edged disc, a touch cooler at the rim than the core, with a tight
// glow around it. HDR, so the bloom carries it.
vec3 sun_disc(vec3 d, vec3 sun) {
	float sd = max(dot(d, sun), 0.0);
	float ang = acos(min(sd, 1.0));
	float r = 0.022;
	float disc = 1.0 - smoothstep(r * 0.82, r, ang);
	float core = 1.0 - smoothstep(0.0, r, ang);
	vec3 col = mix(sun_color, vec3(1.0, 0.98, 0.94), core * 0.6) * sun_energy * disc * mix(9.0, 16.0, core);
	col += sun_color * sun_energy * (pow(sd, 2500.0) * 1.2 + pow(sd, 400.0) * 0.25);
	return col;
}

// Cirrus: a faint, high, streaked layer far above the voxel clouds, drawn on pixel steps so it
// matches them; streaks run with the wind and drift slowly. Day only, gone under a thick sky.
vec3 cirrus_layer(vec3 d, vec3 sun, vec3 col) {
	if (d.y <= 0.02 || cirrus <= 0.0) {
		return col;
	}
	vec2 uv = d.xz / d.y * 0.6 + cloud_offset * 0.00025;
	vec2 w = normalize(wind.xy + vec2(0.0001));
	vec2 st = vec2(dot(uv, w), dot(uv, vec2(-w.y, w.x)));
	st = floor(st * vec2(64.0, 190.0)) / vec2(64.0, 190.0);    // pixel steps, finer across the streaks
	float n = cl_noise(vec3(st.x * 1.6, st.y * 10.0, 4.0)) * 0.6 + cl_noise(vec3(st.x * 4.0, st.y * 24.0, 9.0)) * 0.4;
	float patch = smoothstep(0.42, 0.75, cl_noise(vec3(st * vec2(2.2, 3.0), 1.0)));  // short broken wisps
	float body = floor(smoothstep(0.5, 0.85, n) * patch * 4.0) / 4.0;   // feathered in a few pixel steps
	float a = body * smoothstep(0.05, 0.3, d.y) * cirrus * (1.0 - night);
	vec3 c = mix(cloud_lit, sun_color, 0.35) * max(sun_energy, 0.1) * (0.85 + 0.6 * pow(max(dot(d, sun), 0.0), 8.0));
	return mix(col, c, a * 0.3);
}

// Fine voxel DDA from lattice-local point p for up to n cells. Returns distance along rd to the
// first filled voxel (or -1) and that voxel's entry-face normal.
float cl_dda(vec3 p, vec3 rd, int n, out vec3 nrm) {
	float cs = cloud_layer.z;
	vec3 g = p / cs;
	ivec3 cell = ivec3(floor(g));
	ivec3 stp = ivec3(sign(rd));
	vec3 ard = max(abs(rd), vec3(1e-5));
	vec3 rds = mix(rd, vec3(1.0), equal(stp, ivec3(0)));
	vec3 tmax = mix((vec3(cell) + max(vec3(stp), 0.0) - g) / rds, vec3(1e9), equal(stp, ivec3(0)));
	vec3 tdel = 1.0 / ard;
	nrm = vec3(0.0, -sign(rd.y), 0.0);
	float t = 0.0;
	for (int i = 0; i < n; i++) {
		if (cl_density((vec3(cell) + 0.5) * cs) > 0.0) {
			return t * cs;
		}
		if (tmax.x < tmax.y && tmax.x < tmax.z) {
			cell.x += stp.x; t = tmax.x; tmax.x += tdel.x; nrm = vec3(-float(stp.x), 0.0, 0.0);
		} else if (tmax.y < tmax.z) {
			cell.y += stp.y; t = tmax.y; tmax.y += tdel.y; nrm = vec3(0.0, -float(stp.y), 0.0);
		} else {
			cell.z += stp.z; t = tmax.z; tmax.z += tdel.z; nrm = vec3(0.0, 0.0, -float(stp.z));
		}
	}
	return -1.0;
}

// Clouds along a ray: big steps through empty sky (cheap 2D patch test first), a fine voxel walk
// near cloud surfaces, then soft volumetric lighting (light marched through the density toward the sun).
vec4 clouds(vec3 ro, vec3 rd, vec3 sun, vec3 sky_here) {
	float base = cloud_layer.x, top = cloud_layer.y, cs = cloud_layer.z;
	if (abs(rd.y) < 1e-4) {
		return vec4(0.0);
	}
	float t0 = (base - ro.y) / rd.y, t1 = (top - ro.y) / rd.y;
	float tn = max(min(t0, t1), 0.0), tf = min(max(t0, t1), 4000.0);
	if (tf <= tn) {
		return vec4(0.0);
	}
	vec3 lo = cl_local(ro);
	float thr = cl_threshold() + 0.2;
	float t = tn;
	for (int i = 0; i < 110 && t < tf; i++) {
		vec3 p = lo + rd * t;
		float pt = cl_patch(p.xz);
		if (pt + 0.42 < thr) {                       // no cloud can stand here: skip ahead
			t += max(6.0, (thr - pt - 0.42) * 160.0);
			continue;
		}
		float d = cl_density(p);
		if (d > -0.05) {
			vec3 nrm;
			float hit = cl_dda(p, rd, 48, nrm);
			if (hit >= 0.0) {
				vec3 hp = p + rd * hit;
				// Light through the volume toward the sun, plus height and depth for ambient.
				float acc = 0.0;
				float dl = 1.5;
				for (int k = 0; k < 5; k++) {
					acc += max(cl_density(hp + sun * dl), 0.0) * dl;
					dl *= 2.0;
				}
				float trans = exp(-acc * 0.35);
				float hy = clamp(hp.y / (top - base), 0.0, 1.0);
				float face = 0.85 + 0.15 * clamp(dot(nrm, sun) * 0.5 + 0.5, 0.0, 1.0);
				float amb = mix(0.35, 0.75, hy) * (0.9 + 0.1 * nrm.y);
				vec3 c = cloud_shade * amb + cloud_lit * sun_color * trans * face * 0.95;
				c *= mix(vec3(0.9, 0.94, 1.03), vec3(1.03, 1.0, 0.95), hy);     // cool flat bases, warm tops
				c *= max(sun_energy, 0.1);
				// Silver linings: looking toward the sun, thin cloud (little in the way of the light) glows
				// and thick middles stay dark, so the edges, which are thinnest, light up.
				c += sun_color * max(sun_energy, 0.0) * pow(max(dot(rd, sun), 0.0), 8.0) * trans * trans * 1.1 * (1.0 - night);
				// A low sun behind a cloud: its thin parts let the light through, its rims burn, and the sky it stands in lies on it.
				// Dark grey from edge to edge, as it was, it read as soot.
				float low_sun = (1.0 - smoothstep(0.16, 0.42, sun.y)) * smoothstep(-0.06, 0.02, sun.y) * (1.0 - night);
				float ahead = max(dot(rd, sun), 0.0);
				if (low_sun * ahead > 0.02) {
					float behind = 0.0;
					float bl = cs;
					for (int k = 0; k < 4; k++) {
						behind += max(cl_density(hp + rd * bl), 0.0) * bl;
						bl *= 2.0;
					}
					float thin = exp(-behind * 0.45);
					float near_sun = pow(ahead, 8.0);
					c += low_sun * (sky_here * ahead * ahead * (0.22 + 0.38 * thin) + sun_color * max(sun_energy, 0.1) * thin * (0.45 * near_sun + 0.9 * pow(ahead, 48.0)));
				}
				// Lightning lights the cloud from inside: a hot core toward the flash, a dim wash elsewhere,
				// strongest low in the cloud where the bolt leaves it.
				float core = pow(max(dot(rd, flash_dir), 0.0), 18.0);
				c += flash_color * flash * (0.18 * amb + 2.4 * core * (1.0 - 0.5 * hy));
				float forward = pow(max(dot(rd, sun), 0.0), 6.0);
				c += sun_color * glow_strength * forward * (1.0 - trans) * 0.5 * max(sun_energy, 0.1);   // lit rims at dusk
				float dist = t + hit;
				float fade = exp(-dist / 2600.0);
				return vec4(mix(sky_here, c, fade), smoothstep(0.0, 0.05, abs(rd.y)));
			}
			t += 48.0 * cs * 0.8;
		} else {
			t += max(cs * 2.0, -d * 30.0);
		}
	}
	return vec4(0.0);
}

void sky() {
	vec3 d = EYEDIR;
	vec3 sun = LIGHT0_ENABLED ? LIGHT0_DIRECTION : vec3(0.0, 1.0, 0.0);
	vec3 col = gradient(d, sun);
	if (AT_QUARTER_RES_PASS) {
		// Clouds only, premultiplied over nothing: the full-res pass composites them over the sky.
		// Soft things at quarter res: clouds, and the aurora behind them (clouds hide it).
		vec4 c = quarter_res_clouds ? clouds(POSITION, d, sun, col) : vec4(0.0);
		vec3 au = quarter_res_clouds ? aurora_light(d) : vec3(0.0);
		COLOR = au * (1.0 - c.a) + c.rgb * c.a;
		ALPHA = c.a;
	} else {
		col += night_sky(d);
		col += flash_color * flash * 0.1 * smoothstep(-0.1, 0.4, d.y);
		// Sun and moon discs (HDR, so they bloom).
		float sd = dot(d, sun);
		col += sun_disc(d, sun);
		vec3 md = normalize(moon_dir);
		vec4 mc = moon(d, md);
		col = mix(col + mc.rgb * night, mc.rgb, mc.a * night);
		if (AT_CUBEMAP_PASS) {
			// Ambient/reflection pass: no tracing, just the overall cloud tint by coverage.
			col = mix(col, mix(cloud_shade, cloud_lit, 0.6) * max(sun_energy, 0.08), cloud_coverage * 0.2 * smoothstep(-0.05, 0.3, d.y));
			col += mix(aurora_low, aurora_high, 0.25) * aurora * 0.05 * smoothstep(0.0, 0.5, d.y);  // aurora tints the land
		} else if (quarter_res_clouds) {
			col = cirrus_layer(d, sun, col);
			col = col * (1.0 - QUARTER_RES_COLOR.a) + QUARTER_RES_COLOR.rgb;
		} else {
			col += aurora_light(d);
			vec4 c = clouds(POSITION, d, sun, col);
			col = mix(col, c.rgb, c.a);
		}
		COLOR = col;
	}
}
