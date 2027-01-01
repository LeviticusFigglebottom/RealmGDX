shader_type spatial;
// Bare earth trodden by feet (PlaceSigns._lay_worn): its rim frays out into the turf in the ground's own grain, a sixteenth of a
// metre, wider here and narrower there. UV.x = metres to the side of the middle line, UV.y = metres along it, COLOR = the land's earth.
render_mode diffuse_lambert, specular_disabled;

uniform float half_m = 0.6;
varying vec3 at;

float h2(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float soft(vec2 p) {
	vec2 i = floor(p);
	vec2 f = p - i;
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1.0, 0.0)), f.x), mix(h2(i + vec2(0.0, 1.0)), h2(i + vec2(1.0)), f.x), f.y);
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 q = (floor(at.xz * 16.0) + 0.5) / 16.0;
	float near = 1.0 - smoothstep(0.03, 0.12, length(fwidth(at.xz)));
	float wide = half_m * mix(0.55, 1.05, soft(vec2(UV.y * 0.23, 3.0)));                  // nobody treads everywhere alike
	float rim = wide - abs(UV.x) - (soft(q * 1.7) - 0.5) * 0.55 - (soft(q * 5.3 + 9.0) - 0.5) * 0.35 - (h2(q * 16.0) - 0.5) * 0.16 * near;
	if (rim < 0.0) {
		discard;
	}
	vec3 c = COLOR.rgb * mix(0.84, 1.14, soft(q * 0.9 + 17.0));
	c *= mix(0.80, 1.0, smoothstep(0.0, 0.22, rim));                                       // damp and dark under the turf's rim
	float grain = h2(q * 16.0 + 71.0);
	c *= mix(1.0, 0.92 + 0.16 * grain, near);
	c = mix(c, vec3(dot(c, vec3(0.34))) * 1.9, step(0.985, grain) * near * 0.7);           // a pebble
	ALBEDO = c;
	ROUGHNESS = 1.0;
}
