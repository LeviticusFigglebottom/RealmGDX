shader_type spatial;
// Falling water. UV.x runs along the lip (voxels), UV.y is height in voxels (VoxelLiquid "fall").
// At the lip the sheet is glassy and clear (you see the rock through it, bent); as it falls it
// speeds up, its voxel-wide streaks stretch, air gets in and it whitens; the sides break into
// droplets near the bottom. It carries the sky's colour, and the sun sparkles on the streaks.
render_mode blend_mix, depth_draw_never, cull_disabled, diffuse_lambert, specular_schlick_ggx, ambient_light_disabled;

global uniform vec3 sky_zenith;
global uniform vec3 sky_horizon;
global uniform vec4 sky_sun;
global uniform vec3 sun_dir;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform vec3 water_color : source_color = vec3(0.16, 0.36, 0.4);
uniform vec3 foam_color : source_color = vec3(0.93, 0.96, 0.97);
uniform float top_y = 10.0;       // world y of the lip
uniform float base_y = 0.0;       // world y of the pool
uniform float speed = 2.2;        // fall speed scale

varying vec3 world_pos;

float h1(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n1(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h1(i), h1(i + vec2(1, 0)), f.x), mix(h1(i + vec2(0, 1)), h1(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float drop = max(top_y - base_y, 0.01);
	float fallen = clamp((top_y - world_pos.y) / drop, 0.0, 1.0);   // 0 at the lip .. 1 at the pool
	float col = floor(UV.x);                                         // one streak per voxel column
	float rate = 0.8 + 0.45 * h1(vec2(col, 3.0));
	// Falling distance grows with the square of time, so in "sqrt" space the streaks move evenly
	// and stretch out as they go down.
	float s = sqrt(max(top_y - world_pos.y, 0.0)) * 6.0 - TIME * speed * rate * 3.0;
	float streak = n1(vec2(col * 0.7, floor(s) * 0.6));
	float fine = n1(vec2(col * 1.9 + 4.0, floor(s * 2.3) * 0.8));
	float air = smoothstep(0.0, 0.85, fallen);                       // how aerated it is by now
	float white = clamp((streak * 0.7 + fine * 0.3) * (0.6 + 1.2 * air) - 0.35 + air * 0.45, 0.0, 1.0);
	white = floor(white * 4.0 + 0.5) / 4.0;                          // a few steps, in keeping with the voxels
	// Behind the clear sheet near the lip: the rock, bent by the moving water.
	vec2 bend = vec2(sin(s * 2.0 + col) * 0.006, 0.004);
	vec3 behind = textureLod(screen_tex, SCREEN_UV + bend * (1.0 - air), 1.0).rgb;
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	vec3 sky = mix(sky_horizon, sky_zenith, 0.4);
	vec3 clear = mix(behind * mix(vec3(1.0), water_color * 2.2, 0.55), sky, 0.25 + 0.5 * fres);
	vec3 lit = foam_color * (sky * 0.75 + sky_sun.rgb * 0.45);
	vec3 c = mix(clear, lit, white);
	// Sun sparkle on bright streaks.
	vec3 v_sun = normalize((VIEW_MATRIX * vec4(sun_dir, 0.0)).xyz);
	float glint = step(0.93, fine) * pow(clamp(dot(reflect(-VIEW, NORMAL), v_sun), 0.0, 1.0), 4.0);
	c += sky_sun.rgb * glint * 1.5;
	ALBEDO = vec3(0.0);
	ROUGHNESS = 0.3;
	SPECULAR = 0.0;
	EMISSION = c;
	// Ragged edges near the bottom: columns at the sheet's sides break into droplets.
	float edge = smoothstep(0.75, 1.0, fallen) * step(0.55, h1(vec2(col, floor(s * 1.5))));
	ALPHA = mix(0.55, 0.97, max(white, air * 0.6)) * (1.0 - edge * 0.85);
}
