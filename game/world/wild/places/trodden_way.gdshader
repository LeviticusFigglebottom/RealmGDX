shader_type spatial;
// The trodden way to a place (PlaceSigns): half-metre pieces that lie with the slope. How far each corner is from the middle of the way
// comes in INSTANCE_CUSTOM (metres; x0z0, x1z0, x0z1, x1z1), so the way has one edge over all its pieces, in the ground's own grain of a
// sixteenth of a metre: tongues of turf, tufts left standing, stones thrown to the side, the middle worn paler.
render_mode specular_disabled, cull_back;
uniform float half_m = 0.6;
varying vec2 wp;
varying flat vec4 off;
varying vec2 at;

float h2(vec2 p) {
	p -= 1024.0 * floor(p / 1024.0);
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	ivec2 c = ivec2(i);
	return mix(mix(h2(vec2(c)), h2(vec2(c + ivec2(1, 0))), f.x), mix(h2(vec2(c + ivec2(0, 1))), h2(vec2(c + ivec2(1, 1))), f.x), f.y);
}

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	off = INSTANCE_CUSTOM;
	at = VERTEX.xz * 2.0 + 0.5;
	// The ground is not flat between its corners: the way is drawn a few centimetres nearer to the eye, along its own sight line.
	vec3 v = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float d = max(length(v), 0.1);
	v *= 1.0 - min(0.035 + 0.004 * d, d * 0.2) / d;
	POSITION = PROJECTION_MATRIX * vec4(v, 1.0);
}

void fragment() {
	vec2 w = fwidth(wp);
	float px = max(w.x, w.y);
	float near = 1.0 - smoothstep(0.04, 0.2, px);
	vec2 cell = floor(wp * 16.0 + 0.002);
	vec2 q = mix(wp, (cell + 0.5) / 16.0, near);
	vec2 f = clamp(at + (q - wp) * 2.0, 0.0, 1.0);
	float d = mix(mix(off.x, off.y, f.x), mix(off.z, off.w, f.x), f.y);
	float reach = half_m + (vnoise(q * 0.9 + 3.0) - 0.5) * 0.5 + (vnoise(q * 3.7 - 11.0) - 0.5) * 0.36 * near + (h2(floor(cell * 0.5)) - 0.5) * 0.2 * near;
	float inside = (reach - d) / half_m;                    // 0 at its edge, 1 in its middle
	if (inside < 0.0) {
		discard;
	}
	// Where fewer feet fall the turf holds on in tufts.
	float tuft = vnoise(q * 1.3 + 37.0) * 0.65 + vnoise(q * 5.3 + 5.0) * 0.35;
	if (near > 0.0 && tuft > 0.62 + inside * 0.34 + (1.0 - near) * 0.4) {
		discard;
	}
	vec3 earth = COLOR.rgb;
	earth *= 0.80 + 0.26 * smoothstep(0.1, 0.8, inside);    // damp under the grass, dusty where it is walked
	earth *= 0.90 + 0.20 * vnoise(q * 0.8 + 9.0);
	earth *= 1.0 + near * ((vnoise(q * 4.7 + 21.0) - 0.5) * 0.22 + (h2(cell + 7.0) - 0.5) * 0.10);
	// Small stones, more of them beside the feet than under them.
	vec2 c = floor(cell / 5.0);
	vec2 l = cell - c * 5.0 - floor(vec2(h2(c + 3.1), h2(c + 5.7)) * 3.0);
	float size = 1.0 + step(0.6, h2(c + 17.0));
	float stone = step(h2(c + 29.0), mix(0.34, 0.08, clamp(inside, 0.0, 1.0))) * step(0.0, l.x) * step(0.0, l.y) * step(l.x, size) * step(l.y, 1.0);
	float grey = dot(earth, vec3(0.3, 0.5, 0.2));
	earth = mix(earth, vec3(grey) * (0.75 + 0.75 * h2(c + 41.0)), stone * near * 0.85);
	ALBEDO = earth;
	ROUGHNESS = 1.0;
}
