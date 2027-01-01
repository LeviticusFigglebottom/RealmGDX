shader_type spatial;
// Loose snow that the wind carries over bare ice (GroundCarpet's "fly_spindrift"): a low veil that comes up, runs down the wind close to the
// ground and thins out. Its strength is the gusts' own, so it runs where the plants bend and lies still in calm air.
// INSTANCE_CUSTOM = (a number, how broad, how long, its own number), metres. UV.x across (0..1), UV.y along the wind (0 its tail).
render_mode blend_mix, cull_disabled, depth_draw_never, shadows_disabled, diffuse_lambert, specular_disabled;

global uniform vec4 wind;

uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;

varying float power;
varying float rnd;

void vertex() {
	vec3 home = MODEL_MATRIX[3].xyz;
	rnd = INSTANCE_CUSTOM.a;
	vec2 to = wind.xy;
	vec2 side = vec2(-to.y, to.x);
	float along = dot(home.xz, to);
	float band = sin((along - wind.w) * 0.22 + sin(dot(home.xz, side) * 0.11) * 1.8) * 0.6 + sin((along - wind.w * 1.3) * 0.09) * 0.4;
	float gust = smoothstep(-0.1, 0.8, band);
	float f = fract(TIME * (0.16 + 0.10 * rnd) + rnd * 7.0);
	vec3 wp = home;
	wp.xz += to * ((UV.y - 0.5) * INSTANCE_CUSTOM.b + (f - 0.5) * 9.0) + side * ((UV.x - 0.5) * INSTANCE_CUSTOM.g + sin(UV.y * 5.0 + TIME * 1.7 + rnd * 20.0) * 0.35);
	wp.y += 0.05 + 0.34 * sin(UV.y * 3.1416) * (0.35 + 0.65 * UV.x) + 0.05 * sin(TIME * 2.3 + UV.y * 8.0 + rnd * 9.0);
	float d = distance(home, CAMERA_POSITION_WORLD);
	power = smoothstep(0.10, 0.55, wind.z) * (0.25 + 0.75 * gust) * smoothstep(0.0, 0.25, f) * smoothstep(1.0, 0.6, f) * smoothstep(1.5, 5.0, d) * (1.0 - smoothstep(42.0, 60.0, d));
	VERTEX = (inverse(MODEL_MATRIX) * vec4(wp, 1.0)).xyz;
	NORMAL = normalize(inverse(mat3(MODEL_MATRIX)) * vec3(0.0, 1.0, 0.0));
}

void fragment() {
	float edge = smoothstep(0.0, 0.42, UV.x) * smoothstep(1.0, 0.58, UV.x) * smoothstep(0.0, 0.25, UV.y) * smoothstep(1.0, 0.45, UV.y);
	float t = TIME * 1.9 + rnd * 40.0;
	float strands = 0.55 + 0.45 * sin(UV.x * 31.0 + 2.2 * sin(UV.y * 9.0 - t) + rnd * 60.0) * sin(UV.x * 13.0 - UV.y * 4.0 + t * 0.6);
	float behind = texture(depth_tex, SCREEN_UV).r;
	vec4 vb = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, behind, 1.0);
	float soft = smoothstep(0.0, 0.35, VERTEX.z - vb.z / vb.w);         // no line where it meets the ice
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	ALBEDO = vec3(0.86, 0.90, 0.95) * 0.75;
	ALPHA = power * edge * strands * soft * 0.42;
	ROUGHNESS = 1.0;
}
