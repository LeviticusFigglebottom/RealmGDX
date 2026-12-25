shader_type spatial;
// One of the people's figures carved in one stone (BarrowHero): their colours are gone, only a breath of light and dark is
// left of them, and the stone is mottled and worn in cells of 1/32 m. For a figure in one still pose.
render_mode diffuse_lambert, specular_schlick_ggx;

uniform vec3 stone : source_color = vec3(0.45, 0.47, 0.49);
uniform float relief = 0.16;      // how much of the figure's own light and dark shows

varying vec3 at;

float hash(vec3 p) {
	p = fract(p * 0.3183099 + vec3(0.1, 0.17, 0.13));
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

void vertex() {
	at = VERTEX;
}

void fragment() {
	vec3 in_cell = at * 32.0 + 0.01;
	float grain = hash(floor(in_cell));
	float patch = hash(floor(in_cell / 5.0));
	float own = clamp(dot(COLOR.rgb, vec3(0.34)) * 2.2, 0.0, 1.0);
	ALBEDO = stone * (0.88 + 0.10 * grain + 0.10 * patch) * (1.0 - relief + relief * 1.5 * own);
	ROUGHNESS = 0.94;
	SPECULAR = 0.08;
	AO_LIGHT_AFFECT = 0.0;
}
