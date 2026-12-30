shader_type spatial;
// The smoke of a fire by the road (WaysideLife._smoke), a puff a particle: soft like the chimneys' (voxel_smoke.gdshader), lit by the sky and the
// sun, so that by night it is a grey breath over the glow. INSTANCE_CUSTOM.y = how far its life has run (CPUParticles3D).
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled, specular_disabled, diffuse_lambert_wrap;

uniform vec4 tint : source_color = vec4(0.55, 0.53, 0.50, 0.35);

varying float life;
varying vec2 seed;

void vertex() {
	life = clamp(INSTANCE_CUSTOM.y, 0.0, 1.0);
	seed = vec2(float(INSTANCE_ID % 61) * 3.7, float(INSTANCE_ID % 53) * 5.3);
	float s = length(MODEL_MATRIX[0].xyz) * mix(0.35, 2.2, pow(life, 0.75));
	vec3 at = MODEL_MATRIX[3].xyz;
	vec3 p = at + (normalize(INV_VIEW_MATRIX[0].xyz) * VERTEX.x + normalize(INV_VIEW_MATRIX[1].xyz) * VERTEX.y) * s;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p, 1.0);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(p, 1.0)).xyz;
	NORMAL = vec3(0.0, 1.0, 0.0);
}

float h21(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), f.x), mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	float d = length(UV - 0.5) * 2.0;
	float n = vnoise(UV * 4.5 + seed + vec2(0.0, life * 2.0)) * 0.7 + vnoise(UV * 10.0 - seed + vec2(0.0, life * 3.0)) * 0.3;
	float a = smoothstep(0.0, 1.0, clamp(1.2 - d * 1.2 - n * 0.5, 0.0, 1.0));      // nothing left at the card's edge
	ALBEDO = tint.rgb * mix(0.86, 1.12, n);
	ALPHA = a * tint.a * 1.5 * smoothstep(0.0, 0.06, life) * pow(1.0 - life, 1.2);
	ROUGHNESS = 1.0;
}
