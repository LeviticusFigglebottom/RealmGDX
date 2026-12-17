shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
// InteriorView: the third-person camera of a built place. Behind the hero (high 0) this drops only the post or beam
// that stands between the lens and the hero or his foe. Raised above a narrow passage (high 1) the lens is outside the
// room it looks into, and what comes between it and the fight goes too: everything above knee height nearer than the hero, and everything high (beams, hanging roots, the
// tops of near pillars) whose line of sight would end on the floor round him. Shadows are cast by the whole room.

uniform float high = 0.0;                // 0: behind him. 1: raised, looking down over the walls
uniform float cut = 0.0;                 // 0: whole walls. 1: cut away
uniform vec3 hero = vec3(0.0);           // the hero's feet
uniform vec3 foe = vec3(0.0);            // the chest of whoever he is locked on (or his own)
uniform vec2 room_lo = vec2(-1e6);       // the room he is in (x, z): what lies beyond it sinks into the dark
uniform vec2 room_hi = vec2(1e6);
uniform float ring = 5.0;                // metres of floor round him kept clear
uniform float glow = 0.0;

varying vec3 wp;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// 1 where p stands between the lens and a body whose chest is at `c`.
float between(vec3 p, vec3 lens, vec3 c) {
	vec3 d = c - lens;
	float len = length(d);
	d /= len;
	float t = dot(p - lens, d);
	float off = length(p - lens - d * t);
	return (1.0 - smoothstep(mix(0.45, 0.95, high), mix(0.75, 1.35, high), off)) * (1.0 - smoothstep(len - 0.5, len - 0.3, t));
}

float grain(vec2 p) {
	return fract(52.9829189 * fract(dot(floor(p), vec2(0.06711056, 0.00583715))));
}

void fragment() {
	if (cut > 0.0 && !IN_SHADOW_PASS) {
		vec3 lens = CAMERA_POSITION_WORLD;
		vec3 to_hero = hero + vec3(0.0, 0.9, 0.0) - lens;
		vec2 flat_dir = normalize(to_hero.xz + vec2(1e-5, 0.0));
		// How far in front of the hero, along the ground, this point is.
		float nearer = dot(hero.xz - wp.xz, flat_dir);
		float up = wp.y - hero.y;
		float a = smoothstep(0.55, 1.1, nearer) * step(0.45, up) * high;
		if (up > 0.15) {
			a = max(a, max(between(wp, lens, hero + vec3(0.0, 1.0, 0.0)), between(wp, lens, foe)));
		}
		if (up > 2.2 && lens.y > wp.y + 0.1) {
			vec3 ray = wp - lens;
			vec2 lands = lens.xz + ray.xz * ((lens.y - hero.y - 0.6) / max(-ray.y, 0.02));
			a = max(a, (1.0 - smoothstep(ring - 0.7, ring, length(lands - hero.xz))) * high);
		}
		if (a * cut > grain(FRAGCOORD.xy) * 0.98 + 0.01) {
			discard;
		}
	}
	vec2 out_by = max(max(room_lo - wp.xz, wp.xz - room_hi), vec2(0.0));
	float seen = mix(1.0, mix(1.0, 0.05, smoothstep(0.3, 1.8, length(out_by))), cut * high);
	ALBEDO = COLOR.rgb * (1.0 - glow) * seen;
	EMISSION = COLOR.rgb * glow * seen;
	ROUGHNESS = 0.94;
}
