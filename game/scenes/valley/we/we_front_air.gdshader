shader_type spatial;
// Weather that stands in the land and is read from afar (WeFrontAir): a wide deck with a torn top and a flat dark underside, and what
// falls from it, as a few upright sheets one behind another across its way, and one level sheet under it for whoever stands below. Each
// sheet is crossed once and reads a small tiling noise: no march, no grain. Sheets lie in the front's own frame: s = metres behind its
// face, w = metres along it. What is along it hangs on the land, so that a front that comes on slides over nothing.
render_mode unshaded, cull_front, depth_test_disabled, depth_draw_never, blend_mix, shadows_disabled, fog_disabled;

global uniform vec3 sky_horizon;
global uniform vec3 sky_zenith;
global uniform vec3 sun_dir;                  // toward the sun

uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D noise_tex : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform vec4 tint : source_color = vec4(0.5, 0.55, 0.6, 1.0);      // a = how solid it is now
uniform vec4 foot_tint : source_color = vec4(0.7, 0.6, 0.45, 0.0); // the dust it drives before it: a = how much
uniform vec2 into = vec2(0.0, 1.0);           // the flat unit vector from the eye's side into it (x, z)
uniform vec3 face = vec3(0.0);                // where its face stands: s = 0 and w = 0; y = the ground there
uniform vec4 body = vec4(150.0, 420.0, 900.0, 1400.0);   // underside and top over the ground, how deep, half as wide (m)
uniform vec4 fall = vec4(0.8, 0.35, 1.0, 0.0);           // how much falls, its slant, how streaked (rain 1, snow 0), how far it rolls (sand)

uniform float flicker = 0.0;                  // lightning within it: 0 none, 1 a thunderstorm

varying vec3 at;

const int SHEETS = 6;

float n2(vec2 p) {
	return textureLod(noise_tex, p, 0.0).r;
}

vec3 lin(vec3 c) {
	return pow(max(c, vec3(0.0)), vec3(2.2));
}

// Lightning somewhere in the cloud, seen from without: a place along it glows for a moment, every few seconds or not.
float glow_at(float w) {
	float turn = floor(TIME / 2.7);
	float h = fract(sin(turn * 12.9898) * 43758.5453);
	if (flicker <= 0.0 || h < 0.45) {
		return 0.0;
	}
	float since = fract(TIME / 2.7) * 2.7;
	float off = (w - (fract(h * 17.0) - 0.5) * 1.3 * body.w) / 330.0;
	return flicker * smoothstep(0.0, 0.05, since) * exp(-since * 6.0) * exp(-off * off);
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 eye = CAMERA_POSITION_WORLD;
	vec3 rd = normalize(at - eye);
	vec2 side = vec2(-into.y, into.x);
	float d = texture(depth_tex, SCREEN_UV).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec4 seen = INV_PROJECTION_MATRIX * vec4(vec3(SCREEN_UV, d) * 2.0 - 1.0, 1.0);
	bool open = d >= 0.999999;
#else
	vec4 seen = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, d, 1.0);
	bool open = d <= 0.000001;
#endif
	float thing = open ? 1000000.0 : length(seen.xyz / seen.w);

	float s0 = dot(eye.xz - face.xz, into);
	float w0 = dot(eye.xz - face.xz, side);
	float along0 = dot(eye.xz, side);         // the same, hung on the land
	float ds = dot(rd.xz, into);
	ds = abs(ds) < 0.0001 ? 0.0001 : ds;
	float dw = dot(rd.xz, side);

	vec3 hor = lin(sky_horizon);
	vec3 zen = lin(sky_zenith);
	float day = dot(mix(hor, zen, 0.3), vec3(0.2126, 0.7152, 0.0722));
	vec3 air = mix(vec3(day), mix(hor, zen, 0.35), 0.55);
	float up_sun = smoothstep(-0.06, 0.35, sun_dir.y);
	// The sun behind the eye lights its face; the sun behind it leaves it black with a bright edge.
	float faced = clamp(dot(-into, normalize(sun_dir.xz + vec2(0.0001))) * 0.5 + 0.5, 0.0, 1.0);
	float t_under = 1000000000.0;
	float under_y = face.y + body.x;
	if (body.x > 1.0 && (under_y - eye.y) * rd.y > 0.0) {
		t_under = (under_y - eye.y) / rd.y;
	}

	vec3 col = vec3(0.0);
	float a = 0.0;
	bool level_done = t_under > 100000.0;
	for (int k = 0; k <= SHEETS; k++) {
		int i = ds > 0.0 ? k : SHEETS - 1 - k;      // the nearest first: what is hidden is not reckoned
		float t = 1000000000.0;
		float share = float(i) / float(SHEETS - 1);
		float s = share * share * body.z * 0.85 + share * 60.0;
		if (k < SHEETS) {
			t = (s - s0) / ds;
		}
		if (!level_done && t > t_under) {
			// The underside: rolls of cloud across its way, darkest well inside, paling to its rim.
			level_done = true;
			if (t_under < thing) {
				float us = s0 + ds * t_under;
				float uw = w0 + dw * t_under;
				float roll = n2(vec2((along0 + dw * t_under) / 1900.0, us / 620.0)) * 0.65 + n2(vec2((along0 + dw * t_under) / 520.0, us / 210.0)) * 0.35;
				float rim = us + (roll - 0.5) * 150.0;
				float ua = smoothstep(-10.0, 90.0, rim) * (1.0 - smoothstep(body.z, body.z * 3.5, us)) * (1.0 - smoothstep(0.62, 1.0, abs(uw) / body.w + (roll - 0.5) * 0.3));
				vec3 uc = tint.rgb * air * mix(0.62, 0.34, smoothstep(0.0, 260.0, rim)) * (0.72 + 0.56 * roll);
				uc += vec3(0.62, 0.70, 0.95) * glow_at(uw) * (0.15 + 0.5 * roll);
				uc = mix(uc, hor, (1.0 - exp(-t_under / 7000.0)) * 0.8 + 0.22 * smoothstep(300.0, 1400.0, us));
				col += uc * ua * (1.0 - a);
				a += (1.0 - a) * ua;
			}
		}
		if (a > 0.985) {
			break;
		}
		if (k == SHEETS || t <= 2.0) {
			continue;
		}
		float before = clamp((thing - t) / 40.0 + 0.5, 0.0, 1.0);
		if (before <= 0.0) {
			continue;
		}
		float w = w0 + dw * t;
		float along = along0 + dw * t;
		float y = eye.y + rd.y * t - face.y;
		if (y < -90.0 || y > body.y * 1.35 + 90.0 || abs(w) > body.w * 1.4) {
			continue;
		}
		float fi = float(i);
		float big = n2(vec2(along / 2600.0, fi * 0.173 + 0.07));
		float wisp = n2(vec2(along / 640.0 + fi * 0.31, y / 420.0 + TIME * 0.0015));
		float fine = n2(vec2(along / 170.0 - fi * 0.21, y / 130.0 - TIME * 0.003 * (1.0 + fall.w * 6.0)));
		float torn = wisp * 0.64 + fine * 0.36;
		float wide = 1.0 - smoothstep(0.60, 1.0, abs(w) / body.w + (big - 0.5) * 0.5 + (torn - 0.5) * 0.25);
		if (wide <= 0.0) {
			continue;
		}
		// The deck: its face is a low shelf, it towers farther in.
		// Toward its ends it thins out and sinks: no side of it is ever a wall.
		float end = abs(w) / body.w;
		float high = mix(body.x, body.y, (0.30 + 0.70 * smoothstep(0.0, 0.5, share)) * (0.45 + 0.95 * big) * (1.0 - 0.85 * end * end));
		float low = body.x < 1.0 ? 0.0 : body.x + (n2(vec2(along / 780.0, fi * 0.29 + 0.4)) - 0.5) * 90.0;      // no two rolls of it hang level
		float top = 1.0 - smoothstep(-70.0, 45.0, y - high + (0.5 - torn) * (high - body.x + 40.0) * 0.9);
		float bottom = body.x < 1.0 ? smoothstep(-60.0, -20.0, y) : smoothstep(-34.0, 26.0, y - low + (torn - 0.5) * 60.0);
		float deck = top * bottom;
		// What falls: shafts with light between them, in strands for rain and soft for snow.
		float drops = 0.0;
		if (body.x > 1.0 && i > 0) {
			float lean = along + (y - body.x) * fall.y;
			float shaft = smoothstep(0.30, 0.66, n2(vec2(lean / 1500.0 + fi * 0.27, fi * 0.41 + TIME * 0.0008)));
			float strand = n2(vec2(lean / 120.0 + fi * 0.13, y / 1500.0 + TIME * 0.05)) * 0.6 + n2(vec2(lean / 38.0, y / 900.0 + TIME * 0.08)) * 0.4;
			strand = mix(0.75, 0.5 + 0.6 * smoothstep(0.25, 0.75, strand), fall.z * smoothstep(80.0, 300.0, t));
			drops = fall.x * (0.30 + 0.70 * shaft) * strand * (1.0 - smoothstep(0.0, 70.0, y - low)) * mix(1.0, 0.6, smoothstep(0.6, 1.0, y / body.x)) * smoothstep(-90.0, -30.0, y);
		}
		if (t < t_under && t_under < 100000.0) {
			// Each sheet comes out of the underside by degrees: cut off there it drew a level line overhead.
			float under = mix(1.0, smoothstep(0.0, 75.0, body.x - y), smoothstep(30.0, 110.0, s));
			deck *= under;
			drops *= under;
		}
		float sa = clamp(max(deck * 0.94, drops), 0.0, 1.0) * wide * before;
		sa *= smoothstep(6.0, 90.0, t);                       // the sheet he goes through is not seen as one
		if (sa <= 0.002) {
			continue;
		}
		// Light: the top and the billows take the sky and the sun, the foot is in its own shade; rain has the light of what is behind it.
		float lift = clamp((y - body.x) / max(body.y - body.x, 1.0), 0.0, 1.0);
		float lit = mix(0.42, 0.95, pow(lift, 0.8)) + (torn - 0.5) * 0.7 * (0.3 + lift);
		lit += up_sun * faced * (0.12 + 0.55 * lift) * (0.5 + torn);
		lit += up_sun * (1.0 - faced) * smoothstep(0.55, 0.05, abs(top - 0.5)) * 0.5 * deck;       // the bright edge
		vec3 c = tint.rgb * air * max(lit, 0.16);
		vec3 rc = tint.rgb * air * mix(0.95, 0.40, smoothstep(0.0, 0.9, y / max(body.x, 1.0))) * (0.85 + 0.3 * torn);      // dark under the deck, paler down where light comes in from the sides
		rc = mix(rc, hor, 0.05 + 0.09 * (1.0 - faced));
		c += vec3(0.62, 0.70, 0.95) * glow_at(w) * (0.10 + 0.75 * torn) * (1.0 - 0.6 * lift);
		c = mix(rc, c, clamp(deck / max(max(deck, drops), 0.001), 0.0, 1.0));
		if (body.x > 1.0) {
			c = mix(c, hor, 0.16 * smoothstep(45.0, 0.0, abs(y - low + 12.0)) * (1.0 - share) * (1.0 - share) * up_sun);     // light under its edge
		}
		// The dust it drives before it.
		if (foot_tint.a > 0.0 && i < 3) {
			float dust = foot_tint.a * (1.0 - smoothstep(10.0, 95.0, y + (0.5 - torn) * 90.0)) * smoothstep(-60.0, -10.0, y) * wide * before;
			c = mix(c, foot_tint.rgb * air * (0.75 + 0.5 * torn), dust / max(dust + sa * (1.0 - dust), 0.001));
			sa = max(sa, dust * smoothstep(6.0, 90.0, t));
		}
		c = mix(c, hor, (1.0 - exp(-t / 7000.0)) * 0.8);                                         // and the air between
		col += c * sa * (1.0 - a);
		a += (1.0 - a) * sa;
	}
	if (a <= 0.003) {
		discard;
	}
	ALBEDO = col / a;
	ALPHA = clamp(a * tint.a, 0.0, 1.0);
}
