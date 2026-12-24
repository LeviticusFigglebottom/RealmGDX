shader_type spatial;
// The far shore of a lake that is not there (bodies/sk/mirage_lake.gd): a band of sky for water, palms on it and in it. COLOR.r: palm.
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded, shadows_disabled;

global uniform vec3 sky_zenith;
global uniform vec3 sky_horizon;

uniform vec3 palm : source_color = vec3(0.23, 0.33, 0.27);

void vertex() {
	float t = TIME * 1.7;
	VERTEX.x += (sin(t + VERTEX.y * 3.0) + sin(t * 1.7 + VERTEX.y * 7.0)) * 0.05 * (1.0 + 0.4 * abs(VERTEX.y - 1.0));
	VERTEX.y += sin(t * 0.8 + VERTEX.x * 0.6) * 0.05;
}

void fragment() {
	float ends = 1.0 - smoothstep(0.70, 1.0, abs(UV.x));
	float band = floor((sin(UV.y * 21.0 - TIME * 2.2 + sin(UV.x * 9.0) * 1.5) * 0.5 + 0.5) * 3.0) / 3.0;
	vec3 water = mix(sky_horizon * 1.15, sky_zenith, 0.25 + 0.35 * band);
	ALBEDO = mix(water, mix(palm, sky_horizon, 0.30), step(0.5, COLOR.r));
	ALPHA = ends * mix(0.90, 0.72 + 0.12 * band, step(0.5, COLOR.r));
}
