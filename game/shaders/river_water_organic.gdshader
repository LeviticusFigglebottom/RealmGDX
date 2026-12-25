shader_type spatial;
// Organic flowing river, waterfall plunge pool, and millpond water shader for RealmGDX.
// Vertex channels:
//   - UV: aligned with river flow (UV.y runs downstream, UV.x spans bank-to-bank)
//   - COLOR.r: riverbank / shoreline proximity (1.0 = right at shore/shallows, 0.0 = deep mid-channel)
//   - COLOR.g: rapids / waterfall plunge churn intensity (0.0 = calm pool, 1.0 = whitewater churn)
// Features dual-layer procedural flowing normal ripples, Fresnel sky/golden-hour reflection,
// shallow-edge turquoise/amber translucency, animated organic shore foam ribbons, and sun glints.
render_mode blend_mix, depth_draw_opaque, cull_disabled;

group_uniforms body;
uniform vec3 deep_color : source_color = vec3(0.07, 0.21, 0.27);
uniform vec3 shallow_color : source_color = vec3(0.18, 0.44, 0.43);
uniform vec3 amber_edge_tint : source_color = vec3(0.42, 0.38, 0.24);
uniform vec3 sky_reflect_color : source_color = vec3(0.46, 0.68, 0.88);
uniform vec3 golden_horizon_color : source_color = vec3(0.95, 0.78, 0.52);
uniform float deep_alpha : hint_range(0.3, 1.0) = 0.92;
uniform float shallow_alpha : hint_range(0.15, 0.95) = 0.58;

group_uniforms flow_and_ripples;
uniform vec2 flow_direction = vec2(0.0, 1.0);
uniform float flow_speed : hint_range(0.0, 6.0) = 1.15;
uniform float ripple_scale : hint_range(0.2, 8.0) = 1.45;
uniform float ripple_strength : hint_range(0.0, 1.5) = 0.42;

group_uniforms foam_and_glints;
uniform vec3 foam_color : source_color = vec3(0.93, 0.96, 0.98);
uniform float shore_foam_width : hint_range(0.0, 1.0) = 0.34;
uniform float foam_intensity : hint_range(0.0, 1.5) = 0.88;
uniform float rapids_churn : hint_range(0.0, 1.0) = 0.0;
uniform float use_vertex_churn_channel : hint_range(0.0, 1.0) = 0.0;
uniform vec3 sun_direction = vec3(0.42, 0.64, -0.64);
uniform vec3 sun_glint_color : source_color = vec3(1.0, 0.94, 0.78);
uniform float glint_strength : hint_range(0.0, 3.0) = 0.85;
uniform float reflection_strength : hint_range(0.0, 1.5) = 0.85;

varying vec3 v_world_pos;
varying vec3 v_world_normal;
varying vec2 v_uv;
varying vec4 v_vert_color;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.17);
	return fract(p.x * p.y);
}

// Quintic C2 value noise returning vec3(value, d/dx, d/dy).
vec3 noise2d_grad(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
	vec2 du = 30.0 * f * f * (f * (f - 2.0) + 1.0);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	float k1 = b - a;
	float k2 = c - a;
	float k3 = a - b - c + d;
	float val = a + k1 * u.x + k2 * u.y + k3 * u.x * u.y;
	vec2 grad = du * vec2(k1 + k3 * u.y, k2 + k3 * u.x);
	return vec3(val, grad);
}

vec3 fbm2_grad(vec2 p) {
	vec3 n0 = noise2d_grad(p);
	vec3 n1 = noise2d_grad(p * 2.13 + vec2(11.4, 7.9));
	return vec3(
		n0.x * 0.65 + n1.x * 0.35,
		n0.yz * 0.65 + n1.yz * (0.35 * 2.13)
	);
}

void vertex() {
	v_uv = UV;
	v_vert_color = COLOR;
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// Gentle living surface swell (reduced right at shoreline so edges stay cleanly seated).
	float bank = clamp(COLOR.r, 0.0, 1.0);
	float swell = sin(wp.x * 0.85 + TIME * 1.45) * cos(wp.z * 0.72 - TIME * 1.15) * 0.022 * (1.0 - bank * 0.85);
	VERTEX.y += swell;
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	float t = TIME * flow_speed;
	vec2 fdir = normalize(flow_direction + vec2(0.0, 0.0001));
	vec2 fside = vec2(-fdir.y, fdir.x);

	// Dual-layer flowing ripples aligned with UV flow direction + world continuity.
	vec2 flow_coord = v_uv * 6.0 + v_world_pos.xz * 0.35;
	vec2 uv_a = flow_coord * (ripple_scale * 0.55) - fdir * (t * 0.58) + fside * (t * 0.07);
	vec2 uv_b = flow_coord * (ripple_scale * 1.28) - fdir * (t * 0.96) - fside * (t * 0.14) + vec2(5.7, 3.2);

	vec3 rip_a = fbm2_grad(uv_a);
	vec3 rip_b = fbm2_grad(uv_b);
	vec2 grad_2d = (rip_a.yz * 0.58 + rip_b.yz * 0.42) * ripple_strength;

	// Boost capillary chop in rapids / waterfall plunge pools (uniform or optional COLOR.g).
	float bank_prox = clamp(v_vert_color.r, 0.0, 1.0);
	float churn = clamp(max(rapids_churn, v_vert_color.g * use_vertex_churn_channel), 0.0, 1.0);
	grad_2d *= (1.0 + churn * 1.35);

	vec3 base_n = normalize(v_world_normal);
	if (!FRONT_FACING) {
		base_n = -base_n;
	}
	vec3 n_world = normalize(vec3(
		base_n.x - grad_2d.x * 0.34,
		max(base_n.y, 0.45),
		base_n.z - grad_2d.y * 0.34
	));
	vec3 n_view = normalize((VIEW_MATRIX * vec4(n_world, 0.0)).xyz);
	NORMAL = n_view;

	// Shallow-edge turquoise / warm riverbank amber translucency gradient.
	float shallow_t = smoothstep(0.18, 0.92, bank_prox);
	vec3 water_col = mix(deep_color, shallow_color, shallow_t);
	water_col = mix(water_col, amber_edge_tint, smoothstep(0.65, 1.0, bank_prox) * 0.42);

	// Subtle sunlit bed shimmer in shallows.
	float caustic = smoothstep(0.54, 0.88, rip_a.x * 0.55 + rip_b.x * 0.45);
	water_col += shallow_color * caustic * shallow_t * 0.28;

	// Fresnel sky-blue & golden-hour grazing reflection.
	float ndv = clamp(dot(n_view, VIEW), 0.0, 1.0);
	float fresnel = clamp(0.03 + 0.97 * pow(1.0 - ndv, 4.2), 0.0, 1.0);
	vec3 refl_v = reflect(-VIEW, n_view);
	vec3 refl_w = normalize((INV_VIEW_MATRIX * vec4(refl_v, 0.0)).xyz);
	float horizon_band = pow(1.0 - clamp(abs(refl_w.y), 0.0, 1.0), 2.5);
	vec3 sky_refl = mix(sky_reflect_color, golden_horizon_color, horizon_band * 0.52);
	vec3 body_col = mix(water_col, sky_refl, fresnel * reflection_strength * 0.78);

	// Organic frothy animated shore foam & rapids lace (ZERO voxel squares!).
	float foam_lace = fbm2_grad(flow_coord * 2.4 - fdir * (t * 0.72) + vec2(rip_a.x * 0.45, rip_b.x * 0.45)).x;
	float shore_wave = 0.5 + 0.5 * sin(TIME * 2.1 - bank_prox * 14.0 + foam_lace * 4.5);
	float shore_band = smoothstep(1.0 - max(shore_foam_width, 0.01), 0.96, bank_prox);
	float shore_foam = smoothstep(0.32, 0.72, shore_band * (0.65 + 0.55 * foam_lace) + shore_band * shore_wave * 0.25);
	float churn_foam = smoothstep(0.28, 0.76, churn * (0.62 + 0.68 * foam_lace));
	float foam = clamp(max(shore_foam, churn_foam) * foam_intensity, 0.0, 1.0);

	// Shimmering golden-hour sun glints across moving ripple crests.
	vec3 sun_w = normalize(sun_direction);
	vec3 sun_v = normalize((VIEW_MATRIX * vec4(sun_w, 0.0)).xyz);
	vec3 half_v = normalize(VIEW + sun_v);
	float spec_lobe = pow(clamp(dot(n_view, half_v), 0.0, 1.0), 220.0);
	float sparkle_mask = smoothstep(0.56, 0.84, rip_b.x);
	float glint = spec_lobe * (0.45 + 1.55 * sparkle_mask) * glint_strength * (1.0 - foam * 0.8);

	vec3 final_albedo = mix(body_col, foam_color, foam);
	float alpha = mix(deep_alpha, shallow_alpha, shallow_t);
	alpha = mix(alpha, 0.95, foam);

	ALBEDO = clamp(final_albedo, vec3(0.0), vec3(1.5));
	ROUGHNESS = mix(0.07, 0.78, foam);
	METALLIC = 0.0;
	SPECULAR = mix(0.68, 0.18, foam);
	EMISSION = sun_glint_color * glint + sky_refl * (fresnel * 0.16 * reflection_strength * (1.0 - foam));
	ALPHA = clamp(alpha, 0.15, 1.0);
}
