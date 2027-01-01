shader_type spatial;
// Ground that feet and water have worn (worn_ground.gd): dry trodden earth, and mud toward the water, darkest and shining at its edge, with
// the prints of hooves. Its rim frays out into the turf in the ground's own grain, a sixteenth of a metre, like the trodden way's.
// UV.x = metres inside its rim, UV.y = metres from the water's edge (negative in it). It lies on the ground itself: its depth is drawn a
// hand nearer to the lens, so it never fights with the turf under it.
render_mode diffuse_lambert, specular_schlick_ggx;

uniform vec3 earth = vec3(0.2, 0.15, 0.1);
const float NEAR_M = 0.07;
varying vec3 at;
varying vec3 up;

// (in whole numbers: a sum of fractions leaves straight lines through the noise far from the world's middle)
float h2(vec2 p) {
	uvec2 u = uvec2(ivec2(floor(p)));
	uint n = u.x * 1597334673u ^ u.y * 3812015801u;
	n = (n ^ (n >> 15u)) * 2246822519u;
	n = (n ^ (n >> 13u)) * 3266489917u;
	return float((n ^ (n >> 16u)) & 0xffffffu) / 16777216.0;
}

float soft(vec2 p) {
	vec2 i = floor(p);
	vec2 f = p - i;
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1.0, 0.0)), f.x), mix(h2(i + vec2(0.0, 1.0)), h2(i + vec2(1.0)), f.x), f.y);
}

// How deep a hoof has gone in at p (0..1): in every square of 0.36 m one cloven print may be, turned as the beast stood.
float hoof(vec2 p, float much) {
	float deep = 0.0;
	vec2 cell = floor(p / 0.36);
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 c = cell + vec2(float(i), float(j));
			float u = h2(c + 31.0);
			if (u > much) {
				continue;
			}
			vec2 d = p - (c + 0.2 + 0.6 * vec2(h2(c + 7.0), h2(c + 13.0))) * 0.36;
			float a = (h2(c + 19.0) - 0.5) * 2.2;
			d = vec2(cos(a) * d.x - sin(a) * d.y, sin(a) * d.x + cos(a) * d.y);
			float size = mix(0.85, 1.35, h2(c + 23.0));
			d.x = abs(d.x) - 0.027 * size;                       // the two halves of it
			deep = max(deep, 1.0 - smoothstep(0.55, 1.0, length(d / (vec2(0.022, 0.052) * size))));
		}
	}
	return deep;
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	up = normalize(mat3(MODEL_MATRIX) * NORMAL);
	vec4 v = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	float len = max(length(v.xyz), 0.001);
	v.xyz *= 1.0 - min(NEAR_M, len * 0.05) / len;
	POSITION = PROJECTION_MATRIX * v;
}

void fragment() {
	vec2 q = (floor(at.xz * 16.0) + 0.5) / 16.0;
	float px = length(fwidth(at.xz));
	float near = 1.0 - smoothstep(0.03, 0.12, px);
	float ragged = (soft(q * 1.7) - 0.5) * 0.55 + (soft(q * 5.3 + 9.0) - 0.5) * 0.35 + (h2(q * 16.0) - 0.5) * 0.16 * near;
	float rim = UV.x - ragged;
	if (rim < 0.0) {
		discard;
	}
	float wet = 1.0 - smoothstep(0.15, 2.1, UV.y + (soft(q * 1.1 + 5.0) - 0.5) * 1.5);
	vec3 c = earth * mix(0.84, 1.14, soft(q * 0.9 + 17.0));
	c *= mix(0.80, 1.0, smoothstep(0.0, 0.22, rim));                         // damp and dark under the turf's rim
	float grain = h2(q * 16.0 + 71.0);
	c *= mix(1.0, 0.92 + 0.16 * grain, near);
	c = mix(c, vec3(dot(c, vec3(0.34))) * 1.9, step(0.985, grain) * near * 0.7 * (1.0 - wet));      // a pebble
	c *= mix(1.0, 0.40, wet);
	// Hooves: dark and deep, a lip of pressed mud round them, water standing in those by the shore.
	float clear = 1.0 - smoothstep(0.008, 0.03, px);
	float rough = mix(1.0, 0.62, wet);
	vec3 n = up;
	if (clear > 0.0 && UV.y < 3.5) {
		vec2 f = (floor(at.xz * 96.0) + 0.5) / 96.0;
		float much = mix(0.10, 0.62, wet) * smoothstep(0.15, 0.5, rim);
		float d0 = hoof(f, much);
		float dx = hoof(f + vec2(0.0104, 0.0), much) - d0;
		float dz = hoof(f + vec2(0.0, 0.0104), much) - d0;
		n = normalize(up + vec3(dx, 0.0, dz) * 0.55 * clear);
		c *= mix(1.0, 0.55, d0 * clear);
		rough = mix(rough, 0.12, d0 * clear * smoothstep(0.55, 0.9, wet));
	}
	float shine = smoothstep(0.62, 1.0, wet) * smoothstep(0.45, 0.7, soft(q * 2.3 + 41.0));      // wet film in the hollows at the very edge
	rough = mix(rough, 0.24, shine);
	ALBEDO = c;
	ROUGHNESS = rough;
	SPECULAR = mix(0.1, 0.5, wet);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
}
