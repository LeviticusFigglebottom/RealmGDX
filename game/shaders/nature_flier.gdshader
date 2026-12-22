shader_type spatial;
// The small life of the air (GroundCarpet's "fly_" kinds): butterflies, bees, dragonflies, moths, fireflies, and what the
// wind carries: thistledown, petals, leaves, wisps, sparks of old fire. Each is one instance with a home on the ground;
// where it is now is a pure function of TIME, so nothing is simulated and nothing is kept.
// INSTANCE_CUSTOM = (hue 0..1, how high, how far it strays, its own number). UV.x = wing (0 body, -1 / 1 wing tips), UV.y = up the thing.
render_mode cull_disabled, diffuse_lambert, specular_disabled;

global uniform vec4 wind;
global uniform float sky_night;

uniform float calm = 1.0;                     // 0 in rain and storm: the small fliers keep under leaves
instance uniform int style = 0;               // 0 butterfly 1 bee 2 dragonfly 3 moth 4 firefly 5 down 6 petal 7 leaf 8 wisp 9 spark 10 frog 11 fish

varying vec3 tint;
varying float glow;

vec3 pal(float h, int s) {
	if (s == 0) {
		return h < 0.22 ? vec3(0.95, 0.75, 0.12) : (h < 0.42 ? vec3(0.92, 0.90, 0.84) : (h < 0.62 ? vec3(0.90, 0.32, 0.06) : (h < 0.82 ? vec3(0.22, 0.38, 0.90) : vec3(0.62, 0.20, 0.62))));
	}
	if (s == 1) { return vec3(0.62, 0.36, 0.05); }
	if (s == 2) { return h < 0.5 ? vec3(0.05, 0.42, 0.62) : vec3(0.42, 0.10, 0.08); }
	if (s == 3) { return mix(vec3(0.62, 0.54, 0.40), vec3(0.42, 0.38, 0.34), h); }
	if (s == 4) { return vec3(0.72, 1.0, 0.22); }
	if (s == 5) { return vec3(0.95, 0.94, 0.88); }
	if (s == 6) { return mix(vec3(0.95, 0.55, 0.68), vec3(1.0, 0.84, 0.90), h); }
	if (s == 7) { return h < 0.4 ? vec3(0.62, 0.36, 0.07) : (h < 0.7 ? vec3(0.50, 0.16, 0.05) : vec3(0.34, 0.42, 0.10)); }
	if (s == 8) { return mix(vec3(0.35, 0.85, 1.0), vec3(0.75, 0.62, 1.0), h); }
	if (s == 10) { return mix(vec3(0.20, 0.34, 0.08), vec3(0.34, 0.26, 0.10), h); }
	if (s == 11) { return h < 0.3 ? vec3(0.75, 0.26, 0.08) : vec3(0.07, 0.10, 0.09); }
	return vec3(1.0, 0.40, 0.10);
}

void vertex() {
	float rnd = INSTANCE_CUSTOM.a;
	float high = INSTANCE_CUSTOM.g;
	float stray = INSTANCE_CUSTOM.b;
	vec3 home = MODEL_MATRIX[3].xyz;
	float t = TIME + rnd * 97.0;
	vec3 off = vec3(0.0);
	vec3 way = vec3(1.0, 0.0, 0.0);
	float beat = 0.0;
	float show = 1.0;
	float day = 1.0 - smoothstep(0.25, 0.6, sky_night);
	float night = smoothstep(0.35, 0.75, sky_night);
	if (style <= 4) {
		float sp = style == 1 ? 1.5 : (style == 2 ? 1.1 : (style == 0 ? 0.62 : 0.5));
		float a = t * sp;
		vec3 p0 = vec3(sin(a * 0.71 + rnd * 9.0) + 0.45 * sin(a * 1.93), 0.5 * sin(a * 1.37 + rnd * 5.0) + 0.28 * sin(a * 3.1), cos(a * 0.83 + rnd * 7.0) + 0.45 * cos(a * 2.11));
		float a2 = a + 0.06;
		vec3 p1 = vec3(sin(a2 * 0.71 + rnd * 9.0) + 0.45 * sin(a2 * 1.93), 0.5 * sin(a2 * 1.37 + rnd * 5.0) + 0.28 * sin(a2 * 3.1), cos(a2 * 0.83 + rnd * 7.0) + 0.45 * cos(a2 * 2.11));
		off = p0 * vec3(stray, high * 0.5, stray) + vec3(0.0, high, 0.0);
		way = p1 - p0;
		if (style == 2) {                                  // a dragonfly hangs, then is somewhere else
			float k = floor(t * 0.7);
			float f = smoothstep(0.62, 0.92, fract(t * 0.7));
			vec2 h0 = fract(sin(vec2(k, k + 1.0) * 12.9898 + rnd * 50.0) * 43758.5) - 0.5;
			vec2 h1 = fract(sin(vec2(k, k + 1.0) * 78.233 + rnd * 31.0) * 24634.6) - 0.5;
			off = vec3(mix(h0.x, h0.y, f) * stray * 2.4, high + 0.08 * sin(t * 9.0), mix(h1.x, h1.y, f) * stray * 2.4);
			way = vec3(h0.y - h0.x, 0.0, h1.y - h1.x);
		}
		beat = style == 0 ? sin(t * 13.0 + sin(t * 1.7) * 3.0) * 0.95 : (style == 3 ? sin(t * 26.0) : sin(t * 90.0) * 0.7);
		show = style <= 2 ? step(rnd, day * calm) : step(rnd, night * (0.3 + 0.7 * calm));
	} else if (style == 10) {
		// A frog sits, then hops to its next stone, and back again by a round of four.
		float n4 = floor(t * 0.28);
		float f4 = fract(t * 0.28);
		float a0 = mod(n4, 4.0) * 1.571 + rnd * 6.283;
		float a1 = a0 + 1.571;
		float j = smoothstep(0.86, 0.98, f4);
		vec2 p0 = vec2(cos(a0), sin(a0)) * stray;
		vec2 p1 = vec2(cos(a1), sin(a1)) * stray;
		off = vec3(mix(p0.x, p1.x, j), 0.26 * 4.0 * j * (1.0 - j), mix(p0.y, p1.y, j));
		way = vec3(p1.x - p0.x, 0.0, p1.y - p0.y);
	} else if (style == 11) {
		float w4 = t * (0.22 + 0.2 * rnd);
		off = vec3(cos(w4 + rnd * 9.0) * stray, 0.0, sin(w4 * 1.0 + rnd * 9.0) * stray * 0.8);
		way = vec3(-sin(w4 + rnd * 9.0) + 0.16 * sin(t * 6.0), 0.0, cos(w4 + rnd * 9.0) * 0.8);
	} else {
		// Carried things: down the wind in long breaths, sinking (or, for down, wisps and sparks, rising), then gone.
		float life = style == 7 ? 0.085 : (style == 6 ? 0.075 : (style == 9 ? 0.16 : 0.045));
		float f = fract(t * life);
		float fall = style == 5 ? 0.25 + 0.9 * f : (style == 8 ? 0.35 + 0.30 * sin(t * 0.5) : (style == 9 ? f * 1.6 : 1.0 - f));
		vec2 sway = vec2(sin(t * 1.3 + rnd * 20.0), cos(t * 1.1 + rnd * 13.0)) * (style == 7 ? 0.55 : 0.35);
		float gone = style == 8 ? 0.0 : (f - 0.5) * stray * (0.5 + wind.z);
		off = vec3(wind.x * gone + sway.x, max(high * fall, 0.03), wind.y * gone + sway.y);
		if (style == 8) {
			off.xz += vec2(sin(t * 0.21 + rnd * 9.0), cos(t * 0.17 + rnd * 5.0)) * stray;
		}
		way = vec3(cos(t * 1.7), 0.35 * sin(t * 2.3), sin(t * 1.7));
		float edge = smoothstep(0.0, 0.08, f) * (1.0 - smoothstep(0.92, 1.0, f));
		show = style == 8 ? smoothstep(rnd * 0.7, rnd * 0.7 + 0.2, night) : edge * (style == 5 ? step(rnd, calm) : 1.0);
		beat = style == 5 || style == 8 ? 0.0 : sin(t * 2.9) * 0.8;
	}
	float dist = distance(home, CAMERA_POSITION_WORLD);
	show *= 1.0 - smoothstep(mix(66.0, 40.0, rnd) * 0.8, mix(66.0, 40.0, rnd), dist);
	vec3 fw = normalize(vec3(way.x, way.y * 0.4, way.z) + vec3(0.0001, 0.0, 0.0));
	vec3 rt = normalize(cross(vec3(0.0, 1.0, 0.0), fw));
	vec3 up = cross(fw, rt);
	float lift = abs(UV.x) * beat;
	vec3 local = VERTEX;
	float c = cos(lift);
	float s = sin(lift);
	local = vec3(local.x * c, local.y + abs(local.x) * s, local.z);
	float size = length(MODEL_MATRIX[0].xyz);
	vec3 wp = home + off + (rt * local.x + up * local.y + fw * local.z) * size * show;
	if (style == 4 || style == 8 || style == 9 || style == 5) {     // points of light and down face the lens
		vec3 vr = INV_VIEW_MATRIX[0].xyz;
		vec3 vu = INV_VIEW_MATRIX[1].xyz;
		wp = home + off + (vr * VERTEX.x + vu * VERTEX.z) * size * show * (style == 5 ? 1.0 : 0.8);
	}
	VERTEX = (inverse(MODEL_MATRIX) * vec4(wp, 1.0)).xyz;
	tint = pal(INSTANCE_CUSTOM.r, style) * mix(vec3(1.0), COLOR.rgb, style <= 3 ? 1.0 : 0.0);
	glow = 0.0;
	if (style == 4) {
		glow = 5.0 * pow(0.5 + 0.5 * sin(t * (1.4 + rnd)), 4.0);
	} else if (style == 8) {
		glow = 2.2 + 0.8 * sin(t * 1.3);
	} else if (style == 9) {
		glow = 3.0;
	}
	vec3 nm = normalize(up + vec3(0.0, 0.6, 0.0));
	NORMAL = normalize(inverse(mat3(MODEL_MATRIX)) * nm);
}

void fragment() {
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	ALBEDO = tint * 0.62;
	EMISSION = tint * glow;
	BACKLIGHT = tint * 0.25;
	ROUGHNESS = 0.9;
}
