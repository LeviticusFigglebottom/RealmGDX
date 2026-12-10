shader_type spatial;
// Realm water: one shader for puddles, ponds, lakes, rivers and the ocean (WaterStyle presets set the
// uniforms).
//
//  surface   two scrolling ripple normal maps, driven by the global wind, advected along the flow
//            (UV2 = flow from VoxelLiquid) with the two-phase flow-map trick so rivers never stretch
//  reflect   screen-space reflection of the scene; rays that leave the scene reflect the actual sky
//            pixels (clouds included) when on screen, else the sky gradient (shared sky globals)
//  refract   the scene below, bent by the ripples, absorbed with depth (Beer-Lambert: red first, so
//            shallows go turquoise and depths go deep blue) plus light scattered inside the water
//  caustics  dancing light on the bed, sunlit and cloud-shadowed, fading with depth
//  foam      voxel-crisp foam only where water touches something: a band along the bank (baked distance
//            to shore, COLOR.r), a tight ring around objects standing in it (depth-based, so it follows
//            moving objects for free), and churn where the flow is fast. It never travels.
//  glints    sun and moon highlights come from the real lights (shadowed by trees); sparkle cells
//
// Lit (so sun glints and lamp highlights are real and shadowed), ambient off: reflection and
// refraction are composed here and output as emission.
render_mode blend_mix, depth_draw_never, cull_disabled, diffuse_lambert, specular_schlick_ggx, ambient_light_disabled;

#include "res://shaders/include/clouds.gdshaderinc"

global uniform vec2 wind_scroll;     // distance the wind has carried things (m), integrated on the CPU
global uniform vec3 sun_dir;
global uniform vec3 sky_zenith;
global uniform vec3 sky_horizon;
global uniform vec4 sky_sun;          // rgb = sun colour * energy (0 at night)
global uniform float sky_night;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D ripples : hint_normal, filter_linear_mipmap, repeat_enable;

group_uniforms body;
uniform vec3 absorption = vec3(0.45, 0.12, 0.07);      // per metre: red goes first
uniform vec3 scatter_color : source_color = vec3(0.1, 0.36, 0.4);
uniform float scatter = 0.6;
uniform float clarity = 1.0;                            // < 1 murky (ponds), > 1 crystal (mountain lakes)
uniform float refraction = 0.04;
uniform float ripple_scale = 0.9;                       // ripples per metre
uniform float ripple_strength = 0.55;
uniform float flow_speed = 3.5;                         // flow units -> metres per second
uniform float edge_fade = 0.06;                         // metres of soft contact at the shoreline

group_uniforms foam;
uniform vec3 foam_color : source_color = vec3(0.94, 0.97, 1.0);
uniform float foam_width = 0.32;                        // metres of contact foam around objects
uniform float shore_foam = 0.22;                        // metres of foam band along the bank
uniform float shore_max = 4.0;                          // metres encoded by COLOR.r = 1 (VoxelLiquid SHORE_MAX cells)
uniform float churn = 1.0;                              // foam from fast flow (rapids, fall pools)
uniform float foam_cell = 0.0625;                       // voxel size: foam is crisp on this grid

group_uniforms wakes;
uniform sampler2D wake_tex : filter_linear, repeat_disable;  // WaterRipples: r height, b foam
uniform vec2 wake_origin;
uniform float wake_size = 32.0;
uniform float wake_normal = 1.2;
uniform float wake_foam = 1.0;

group_uniforms rain;
uniform float rain = 0.0;              // 0..1, from the weather: rain rings on the surface
uniform vec4 foam_spot = vec4(0.0);    // xyz = where a waterfall lands, w = radius of its foam (0 = none)
group_uniforms light;
uniform float caustics = 1.0;
uniform float sparkle = 1.0;
uniform float reflection_strength = 1.0;

varying vec3 world_pos;
varying vec2 flow;
varying float shore;                  // metres to the nearest bank (baked by VoxelLiquid)

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	flow = UV2;
	shore = COLOR.r * shore_max;
}

// ---------- helpers ----------

vec3 view_from_depth(vec2 uv, float d, mat4 inv_proj) {
	vec4 v = inv_proj * vec4(uv * 2.0 - 1.0, d, 1.0);
	return v.xyz / v.w;
}

vec3 sky_color(vec3 dir) {
	float up = max(dir.y, 0.0);
	vec3 c = mix(sky_horizon, sky_zenith, pow(up, 0.5));
	return mix(c, sky_horizon * 0.7, smoothstep(0.0, -0.3, dir.y));
}

// Ripple normal (tangent xz) at p, scrolled by `drift`: two octaves moving apart.
vec2 ripple(vec2 p, vec2 drift) {
	vec2 a = texture(ripples, p * ripple_scale * 0.1 + drift).xy * 2.0 - 1.0;
	vec2 b = texture(ripples, p * ripple_scale * 0.23 - drift * 1.7 + 0.37).xy * 2.0 - 1.0;
	return a * 0.65 + b * 0.35;
}

float hash2(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

// Caustic pattern: two warped, scrolling cell layers multiplied, sharpened into bright filaments.
float caustic(vec2 p, float t) {
	float c = 1.0;
	for (int i = 0; i < 2; i++) {
		vec2 q = p * (1.6 + float(i) * 0.9) + vec2(t * 0.11, -t * 0.08) * (i == 0 ? 1.0 : -1.3);
		q += 0.35 * vec2(sin(q.y * 1.7 + t * 0.6), cos(q.x * 1.5 - t * 0.5));
		vec2 f = abs(fract(q) - 0.5);
		float edge = 1.0 - smoothstep(0.0, 0.18, min(f.x, f.y) + 0.04 * sin(t + q.x));
		c *= 0.35 + edge;
	}
	return pow(clamp(c - 0.12, 0.0, 1.0), 2.0);
}

// Rain rings: each 0.4 m cell holds one drop at a time; its ring opens out and fades, drawn on the
// voxel grid (foam_cell) so it stays crisp like the foam. Returns the outward push for the normal,
// and in `lit` how strongly a ring passes here (for a faint highlight).
vec2 rain_rings(vec2 p, float t, float amount, out float lit) {
	vec2 q = (floor(p / foam_cell) + 0.5) * foam_cell;
	vec2 gi = floor(q / 0.4);
	vec2 push = vec2(0.0);
	lit = 0.0;
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 c = gi + vec2(float(i), float(j));
			if (hash2(c * 1.7 + 3.1) > amount * 1.15) {
				continue;
			}
			float ph = fract(t * (0.8 + 0.6 * hash2(c + 9.2)) + hash2(c + 4.4));
			vec2 ctr = (c + 0.2 + 0.6 * vec2(hash2(c + 1.3), hash2(c + 7.7))) * 0.4;
			vec2 d = q - ctr;
			float dist = length(d);
			float band = 1.0 - smoothstep(0.0, foam_cell * 1.1, abs(dist - ph * 0.3));
			float a = band * (1.0 - ph) * (1.0 - ph);
			push += d / max(dist, 0.001) * a;
			lit = max(lit, a);
		}
	}
	return push;
}

void fragment() {
	float t = TIME;
	// ---- surface normal: wind ripples advected by the flow (two phases, cross-faded) ----
	float wind_k = 0.4 + wind.z * 0.6;
	vec2 fl = flow * flow_speed;
	float speed = length(flow);
	float ph0 = fract(t * 0.35), ph1 = fract(t * 0.35 + 0.5);
	vec2 base_drift = wind_scroll * 0.02 / 0.6;   // integrated: gusts change the speed, never jump the pattern
	vec2 r0 = ripple(world_pos.xz, base_drift - fl * ph0 * 0.035);
	vec2 r1 = ripple(world_pos.xz, base_drift - fl * ph1 * 0.035 + 0.5);
	vec2 r = mix(r0, r1, abs(ph0 * 2.0 - 1.0));
	// How rough the surface is here. Still water is glassy; the wind roughens it in patches (cat's
	// paws) that drift across it on the same gust bands that roll through the grass; water near the
	// bank is sheltered; a calm day is nearly a mirror. Moving water keeps its current ripples.
	float along = dot(world_pos.xz, wind.xy);
	float side = dot(world_pos.xz, vec2(-wind.y, wind.x));
	float band = sin((along - wind.w) * 0.22 + sin(side * 0.11) * 1.8) * 0.6
			+ sin((along - wind.w * 1.3) * 0.09 + side * 0.05) * 0.4;
	float paws = smoothstep(0.42, 0.72, cl_noise(vec3((world_pos.xz - wind.xy * wind.w) * 0.16, t * 0.04)));
	paws = clamp(paws * (0.4 + 0.8 * smoothstep(-0.2, 0.9, band)), 0.0, 1.0);
	float sheltered = smoothstep(0.15, 0.85, shore / max(shore_max, 0.01));
	float breeze = clamp(wind.z * 0.7, 0.0, 1.6);
	float rough = breeze * (0.12 + 0.88 * paws) * (0.3 + 0.7 * sheltered);
	float strength = ripple_strength * (rough + speed * 3.0);
	// A slow, gentle undulation everywhere (barely there), so even glassy water is alive.
	vec2 swell = texture(ripples, world_pos.xz * 0.012 + wind_scroll * 0.004).xy * 2.0 - 1.0;
	r = r * strength + swell * 0.05;
	strength = 1.0;
	// Wakes and splash rings from the ripple simulation around the camera.
	vec2 wuv = (world_pos.xz - wake_origin) / wake_size;
	float wake_in = step(0.0, wuv.x) * step(0.0, wuv.y) * step(wuv.x, 1.0) * step(wuv.y, 1.0);
	float wt = 1.0 / 512.0;
	vec4 wk = texture(wake_tex, wuv) * wake_in;
	// Slope of the wake trail (alpha): its two edges read as the soft V ripples behind a moving body.
	vec2 wgrad = vec2(texture(wake_tex, wuv + vec2(wt, 0.0)).a - texture(wake_tex, wuv - vec2(wt, 0.0)).a,
			texture(wake_tex, wuv + vec2(0.0, wt)).a - texture(wake_tex, wuv - vec2(0.0, wt)).a) * wake_in;
	wgrad = clamp(wgrad, vec2(-0.05), vec2(0.05));
	wk.b = clamp(wk.b, 0.0, 1.0);
	float ring_lit = 0.0;
	vec2 ring = rain > 0.01 ? rain_rings(world_pos.xz, t, rain, ring_lit) : vec2(0.0);
	vec3 n_world = normalize(vec3(-r.x * strength * 0.5 - wgrad.x * wake_normal * 8.0 + ring.x * 0.35, 1.0, -r.y * strength * 0.5 - wgrad.y * wake_normal * 8.0 + ring.y * 0.35));
	vec3 n_view = normalize((VIEW_MATRIX * vec4(n_world, 0.0)).xyz);
	NORMAL = n_view;

	// ---- what lies beneath ----
	float d0 = texture(depth_tex, SCREEN_UV).r;
	vec3 bed0 = view_from_depth(SCREEN_UV, d0, INV_PROJECTION_MATRIX);
	float path0 = max(length(bed0) - length(VERTEX), 0.0);
	vec2 ruv = SCREEN_UV + n_world.xz * refraction * clamp(path0, 0.0, 1.0) / max(-VERTEX.z * 0.25, 1.0);
	float d1 = texture(depth_tex, ruv).r;
	vec3 bed = view_from_depth(ruv, d1, INV_PROJECTION_MATRIX);
	if (bed.z > VERTEX.z) {          // the bent ray found something in front of the water: don't bend
		ruv = SCREEN_UV;
		bed = bed0;
	}
	float path = max(length(bed) - length(VERTEX), 0.0);           // metres of water along the view ray
	vec3 bed_world = (INV_VIEW_MATRIX * vec4(bed, 1.0)).xyz;
	float depth_v = max(world_pos.y - bed_world.y, 0.0);           // vertical depth at the bent point
	float depth_c = max(world_pos.y - (INV_VIEW_MATRIX * vec4(bed0, 1.0)).y, 0.0);

	vec3 below = textureLod(screen_tex, ruv, 0.0).rgb;
	// Caustics dance on the bed where the sun reaches it.
	float sun_lit = cloud_shadow(bed_world, normalize(sun_dir));
	float cst = caustic(bed_world.xz * 0.7 + n_world.xz * 0.3, t) * caustics;
	below += below * cst * sky_sun.rgb * sun_lit * 0.9 * exp(-depth_v * 1.8);
	vec3 trans = exp(-absorption / clarity * path);
	float opacity = 1.0 - dot(trans, vec3(0.333));
	vec3 inscatter = scatter_color * scatter * (sky_sun.rgb * 0.25 + sky_zenith * 0.45) * opacity;
	vec3 refr = below * trans + inscatter;

	// ---- reflection: screen-space march, then real sky pixels, then the sky gradient ----
	vec3 v_dir = normalize(VERTEX);
	vec3 rv = reflect(v_dir, n_view);
	vec3 r_world = (INV_VIEW_MATRIX * vec4(rv, 0.0)).xyz;
	vec3 refl = sky_color(r_world);
	vec3 pos = VERTEX;
	float stp = 0.25 + (-VERTEX.z) * 0.02;
	for (int i = 0; i < 28; i++) {
		pos += rv * stp;
		stp *= 1.12;
		vec4 clip = PROJECTION_MATRIX * vec4(pos, 1.0);
		vec2 uv = clip.xy / clip.w * 0.5 + 0.5;
		if (uv.x < 0.0 || uv.y < 0.0 || uv.x > 1.0 || uv.y > 1.0 || pos.z > -0.05) {
			break;
		}
		float sd = texture(depth_tex, uv).r;
		float edge = smoothstep(0.0, 0.12, min(min(uv.x, 1.0 - uv.x), min(uv.y, 1.0 - uv.y)));
		if (sd <= 0.00001) {
			// Sky pixel (reverse-Z far = 0): reflect the actual sky there, clouds and sun glow included.
			if (r_world.y > 0.0 && i > 3) {
				refl = mix(refl, textureLod(screen_tex, uv, 0.0).rgb, edge);
				break;
			}
			continue;
		}
		vec3 sp = view_from_depth(uv, sd, INV_PROJECTION_MATRIX);
		if (sp.z > pos.z && sp.z - pos.z < stp * 2.5) {
			refl = mix(refl, textureLod(screen_tex, uv, 0.0).rgb, edge);
			break;
		}
	}
	refl *= reflection_strength;

	// ---- fresnel blend ----
	float ndv = clamp(dot(n_view, -v_dir), 0.0, 1.0);
	float fres = clamp((0.02 + 0.98 * pow(1.0 - ndv, 5.0)) * 1.15, 0.0, 1.0);
	vec3 col = mix(refr, refl, fres);

	// ---- foam ----
	vec2 cell = (floor(world_pos.xz / foam_cell) + 0.5) * foam_cell;    // voxel-crisp
	vec2 fcell = floor((world_pos.xz - fl * t * 0.25) / foam_cell) * foam_cell; // foam rides the current
	float grain = hash2(fcell / foam_cell);
	float noise = cl_noise(vec3(fcell * 2.2, t * 0.25)) * 0.7 + grain * 0.3;
	// Objects standing in the water: only where the bed rises right up to the surface.
	float contact = foam_width > 0.0 ? 1.0 - smoothstep(0.0, foam_width * 0.35, depth_c) : 0.0;   // no foam width, no contact foam (puddles)
	// Banks: a band of fixed width along the real shoreline.
	float bank = shore_foam > 0.0 ? 1.0 - smoothstep(shore_foam * 0.4, shore_foam, shore) : 0.0;
	float fast = smoothstep(0.08, 0.35, speed) * churn;
	// Churned water where a fall lands: thick at the impact, thinning out across the pool.
	float churn_spot = foam_spot.w > 0.0 ? 1.0 - smoothstep(foam_spot.w * 0.25, foam_spot.w, distance(world_pos.xz, foam_spot.xz)) : 0.0;
	float foam_amt = max(max(contact, bank), max(max(fast * 0.9, sqrt(wk.b) * 0.8 * wake_foam), churn_spot)   /* sqrt: a fading trail stays visible as sparse fizz */);
	// Fizzle: each foam cell is a bubble with its own life cycle, so the foam is dense at the contact and
	// breaks into scattered, popping cells toward its edge instead of a flat band.
	vec2 fid = floor(fcell / foam_cell);
	float life = fract(t * (0.25 + 0.35 * hash2(fid + 7.3)) + hash2(fid + 1.9));
	float pop = smoothstep(0.0, 0.15, life) * (1.0 - smoothstep(0.7, 1.0, life));   // swell, hold, pop
	float density = foam_amt * foam_amt;                                        // thins fast away from the edge
	float foam = step(1.0 - density, noise * 0.8 + 0.2 * pop) * mix(0.35, 1.0, pop);
	foam *= mix(0.55, 1.0, smoothstep(0.3, 0.9, foam_amt));                      // fringe cells are fainter

	// Sparkle: a few voxel cells flash where the sun's reflection lands.
	float glint = 0.0;
	if (sparkle > 0.0 && sky_sun.a > 0.0) {
		vec3 sd_view = normalize((VIEW_MATRIX * vec4(sun_dir, 0.0)).xyz);
		float al = pow(clamp(dot(rv, sd_view), 0.0, 1.0), 900.0);
		float flicker = step(0.93, hash2(floor(cell / foam_cell) + floor(t * 6.0)));
		glint = al * flicker * sparkle * 40.0;
	}

	// ---- output ----
	if (FRONT_FACING) {
		ALBEDO = foam_color * foam;                                    // foam is lit by sun and lamps
		ROUGHNESS = mix(0.06, 0.9, foam);
		SPECULAR = mix(0.5, 0.1, foam);
		vec3 foam_ambient = foam_color * (sky_zenith * 0.5 + sky_horizon * 0.3) * foam;
		EMISSION = col * (1.0 - foam) + foam_ambient + sky_sun.rgb * glint + mix(sky_horizon, sky_zenith, 0.5) * ring_lit * 0.18;
		ALPHA = smoothstep(0.0, edge_fade, depth_c);
	} else {
		// Seen from below. Inside ~48.6 degrees of straight up (Snell's window) the world above shows
		// through, squeezed and rippling. Outside it the surface is a mirror (total internal reflection):
		// the bed, posts and hulls reflect overhead, marched in screen space like the top reflection.
		// Bright ripple lines play across the underside, sharp nearby and fading with distance.
		vec3 ray_w = (INV_VIEW_MATRIX * vec4(v_dir, 0.0)).xyz;
		float up = ray_w.y;
		float window = smoothstep(0.6, 0.7, up);
		vec3 amb = (sky_sun.rgb * 0.25 + sky_zenith * 0.6);
		vec3 deep = scatter_color * amb * 0.3;
		// Mirror: reflect off the underside (normal pointing down) and march the scene below.
		vec3 nd_view = normalize((VIEW_MATRIX * vec4(-n_world.x, -1.0, -n_world.z, 0.0)).xyz);
		vec3 mv = reflect(v_dir, nd_view);
		vec3 mirror = deep;
		vec3 mp = VERTEX;
		float mstep = 0.15;
		float mlen = 0.0;
		for (int i = 0; i < 24; i++) {
			mp += mv * mstep;
			mlen += mstep;
			mstep *= 1.15;
			vec4 clip = PROJECTION_MATRIX * vec4(mp, 1.0);
			vec2 muv = clip.xy / clip.w * 0.5 + 0.5;
			if (muv.x < 0.0 || muv.y < 0.0 || muv.x > 1.0 || muv.y > 1.0 || mp.z > -0.05) {
				break;
			}
			float sd = texture(depth_tex, muv).r;
			if (sd <= 0.00001) {
				continue;
			}
			vec3 sp = view_from_depth(muv, sd, INV_PROJECTION_MATRIX);
			if (sp.z > mp.z && sp.z - mp.z < mstep * 3.0) {
				float e = smoothstep(0.0, 0.1, min(min(muv.x, 1.0 - muv.x), min(muv.y, 1.0 - muv.y)));
				vec3 tm = exp(-absorption / clarity * mlen);
				mirror = mix(deep, textureLod(screen_tex, muv, 0.0).rgb * tm + deep * (1.0 - dot(tm, vec3(0.333))), e);
				break;
			}
		}
		// Window: the world above, bent by the ripples.
		vec2 suv = SCREEN_UV - n_world.xz * 0.03;
		vec3 above = textureLod(screen_tex, suv, 0.0).rgb;
		vec3 c = mix(mirror, above * 1.1, window);
		// Ripple light lines on the underside (sunlit), fading with distance.
		float dist = length(VERTEX);
		float lines_u = smoothstep(0.55, 0.9, caustic(world_pos.xz * 2.6 + n_world.xz * 0.8, t * 0.7));
		c += sky_sun.rgb * scatter_color * 0.6 * lines_u * exp(-dist * 0.45) * (1.0 - window);
		vec3 tr = exp(-absorption / clarity * dist);
		c = c * tr + scatter_color * amb * 0.35 * (1.0 - dot(tr, vec3(0.333)));
		EMISSION = c;
		ALBEDO = vec3(0.0);
		ROUGHNESS = 1.0;
		SPECULAR = 0.0;
		ALPHA = 1.0;
	}
}
