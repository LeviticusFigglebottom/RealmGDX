shader_type spatial;
// Lit windows and lanterns: unshaded, brighter at night so they bloom.
// A window (UV.y = VoxelPalette.Surface.PANE) is leaded here, not in voxels: thin cames in lozenges, each quarry of
// glass a shade of its own. A voxel is 6 cm; a came drawn in voxels made a chequerboard of every light.
render_mode unshaded;

uniform vec3 tint = vec3(1.0);
uniform float energy = 1.0;              // 1 by day, VoxelOverworld.NIGHT_GLOW_ENERGY at night

// 1 = broad day, 0 = night (and for whoever does not set it): by day nobody burns oil. Lamp glass that is no leaded pane
// (the warm yellows: green over 0.6 of red, blue well under) keeps `day_pane` of its light; coals, flames, fungus and
// crystal burn as they are. The leaded panes have their own day below.
uniform float day = 0.0;
uniform float day_pane = 0.22;

uniform vec4 within[4];                  // the local cameras under a roof: where, and how far in (VoxelOverworld._within_step)
uniform float within_far[4];             // and how far off a pane of the room he is in can be

const float PANE = 13.0;
const vec2 QUARRY = vec2(0.125, 0.17);   // a lozenge, metres across and high
const float CAME = 0.0065;               // half a came's width, metres
const vec3 LEAD = vec3(0.030, 0.027, 0.024);

varying vec3 at;
varying flat float glazed;
varying flat float side;                  // which side of the pane this face is (PaneSides): 1 the room's, 0 the street's, -1 nobody said
varying flat vec3 face;

void vertex() {
	at = VERTEX;
	face = abs(NORMAL);
	glazed = abs(UV.y - PANE) < 0.5 ? 1.0 : 0.0;
	side = UV.y > PANE + 0.1 ? 1.0 : (UV.y < PANE - 0.1 ? 0.0 : -1.0);
}

void fragment() {
	vec3 lit = COLOR.rgb * tint * energy;
	vec3 dir = reflect(-normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz), normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz));
	if (glazed > 0.5 && face.y < 0.5) {
		vec2 p = vec2(face.x > face.z ? at.z : at.x, at.y) / QUARRY;
		vec2 q = vec2(p.x + p.y, p.x - p.y);                      // whole numbers lie on the cames
		vec2 d = abs(fract(q + 0.5) - 0.5);
		float across = QUARRY.x * QUARRY.y / length(QUARRY);     // one unit of q, metres square to a came
		vec2 w = max(fwidth(q), vec2(1e-5));
		float half_w = CAME / across;
		// The came covers its true share of the pixel, so far off the leading becomes a slight dimming and never shimmers.
		vec2 cover = clamp((half_w - d) / w + 0.5, 0.0, 1.0) * min(vec2(1.0), 2.0 * half_w / w + step(w, vec2(2.0 * half_w)));
		vec3 eye = CAMERA_POSITION_WORLD;
		vec3 spot = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
		float inside = max(side, 0.0);
		for (int i = 0; i < 4 && side < 0.0; i++) {
			inside = max(inside, within[i].w * step(distance(within[i].xyz, eye), 3.0) * (1.0 - smoothstep(within_far[i], within_far[i] + 3.0, distance(spot, eye))));      // (VoxelOverworld.pane_within has the same)
		}
		// From outside the leading is seen from across a square; past that a window is one calm dark pane.
		float far = smoothstep(mix(0.14, 0.35, inside), mix(0.30, 0.9, inside), max(w.x, w.y));
		float came = mix(max(cover.x, cover.y), 4.0 * half_w, far);
		vec2 id = floor(q);
		float n = fract(sin(dot(id, vec2(12.9898, 78.233)) + dot(floor(at.xz * 0.5), vec2(3.1, 7.7))) * 43758.5453);
		lit *= mix(0.90 + 0.16 * n, 0.98, far) * mix(vec3(1.0), vec3(0.97, 1.0, 0.93), step(0.8, n) * (1.0 - far));
		// By day nobody burns a candle behind glass: it holds the dim of the room and a pale piece of the sky, each quarry
		// set a little askew and so of another brightness; the light comes up in it as the evening does.
		float dusk = smoothstep(1.02, 1.45, energy);
		float sky = clamp(0.35 + 0.5 * dir.y + 0.45 * (n - 0.5) * (1.0 - far), 0.0, 1.0);
		vec3 daylit = mix(vec3(0.018, 0.021, 0.024), vec3(0.17, 0.215, 0.26), sky * sky) + COLOR.rgb * 0.010;
		// The light behind it is a candle's, not a white sheet: amber, each window's its own strength, fuller toward the sill.
		float room = fract(sin(dot(floor(at.xz * 0.4 + 0.2) + floor(at.y * 0.4) * 7.0, vec2(41.3, 17.9))) * 9341.7);
		vec3 candle = lit * vec3(0.86, 0.60, 0.33) * (0.62 + 0.34 * room) * (1.06 - 0.16 * fract(at.y * 0.4));
		vec3 from_out = mix(daylit * tint, candle, dusk);
		// From the room: the sky itself by day, the brightest thing there, fading with the evening; at night a black pane
		// with the lamp caught faintly in a few of its quarries.
		if (inside > 0.0) {
			float eve = clamp((energy - 1.0) / 0.6, 0.0, 1.0);
			float high = fract(at.y * 0.5);
			vec3 pale = mix(vec3(0.56, 0.50, 0.40), vec3(0.44, 0.55, 0.66), smoothstep(-0.25, 0.35, -dir.y + 0.4 * (high - 0.5)));
			pale *= 0.60;
			pale *= 1.0 + 0.30 * (n - 0.5) * (1.0 - far);
			vec3 dark = vec3(0.012, 0.016, 0.026) + vec3(0.13, 0.085, 0.045) * smoothstep(0.80, 0.98, n) * smoothstep(0.02, 0.22, dir.y) * (1.0 - smoothstep(0.35, 0.6, dir.y));
			vec3 mid = vec3(0.26, 0.19, 0.21);
			vec3 view = eve < 0.5 ? mix(pale, mid, smoothstep(0.0, 0.5, eve)) : mix(mid, dark, smoothstep(0.5, 1.0, eve));
			from_out = mix(from_out, view * tint, inside);
		}
		lit = from_out;
		lit = mix(lit, LEAD * tint, came);
	} else {
		float r = max(COLOR.r, 0.0001);
		float lamp = smoothstep(0.50, 0.60, COLOR.g / r) * (1.0 - smoothstep(0.55, 0.75, COLOR.b / r));
		lit *= mix(1.0, day_pane, lamp * day);
	}
	ALBEDO = lit;
}
