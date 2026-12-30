shader_type spatial;
// The weather that stands over another land (WeLandCap): one box of air on whose way through the eye takes a few looks. The air is a
// flat bank, thick in its middle and nothing at its rim, torn by slow noise: no side of it is ever a line in the sky, and it lies
// among the trees, not on them like ice. It has the colour of the sky at that hour. Drawn on the inner faces, so that it is there
// for an eye that stands in it.
render_mode unshaded, cull_front, depth_test_disabled, depth_draw_never, blend_mix, shadows_disabled;

global uniform vec3 sky_horizon;
global uniform vec3 sky_zenith;
global uniform vec3 sun_dir;                  // toward the sun

uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec4 tint : source_color = vec4(0.85, 0.87, 0.87, 0.5);      // a = how solid it is now
uniform vec4 bank = vec4(0.0, 20.0, 0.016, 0.0);        // height of its middle, half its thickness (m), what a metre hides, what falls from it
uniform vec4 middle = vec4(0.0, 0.0, 260.0, 160.0);     // x, z, how far it reaches along x and z

uniform float strands = 0.0;                            // rain hangs in strands, snow does not

const int LOOKS = 18;

varying vec3 at;
varying flat vec3 mid;
varying flat vec3 half_m;

float h3(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.x + p.y) * p.z);
}

float vnoise3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1.0, 0.0, 0.0)), f.x), mix(h3(i + vec3(0.0, 1.0, 0.0)), h3(i + vec3(1.0, 1.0, 0.0)), f.x), f.y),
		mix(mix(h3(i + vec3(0.0, 0.0, 1.0)), h3(i + vec3(1.0, 0.0, 1.0)), f.x), mix(h3(i + vec3(0.0, 1.0, 1.0)), h3(i + vec3(1.0, 1.0, 1.0)), f.x), f.y), f.z);
}

// How thick the air is at p, 0..1.
float air(vec3 p) {
	vec2 out_xz = (p.xz - middle.xy) / middle.zw;
	float rim = dot(out_xz, out_xz);
	if (rim > 1.4) {
		return 0.0;
	}
	float up = (p.y - bank.x) / bank.y;
	vec3 q = p * vec3(0.016, 0.8 / bank.y, 0.016) + vec3(TIME * 0.012, 0.0, TIME * 0.005);
	float torn = vnoise3(q) * 0.58 + vnoise3(q * 2.7 + 11.0) * 0.28 + vnoise3(q * 6.9 - 5.0) * 0.14;
	float in_it = smoothstep(0.0, 0.75, 1.0 - rim - up * up + (torn - 0.55) * 1.9);
	// Under a deck the rain hangs in long soft folds down to the land.
	if (bank.w > 0.0 && up < 0.0) {
		float fold = vnoise3(vec3(p.x * 0.035 + p.y * 0.006, 3.0, p.z * 0.035));
		in_it = max(in_it, bank.w * smoothstep(0.35, 0.8, fold) * smoothstep(1.0, 0.45, rim));
	}
	return in_it;
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	mid = MODEL_MATRIX[3].xyz;                 // the box is not turned: its sides lie along the axes
	half_m = abs(VERTEX);
}

void fragment() {
	vec3 to = at - CAMERA_POSITION_WORLD;
	float far = length(to);
	vec3 rd = to / far;
	rd += (1.0 - step(0.00001, abs(rd))) * 0.00001;
	vec3 a = (mid - half_m - CAMERA_POSITION_WORLD) / rd;
	vec3 b = (mid + half_m - CAMERA_POSITION_WORLD) / rd;
	vec3 lo = min(a, b);
	float from = max(max(max(lo.x, lo.y), lo.z), 0.0);
	vec4 seen = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depth_tex, SCREEN_UV).r, 1.0);
	float thing = abs(seen.w) < 0.0000001 ? 1000000.0 : length(seen.xyz / seen.w);
	float to_m = min(far, thing);
	if (to_m <= from) {
		discard;
	}
	float pace = (to_m - from) / float(LOOKS);
	float t = from + pace * (0.25 + 0.5 * fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715)))));
	float thick = 0.0;
	float high = 0.0;
	float fallen = 0.0;       // the part of it that is rain or snow under the deck, and how far off that hangs
	float off = 0.0;
	for (int k = 0; k < LOOKS; k++) {
		vec3 p = CAMERA_POSITION_WORLD + rd * t;
		float d = air(p) * pace;
		thick += d;
		if (bank.w > 0.0) {
			float under = d * smoothstep(0.15, -0.7, (p.y - bank.x) / bank.y);
			fallen += under;
			off += under * t;
		}
		high += d * clamp((p.y - bank.x) / bank.y * 0.5 + 0.5, 0.0, 1.0);
		t += pace;
	}
	if (thick <= 0.001) {
		discard;
	}
	high /= thick;
	vec3 sky = mix(sky_horizon, sky_zenith, 0.18);
	float lit = mix(0.80, 1.12, high * smoothstep(-0.05, 0.4, sun_dir.y));      // the top of a bank is in the light, its foot is not
	lit *= mix(0.62, 1.0, smoothstep(-0.05, 0.30, sun_dir.y));      // and by dusk it is a grey among the violet, not a lamp
	ALBEDO = tint.rgb * mix(vec3(dot(sky, vec3(0.2126, 0.7152, 0.0722))), sky, 0.85) * lit;
	if (fallen > 0.001 && strands > 0.0) {
		// Rain a good way off is seen as a few strands that slant with the wind and run down, lighter than the deck where the light is
		// behind them. They come in clusters and have no edges; over one's own head there are none, there it is only grey.
		off /= fallen;
		vec3 p = CAMERA_POSITION_WORLD + rd * off;
		float across = dot(p.xz, normalize(vec2(-rd.z, rd.x))) + (p.y - bank.x) * 0.34;
		float down = p.y * 0.010 + TIME * 0.22;
		float strand = vnoise3(vec3(across * 0.085, down * 0.6, 7.0)) * 0.6 + vnoise3(vec3(across * 0.27, down, 19.0)) * 0.4;
		strand = smoothstep(0.22, 0.80, strand);
		float here = smoothstep(0.30, 0.62, vnoise3(vec3(across * 0.018, 5.0, TIME * 0.03)));
		float part = fallen / thick * bank.w / (bank.w + 0.1) * strands * smoothstep(110.0, 260.0, off) * here;
		float against = 0.5 + 0.5 * dot(normalize(rd.xz), normalize(sun_dir.xz + vec2(0.0001)));
		ALBEDO *= 1.0 + part * strand * (0.10 + 0.40 * against * smoothstep(-0.02, 0.25, sun_dir.y));
		thick *= mix(1.0, 0.62 + 0.76 * strand, part);
	}
	ALPHA = tint.a * (1.0 - exp(-bank.z * thick));
}
