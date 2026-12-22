shader_type spatial;
// Cloud W looks: a banner's cloth on its pole (ValleyCampLife.banner). The cloth streams downwind (the shared `wind`
// global, as the grass and the smoke read it), its fly end ripples and snaps in a gust and droops in a calm; the
// root at the pole stays put. Painted on a coarse grid like the voxels beside it, the field and the charge from
// instance uniforms, so every banner shares one mesh and one material (drawn instanced) and still differs.
// UV.x: 0 at the pole .. 1 at the fly; UV.y: 0 at the top .. 1 at the foot. The mesh hangs in the local XY plane.
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;

global uniform vec4 wind;

instance uniform vec4 field_color : source_color = vec4(0.55, 0.12, 0.10, 1.0);
instance uniform vec4 charge_color : source_color = vec4(0.72, 0.60, 0.30, 1.0);
instance uniform float device = 0.0;   // 0 a band, 1 a chevron, 2 quarterly, 3 a cross, 4 a fess wavy
instance uniform float phase = 0.0;    // each banner its own moment in the gusts
uniform float cells = 12.0;            // the painted grid across the fly

void vertex() {
	float u = UV.x;
	float s = clamp(wind.z, 0.12, 1.6);
	// Downwind in the banner's own frame: the fly end swings round to the wind (a pole turns its banner freely).
	vec3 wd = (inverse(MODEL_MATRIX) * vec4(wind.x, 0.0, wind.y, 0.0)).xyz;
	wd.y = 0.0;
	wd = length(wd) > 0.001 ? normalize(wd) : vec3(1.0, 0.0, 0.0);
	vec3 side = vec3(-wd.z, 0.0, wd.x);
	float t = TIME * (2.0 + s * 2.2) + phase;
	float amp = u * (0.05 + 0.11 * s);
	float ripple = sin(u * 6.0 - t) * amp + sin(u * 13.0 - t * 1.9 + UV.y * 2.5) * amp * 0.25;
	float droop = (1.0 - smoothstep(0.1, 0.9, s)) * u * u * 0.55;   // calm: the fly hangs toward the pole's foot
	float len = VERTEX.x;
	vec3 p = wd * len * (1.0 - droop * 0.35) + vec3(0.0, VERTEX.y - droop * len, 0.0) + side * ripple;
	float slope = cos(u * 6.0 - t) * 6.0 * amp;
	NORMAL = normalize(side - wd * slope * 0.6);
	VERTEX = p;
}

float h21(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 g = (floor(UV * vec2(cells, cells * 0.66)) + 0.5) / vec2(cells, cells * 0.66);
	bool c = false;
	if (device < 0.5) {
		c = abs(g.y - 0.5) < 0.17;
	} else if (device < 1.5) {
		c = abs(g.y - (0.25 + abs(g.x - 0.5) * 0.9)) < 0.12;
	} else if (device < 2.5) {
		c = (g.x < 0.5) != (g.y < 0.5);
	} else if (device < 3.5) {
		c = abs(g.x - 0.34) < 0.09 || abs(g.y - 0.5) < 0.12;
	} else {
		c = abs(g.y - 0.5 - sin(g.x * 12.0) * 0.07) < 0.13;
	}
	vec3 col = c ? charge_color.rgb : field_color.rgb;
	col *= 0.9 + 0.12 * h21(floor(UV * vec2(cells, cells * 0.66)));
	col *= mix(0.8, 1.0, smoothstep(0.0, 0.06, UV.x));              // the hem at the pole
	ALBEDO = col;
	ROUGHNESS = 0.95;
}
