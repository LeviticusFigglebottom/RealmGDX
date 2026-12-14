shader_type spatial;
// GPU-instanced organic foliage shader for grass tufts, wildflowers, woodland ferns, river reeds,
// and sculpted layered tree canopy fronds in RealmGDX.
// Conventions:
//   - UV.y = 1.0 at blade/frond root (strictly anchored!), UV.y = 0.0 at sun-kissed swaying tip.
//   - UV.x > 0.75 marks blossom petals on wildflower meshes so INSTANCE_CUSTOM.x varies bloom hues
//     (buttercup, chamomile, clover, bluebell) while keeping stems & leaves lush green.
//   - INSTANCE_CUSTOM.x = warmth / blossom palette shift (0..1, 0.5 neutral)
//   - INSTANCE_CUSTOM.y = per-instance wind phase offset (0..1)
//   - INSTANCE_CUSTOM.z = per-instance height/scale multiplier (>0 active, 0 = fallback 1.0)
//   - INSTANCE_CUSTOM.w = dry-tip / golden sunlight accent (0..1)
render_mode cull_disabled, depth_draw_opaque;

group_uniforms appearance;
uniform vec3 root_color : source_color = vec3(0.18, 0.31, 0.11);
uniform vec3 tip_color : source_color = vec3(0.45, 0.63, 0.22);
uniform vec3 warm_tint : source_color = vec3(0.62, 0.56, 0.20);
uniform vec3 cool_tint : source_color = vec3(0.16, 0.38, 0.20);
uniform float vertex_color_blend : hint_range(0.0, 1.0) = 0.85;
uniform float color_variation : hint_range(0.0, 0.6) = 0.24;
uniform float root_ao : hint_range(0.15, 1.0) = 0.42;
uniform float roughness_base : hint_range(0.2, 1.0) = 0.72;
uniform float backlight_strength : hint_range(0.0, 2.0) = 0.65;
uniform vec3 backlight_tint : source_color = vec3(1.05, 1.12, 0.55);
uniform float normal_up_bias : hint_range(0.0, 0.9) = 0.45;
uniform float enable_blossom_palette : hint_range(0.0, 1.0) = 0.0;

group_uniforms wind;
uniform vec2 wind_direction = vec2(0.82, 0.57);
uniform float wind_strength : hint_range(0.0, 3.0) = 0.85;
uniform float wind_speed : hint_range(0.0, 5.0) = 1.45;
uniform float sway_amplitude : hint_range(0.0, 1.5) = 0.14;
uniform float flutter_amplitude : hint_range(0.0, 0.4) = 0.035;

group_uniforms distance_fade;
uniform float fade_start = 52.0;
uniform float fade_end = 76.0;

varying vec2 v_uv;
varying vec4 v_vert_color;
varying vec4 v_custom;
varying vec3 v_world_normal;
varying float v_gust;

vec3 blossom_palette(float t) {
	// Cycles smoothly across buttercup gold, chamomile cream, wild bluebell, and meadow rose-clover.
	vec3 buttercup = vec3(0.96, 0.80, 0.18);
	vec3 chamomile = vec3(0.97, 0.95, 0.86);
	vec3 bluebell  = vec3(0.42, 0.56, 0.92);
	vec3 clover    = vec3(0.86, 0.44, 0.58);
	float p = fract(t) * 4.0;
	if (p < 1.0) {
		return mix(buttercup, chamomile, smoothstep(0.15, 0.85, p));
	} else if (p < 2.0) {
		return mix(chamomile, bluebell, smoothstep(0.15, 0.85, p - 1.0));
	} else if (p < 3.0) {
		return mix(bluebell, clover, smoothstep(0.15, 0.85, p - 2.0));
	}
	return mix(clover, buttercup, smoothstep(0.15, 0.85, p - 3.0));
}

void vertex() {
	v_uv = UV;
	v_vert_color = COLOR;

	// Graceful defaults when MultiMesh custom_data is disabled (INSTANCE_CUSTOM == vec4(0)).
	bool has_custom = INSTANCE_CUSTOM.z > 0.001;
	float warmth_t = has_custom ? INSTANCE_CUSTOM.x : 0.5;
	float phase = has_custom ? INSTANCE_CUSTOM.y : 0.0;
	float height_scale = has_custom ? INSTANCE_CUSTOM.z : 1.0;
	float dry_accent = has_custom ? INSTANCE_CUSTOM.w : 0.0;
	v_custom = vec4(warmth_t, phase, height_scale, dry_accent);

	// Per-instance height variation anchored at local y = 0.
	vec3 local_pos = VERTEX;
	local_pos.y *= height_scale;

	// Smooth vertex distance scale-down toward root origin (zero pop-in, Early-Z friendly!).
	vec3 inst_origin = MODEL_MATRIX[3].xyz;
	float fade = 1.0;
	if (fade_end > fade_start) {
		float cam_dist = distance(inst_origin, CAMERA_POSITION_WORLD);
		fade = 1.0 - smoothstep(fade_start, fade_end, cam_dist);
	}
	local_pos *= fade;

	// Root-anchored rolling wind wave displacement (UV.y = 1.0 -> sway_mask = 0.0, NEVER detaches!).
	float tip_t = clamp(1.0 - UV.y, 0.0, 1.0);
	float sway_mask = tip_t * tip_t * clamp(COLOR.a, 0.0, 1.0) * fade;

	vec3 wp_est = (MODEL_MATRIX * vec4(local_pos, 1.0)).xyz;
	vec2 wdir = normalize(wind_direction + vec2(0.0001, 0.0));
	vec2 wside = vec2(-wdir.y, wdir.x);
	float along = dot(wp_est.xz, wdir);
	float side = dot(wp_est.xz, wside);

	// Broad rolling meadow wind bands + secondary per-instance organic flutter.
	float wave_a = sin(along * 0.16 - TIME * wind_speed * 1.35 + sin(side * 0.08) * 1.7);
	float wave_b = sin(along * 0.07 - TIME * wind_speed * 0.85 + side * 0.04);
	float gust = smoothstep(-0.35, 0.95, wave_a * 0.62 + wave_b * 0.38);
	v_gust = gust;

	float osc = sin(TIME * wind_speed * 2.15 + phase * 6.283185 + along * 0.35);
	float flutter = sin(TIME * wind_speed * 4.6 + phase * 11.3 + side * 0.9);

	float push = sway_mask * wind_strength * (
		sway_amplitude * (0.28 + 0.72 * gust + 0.25 * osc)
		+ flutter_amplitude * flutter
	);
	float cross_push = sway_mask * wind_strength * flutter_amplitude * 0.85 * cos(TIME * wind_speed * 1.75 + phase * 6.283185);

	// Convert world wind push into local space so rotated instances still bend along global wind!
	vec3 world_offset = vec3(wdir.x * push + wside.x * cross_push, -abs(push) * 0.22 * tip_t, wdir.y * push + wside.y * cross_push);
	vec3 local_offset = (inverse(mat3(MODEL_MATRIX)) * world_offset);
	VERTEX = local_pos + local_offset;

	// Painterly upward-biased smooth normal so meadows and tree crowns avoid harsh dark polygon seams.
	vec3 wn = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	v_world_normal = normalize(mix(wn, vec3(0.0, 1.0, 0.0), normal_up_bias));
}

void fragment() {
	float tip_t = clamp(1.0 - v_uv.y, 0.0, 1.0);
	float warmth_t = v_custom.x;
	float dry_accent = v_custom.w;

	// Lush root-to-tip gradient blended with per-instance warmth variation.
	vec3 base_grad = mix(root_color, tip_color, smoothstep(0.0, 0.92, tip_t));
	vec3 var_tint = mix(cool_tint, warm_tint, warmth_t);
	vec3 col = mix(base_grad, mix(base_grad * 0.88, var_tint * 1.15, 0.55), color_variation);

	// Subtle golden sun-dried tip accent on tall meadow grass & autumn-kissed canopy crowns.
	col = mix(col, warm_tint * 1.15, dry_accent * smoothstep(0.55, 1.0, tip_t) * 0.35);

	// Blend vertex color (preserves cattail heads, flower stems, and interior crown shading).
	col *= mix(vec3(1.0), v_vert_color.rgb, vertex_color_blend);

	// Wildflower petal palette tint when UV.x > 0.75 and blossom palette is enabled.
	if (enable_blossom_palette > 0.5 && v_uv.x > 0.75) {
		vec3 petal = blossom_palette(warmth_t);
		col = mix(petal * 0.82, petal * 1.08, tip_t) * mix(vec3(1.0), v_vert_color.rgb, 0.35);
	}

	// Subtle central blade/leaf vein shading contrast.
	float vein = 1.0 - 0.10 * abs(v_uv.x * 2.0 - 1.0);
	col *= mix(0.95, 1.05, vein);

	// Gentle sunlit ripple brighten when wind gusts tilt grass tips toward the sky.
	col *= mix(0.97, 1.05, v_gust * tip_t);

	vec3 n_w = normalize(v_world_normal);
	if (!FRONT_FACING) {
		n_w = normalize(mix(-n_w, vec3(0.0, 1.0, 0.0), normal_up_bias * 0.75));
	}
	NORMAL = normalize((VIEW_MATRIX * vec4(n_w, 0.0)).xyz);

	ALBEDO = clamp(col, vec3(0.0), vec3(1.5));
	ROUGHNESS = clamp(mix(roughness_base + 0.12, roughness_base - 0.08, tip_t), 0.25, 0.98);
	METALLIC = 0.0;
	SPECULAR = 0.32;
	AO = mix(root_ao, 1.0, smoothstep(0.0, 0.85, tip_t));
	BACKLIGHT = ALBEDO * backlight_tint * backlight_strength * mix(0.32, 1.0, tip_t);
}
