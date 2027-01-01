// The body of every creature shader: creature.gdshader (solid) and creature_veil.gdshader (what one sees through; it
// defines VEIL). See creature.gdshader for how an animal and a herd are drawn.
//
// UV2.y = the surface kind (CreatureLibrary.KINDS) + how loose this point is (0 fast .. 0.98 free). What is loose moves of
// itself, each stuff in its own way (stir). CUSTOM0 (with `fine`): into the second bone's space, and that bone + its share.
//
// Kinds: 0 matte 1 coat 2 hair 3 leather 4 metal 5 eye 6 glow | 7 cloth 8 veil 9 slime 10 flame 11 water 12 leaf 13 scale
//        14 membrane 15 chitin 16 air 17 ember (brightens as it draws breath) 18 crystal 19 worn stone

#include "res://shaders/include/clouds.gdshaderinc"
#include "res://shaders/include/blood.gdshaderinc"

uniform sampler2DArray coats : source_color, filter_nearest_mipmap, repeat_disable;
uniform sampler2D clip_tex : filter_nearest, repeat_disable;
uniform bool crowd = false;
uniform int samples = 32;
uniform int loop_mask = 0;
uniform int hot_mask = 0;        // the clips in which an ember brightens ...
uniform int end_mask = 0;        // the clips it dies in: a while after such a one has ended the light goes out of its eyes, and of whatever glowed
uniform int draw_mask = 0;       // the clips that end in full glow, for the next to begin with
uniform int cool_mask = 0;       // the clips that begin in full glow and cool: what was drawn in goes out as fire
uniform int stone_whole = 0;     // the clips in which he is a thing of the hall, grey from head to foot ...
uniform int stone_comes = 0;     // ... in which that comes over him, from his raised hands down ...
uniform int stone_goes = 0;      // ... and in which he wakes out of it, from the head down
uniform float hot_peak = 1.0;    // ... till this far through them (where a blow lands), and dies down after
uniform float glow_energy = 1.7;
uniform vec3 blood : source_color = vec3(0.36, 0.05, 0.035);   // what this kind bleeds (Blood.colour_of)
uniform float rim = 0.0;         // how far the sky pales the edges that face it: a share of the light there is, never a glow
uniform bool crisp_cut = false;  // looks share a mesh: what a coat cuts is cut in the full picture, not only in its far mipmaps
uniform float eye_shine = 0.0;   // eyes give a little light back to whoever they look at
uniform bool fine = false;       // CUSTOM0 is there
uniform float span = 1.4;        // how tall it stands: a giant's cloak swings wide and slow, a sprite's quick
uniform float stirring = 1.0;    // how much of itself it moves
instance uniform float coat_layer = 0.0;
instance uniform vec3 tint = vec3(1.0);
instance uniform float fade = 0.0;
instance uniform vec4 wound0 = vec4(0.0);          // where it was cut, at rest; how long
instance uniform vec4 wound0_way = vec4(0.0);      // along the cut; how far it has run
instance uniform vec4 wound1 = vec4(0.0);          // where it was cut, at rest; how long
instance uniform vec4 wound1_way = vec4(0.0);      // along the cut; how far it has run
instance uniform vec4 wound2 = vec4(0.0);          // where it was cut, at rest; how long
instance uniform vec4 wound2_way = vec4(0.0);      // along the cut; how far it has run
instance uniform vec4 wound3 = vec4(0.0);          // where it was cut, at rest; how long
instance uniform vec4 wound3_way = vec4(0.0);      // along the cut; how far it has run
instance uniform vec4 wound4 = vec4(0.0);          // where it was cut, at rest; how long
instance uniform vec4 wound4_way = vec4(0.0);      // along the cut; how far it has run
instance uniform vec4 wound5 = vec4(0.0);          // where it was cut, at rest; how long
instance uniform vec4 wound5_way = vec4(0.0);      // along the cut; how far it has run

varying vec3 world_pos;
varying vec3 body_pos;           // metres from its own feet: patterns that ride the body, not the ground
varying flat float kind;
varying flat float layer;
varying flat vec3 tinted;
varying flat float ghost;                 // how far this one is faded for the lens (ActorFader)
varying float loose;
varying float heat;
varying flat float bloody;       // 0..1: how much of its hide is bloody
varying vec3 bind_pos;           // the hide before any pose: the stains do not swim
varying float gone;              // 0 alive .. 1 out
varying flat vec2 stone_line;     // (height, 1: he is stone above it, -1: below it, 0: nowhere)
varying flat float own;          // 0..1, its own number: no two in step
varying float v_sheen;
varying float v_spec;
varying float v_rough;
varying float v_through;

float h1(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

float vnoise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h1(i), h1(i + vec3(1, 0, 0)), f.x), mix(h1(i + vec3(0, 1, 0)), h1(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(h1(i + vec3(0, 0, 1)), h1(i + vec3(1, 0, 1)), f.x), mix(h1(i + vec3(0, 1, 1)), h1(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

// One wound of LordWounds: 2 the open flesh, 1 blood, a thread that runs down from it a little less; 0 the clean hide.
float cut_at(vec3 p, vec4 w, vec4 way) {
	float r = w.w;
	vec3 q = p - w.xyz;
	if (r <= 0.0 || q.y > r * 1.4 || q.y < -r * 4.2 || dot(q.xz, q.xz) > r * r * 1.7) {
		return 0.0;
	}
	vec3 g = (floor(p / 0.022) + 0.5) * 0.022 - w.xyz;          // in small squares, as all here is made of them
	float along = dot(g, way.xyz);
	float across = length(g - way.xyz * along);
	float slim = 1.0 - (along * along) / (r * r);
	float h = blood_hash(floor(p.xy / 0.022) + floor(p.z / 0.022) * 3.1 + w.xy * 7.0);
	if (slim > 0.0 && across < 0.15 * r * slim) {
		return 2.0;
	}
	if (abs(along) < r * 1.12 && across < r * (0.16 + 0.12 * h) * max(slim, 0.25) + 0.012) {
		return 1.0;
	}
	vec2 flat_way = normalize(way.xz + vec2(1e-4, 0.0));
	float col = floor(dot(p.xz, flat_way) / 0.04);
	float t = (col + 0.5) * 0.04 - dot(w.xz, flat_way);          // this thread's place along the cut, and where it leaves it
	float lip = t / max(length(way.xz), 0.3) * way.y;
	float run = blood_hash(vec2(col, floor(w.y * 31.0)));
	if (abs(t) < r * 0.9 && run > 0.45 && g.y < lip && lip - g.y < r * (0.5 + (run - 0.45) * 5.6) * way.w) {
		return 0.85;
	}
	return 0.0;
}

mat4 bone_row(int bone, int row) {
	vec4 a = texelFetch(clip_tex, ivec2(bone * 3, row), 0);
	vec4 b = texelFetch(clip_tex, ivec2(bone * 3 + 1, row), 0);
	vec4 c = texelFetch(clip_tex, ivec2(bone * 3 + 2, row), 0);
	return transpose(mat4(a, b, c, vec4(0.0, 0.0, 0.0, 1.0)));
}

mat4 bone_at(int bone, int clip, float phase) {
	bool loops = ((loop_mask >> clip) & 1) == 1;
	float f = loops ? fract(phase) * float(samples) : clamp(phase, 0.0, 1.0) * float(samples - 1);
	int i = int(floor(f));
	int j = loops ? (i + 1) % samples : min(i + 1, samples - 1);
	i = min(i, samples - 1);
	float t = fract(f);
	return bone_row(bone, clip * samples + i) * (1.0 - t) + bone_row(bone, clip * samples + j) * t;
}

mat4 posed(int bone, int clip, int last, float blend, vec4 play) {
	mat4 m = bone_at(bone, clip, play.x);
	if (blend > 0.002) {
		m = m * (1.0 - blend) + bone_at(bone, last, play.y) * blend;
	}
	return m;
}

// What is loose moves of itself. `p` metres from its feet, `n` outward; k its kind, l how loose, o its own number.
vec3 stir(vec3 p, vec3 n, int k, float l, float o) {
	float slow = 1.0 / sqrt(max(span, 0.25) / 1.4);
	float t = TIME * slow + o * 17.0;
	float big = clamp(span / 1.4, 0.35, 3.0) * stirring;
	float w = l * l * big;
	if (k == 9) {                                   // slime: slow waves all through it, and a shiver over them
		float a = sin(dot(p, vec3(3.1, 2.3, 2.7)) / big + t * 1.9) + 0.6 * sin(dot(p, vec3(-4.3, 5.1, 3.7)) / big - t * 2.7);
		return n * a * 0.035 * l * big + vec3(0.0, sin(t * 1.3) * 0.03 * p.y, 0.0) * l;
	} else if (k == 10) {                           // flame: up, in tongues
		float a = vnoise(vec3(p.xz * 5.0 / big, t * 2.6 - p.y * 2.0));
		return vec3((vnoise(vec3(p.yz * 4.0, t * 3.1)) - 0.5) * 0.22, a * 0.34, (vnoise(vec3(p.xy * 4.0, t * 2.7 + 9.0)) - 0.5) * 0.22) * w;
	} else if (k == 11) {                           // water: falls and swells
		return n * (sin(p.y * 9.0 / big + t * 5.0) * 0.022 + sin(p.y * 4.0 / big + p.x * 5.0 + t * 3.2) * 0.03) * (0.3 + l) * big;
	} else if (k == 12) {                           // leaves: a shake, each its own
		vec3 c = floor(p * 5.0);
		float a = h1(c + o);
		return (vec3(sin(t * (2.4 + a * 2.0) + a * 40.0), 0.6 * sin(t * (3.1 + a) + a * 23.0), cos(t * (2.0 + a * 2.0) + a * 31.0)) * 0.035) * l * big;
	} else if (k == 8 || k == 16) {                 // a veil: long, slow, as if under water
		return vec3(sin(p.y * 2.3 / big - t * 1.1 + p.z * 1.7), 0.35 * sin(t * 0.8 + p.x * 3.0), cos(p.y * 1.9 / big - t * 0.9 + p.x * 2.1)) * 0.17 * w;
	} else if (k == 4) {                            // chain: a pendulum
		float a = sin(t * 2.3) * 0.7 + sin(t * 3.7 + 1.0) * 0.3;
		return vec3(a * 0.10, 0.0, cos(t * 1.9) * 0.06) * w;
	} else if (k == 14) {                           // the web of a wing: a drum skin in the wind
		return n * sin(t * 4.0 + p.x * 3.0 / big + p.y * 2.0) * 0.045 * w;
	} else if (k == 5 || k == 6 || k == 15 || k >= 17) {   // eyes, embers, shell, crystal, stone stay where they are set
		return vec3(0.0);                           // (an ember's looseness is how it burns toward its tip)
	}
	// cloth, fur, hair, hide: a breath of wind running along it
	float gust = 0.55 + 0.45 * sin(t * 0.37 + p.x * 0.3);
	return vec3(sin(t * 2.1 + p.y * 4.1 / big + p.z * 2.0), 0.18 * sin(t * 3.3 + p.x * 5.0), cos(t * 1.7 + p.y * 3.3 / big)) * 0.085 * w * gust;
}

void vertex() {
	kind = floor(UV2.y + 0.001);
	loose = fract(UV2.y + 0.001) / 0.98;
	layer = coat_layer;
	tinted = tint;
	ghost = fade;
	own = fract(dot(MODEL_MATRIX[3].xyz, vec3(0.131, 0.0, 0.173)));
	heat = 0.0;
	gone = 0.0;
	stone_line = vec2(0.0);
	bloody = 0.0;
	bind_pos = VERTEX;
	if (crowd) {
		int code = int(INSTANCE_CUSTOM.w + 0.5);
		int over = int(INSTANCE_CUSTOM.z * 0.5 + 0.0005);          // z = the blend + 2 (its clip is past the 16th) + 4 (the one before is) + 8 for each of 7 steps of blood
		float blend = INSTANCE_CUSTOM.z - 2.0 * float(over);
		bloody = float(over >> 2) / 7.0;
		int clip = (code & 15) + 16 * (over & 1);
		int last = ((code >> 4) & 15) + 16 * ((over >> 1) & 1);
		mat4 m = posed(int(UV2.x + 0.5), clip, last, blend, INSTANCE_CUSTOM);
		vec3 v = (m * vec4(VERTEX, 1.0)).xyz;
		vec3 n = mat3(m) * NORMAL;
		if (fine) {
			float share = fract(CUSTOM0.w + 0.0005) / 0.96;
			if (share > 0.01) {
				mat4 m2 = posed(int(CUSTOM0.w + 0.0005), clip, last, blend, INSTANCE_CUSTOM);
				v = mix(v, (m2 * vec4(VERTEX + CUSTOM0.xyz, 1.0)).xyz, share);
				n = mix(n, mat3(m2) * NORMAL, share);
			}
		}
		VERTEX = v;
		NORMAL = normalize(n);
		layer = float(code >> 8);
		tinted = COLOR.rgb;
		ghost = max(fade, 1.0 - COLOR.a);
		if (((cool_mask >> clip) & 1) == 1) {
			heat = 1.0 - smoothstep(0.62, 1.0, INSTANCE_CUSTOM.x);
		} else if (((draw_mask >> clip) & 1) == 1) {
			heat = smoothstep(0.0, 0.92, INSTANCE_CUSTOM.x);
		} else if (((hot_mask >> clip) & 1) == 1) {
			float ph = clamp(INSTANCE_CUSTOM.x, 0.0, 1.0);
			heat = (ph <= hot_peak ? smoothstep(0.0, 1.0, ph / hot_peak) : 1.0 - smoothstep(hot_peak, 1.0, ph)) * (1.0 - blend);
		} else if (((hot_mask >> last) & 1) == 1) {
			heat = blend;
		}
		if (((end_mask >> clip) & 1) == 1 && INSTANCE_CUSTOM.y >= 2.0) {       // 2 + the seconds since the fall ended
			float since = INSTANCE_CUSTOM.y - 2.0 - (int(kind) == 5 ? 2.6 : 0.5 + loose * 2.2);   // an ember from its root to its tip, the eyes slowly and last of all
			gone = smoothstep(0.0, int(kind) == 5 ? 2.8 : 1.1, since);
		}
		// stone above this height or below it; the line runs down him while he turns, and while he wakes out of it
		if (((stone_whole >> clip) & 1) == 1) {
			stone_line = vec2(-9.0, 1.0);
		} else if (((stone_comes >> clip) & 1) == 1) {
			stone_line = vec2(mix(span * 1.9, -0.4, smoothstep(0.42, 0.97, INSTANCE_CUSTOM.x)), 1.0);
		} else if (((stone_goes >> clip) & 1) == 1 && INSTANCE_CUSTOM.x < 0.5) {
			stone_line = vec2(mix(span * 1.9, -0.4, smoothstep(0.02, 0.46, INSTANCE_CUSTOM.x)), -1.0);
		}
	}
	if (loose > 0.001 && (stone_line.y == 0.0 || (VERTEX.y - stone_line.x) * stone_line.y < 0.0)) {
		VERTEX += stir(VERTEX, NORMAL, int(kind), loose, own);
	}
	body_pos = VERTEX;
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	if (ghost > 0.001 && !IN_SHADOW_PASS) {
		const mat4 bayer = mat4(vec4(0.0, 12.0, 3.0, 15.0), vec4(8.0, 4.0, 11.0, 7.0), vec4(2.0, 14.0, 1.0, 13.0), vec4(10.0, 6.0, 9.0, 5.0));
		ivec2 cell = ivec2(FRAGCOORD.xy) & ivec2(3);
		if (ghost > (bayer[cell.x][cell.y] + 0.5) / 16.0) {
			discard;
		}
	}
	vec4 c = texture(coats, vec3(UV, layer));
	if (c.a < 0.5 || (crisp_cut && textureLod(coats, vec3(UV, layer), 0.0).a < 0.5)) {
		discard;
	}
	int k = int(kind + 0.5);
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float t = TIME + own * 31.0;
	float rough = 0.92;
	float spec = 0.25;
	v_sheen = 0.0;
	v_through = 0.0;
	vec2 texel = floor(UV * vec2(textureSize(coats, 0).xy));       // patterns keep to the coat's own pixels
	if (k == 1) {            // coat
		v_sheen = 0.10;
		rough = 0.8;
		spec = 0.08;             // fur is no mirror: with more, a brown bear in the shade was a blue one
	} else if (k == 2) {     // hair
		v_sheen = 0.16;
		rough = 0.75;
		spec = 0.08;
	} else if (k == 3) {     // leather
		rough = 0.7;
		spec = 0.35;
	} else if (k == 4) {     // metal
		rough = 0.5;
		spec = 0.5;
	} else if (k == 5) {     // eye
		rough = 0.55;            // the glint is painted: a mirror would show the pale sky
		spec = 0.3;
	} else if (k == 7) {     // cloth
		v_sheen = 0.05;
	} else if (k == 12) {    // leaf
		v_through = 0.55;
		rough = 0.7;
	} else if (k == 13) {    // scale: every one lies at its own slant, so light runs over them as it moves
		vec3 s = vec3(h1(vec3(texel, 1.0)), h1(vec3(texel, 2.0)), h1(vec3(texel, 3.0))) - 0.5;
		NORMAL = normalize(NORMAL + s * 0.42);
		rough = 0.36;
		spec = 0.62;
	} else if (k == 14) {    // membrane
		v_through = 0.85;
		rough = 0.75;
		spec = 0.12;
	} else if (k == 15) {    // chitin
		rough = 0.40;            // lacquer, not chrome: smoother than this it is only a picture of the sky
		spec = 0.38;
		c.rgb = mix(c.rgb, c.brg * 1.15 + vec3(0.02, 0.05, 0.06), pow(1.0 - facing, 2.0) * 0.6);
	} else if (k == 18) {    // crystal
		rough = 0.24;            // smoother, and a flat side is one white panel of sky
		spec = 0.62;
		c.rgb *= mix(vec3(0.70, 0.78, 0.84), vec3(1.22), pow(1.0 - facing, 1.5));       // deep where one looks into it, pale along its edges
		c.rgb += vec3(0.26) * step(0.972, h1(vec3(texel, floor(t * 1.5 + facing * 7.0))));       // a glint here and there: one texel in six was snow on a dead screen
	} else if (k == 19) {    // worn stone: every grain cut to its own slant, dry, a dull shine only where hands and rain went
		vec3 s = vec3(h1(vec3(texel, 5.0)), h1(vec3(texel, 6.0)), h1(vec3(texel, 7.0))) - 0.5;
		NORMAL = normalize(NORMAL + s * 0.13);
		rough = 0.86;
		spec = 0.22;
	}
	ALBEDO = k == 5 ? c.rgb : c.rgb * tinted;
	if (k == 6) {            // glow
		ALBEDO = vec3(0.0);
		EMISSION = c.rgb * glow_energy;
		spec = 0.0;
	} else if (k == 10) {    // flame: bands of heat climb it, its free ends are eaten away
		float f = vnoise(vec3(body_pos.x * 9.0, body_pos.y * 6.0 - t * 4.2, body_pos.z * 9.0));
		if (loose > 0.25 && f < (loose - 0.25) * 0.75) {
			discard;
		}
		// its colour squared deepens it: a flame is orange, and white only where it is hottest
		vec3 deep = c.rgb * c.rgb;
		vec3 hot = mix(deep, mix(c.rgb, vec3(1.0, 0.92, 0.7), 0.35), smoothstep(0.55, 0.75, f) * (1.0 - loose * 0.6));
		ALBEDO = vec3(0.0);
		EMISSION = mix(hot, deep * 0.45, step(f, 0.32)) * glow_energy * (0.62 + heat * 0.5);
		spec = 0.0;
	} else if (k == 17) {    // ember: banked, and blown on as it draws breath; the light runs up it
		float run = 0.5 + 0.5 * sin(loose * 6.0 - t * mix(1.4, 9.0, heat));
		ALBEDO = c.rgb * 0.15;
		EMISSION = c.rgb * glow_energy * (0.35 + 0.25 * run + heat * (1.5 + run));
		spec = 0.1;
	} else if (k == 5) {
		EMISSION = c.rgb * eye_shine * facing * facing;
	} else if (rim > 0.0) {
		float up = clamp((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y * 0.7 + 0.5, 0.0, 1.0);
		ALBEDO = mix(ALBEDO, mix(ALBEDO * 3.0, vec3(0.62, 0.65, 0.67), 0.3), rim * up * pow(1.0 - facing, 1.6));
	}
#ifdef VEIL
	float edge = pow(1.0 - facing, 1.7);
	if (k == 8) {            // a ghost: brighter where it is seen edge on, thinning to nothing at its free ends
		float drift = vnoise(vec3(body_pos.x * 3.0, body_pos.y * 2.2 + t * 0.35, body_pos.z * 3.0));
		float dark = 1.0 - max(c.r, max(c.g, c.b));      // smoke hides more than a pale thing does
		float soot = smoothstep(0.6, 0.85, dark);        // and black smoke all there is: grass seen through a coal mane read as a green one
		ALPHA = clamp((0.52 + dark * 0.3 + soot * 0.22 + edge * 0.5 + (drift - 0.5) * 0.35 * (1.0 - soot * 0.6)) * (1.0 - loose * loose * (1.0 - soot * 0.75)), 0.0, 0.98);
		ALBEDO = c.rgb * 0.45;
		EMISSION = c.rgb * (0.16 + edge * 0.75 + max(0.0, drift - 0.6) * 0.7);
		spec = 0.0;
	} else if (k == 9) {     // slime: clear in the middle, thick at the edge, bubbles going up through it
		vec3 q = vec3(body_pos.x * 7.0, body_pos.y * 7.0 - t * 0.55, body_pos.z * 7.0);
		vec3 i = floor(q);
		float b = h1(i);
		float bubble = b > 0.86 ? smoothstep(0.34, 0.26, length(fract(q) - 0.5)) - smoothstep(0.24, 0.16, length(fract(q) - 0.5)) * 0.7 : 0.0;
		ALPHA = clamp(0.58 + edge * 0.4 + bubble * 0.3, 0.0, 0.97);
		ALBEDO = c.rgb * mix(0.75, 0.42, edge) + bubble * 0.2;      // deeper where one looks through more of it
		EMISSION = c.rgb * 0.06;
		rough = 0.12;
		spec = 0.5;
		v_through = 0.5;
	} else if (k == 11) {    // water: it runs down itself, white where it breaks
		float run = vnoise(vec3(body_pos.x * 8.0, body_pos.y * 3.0 + t * 2.6, body_pos.z * 8.0));
		float foam = step(0.74, run) * (0.35 + loose);
		NORMAL = normalize(NORMAL + (vec3(run, vnoise(body_pos * 9.0 + vec3(0.0, t * 3.0, 4.0)), 0.5) - 0.5) * 0.5);
		ALPHA = clamp(0.56 + edge * 0.4 + foam, 0.0, 0.97);
		ALBEDO = mix(c.rgb, vec3(0.88, 0.95, 0.96), clamp(foam, 0.0, 1.0));
		rough = 0.08;
		spec = 0.8;
		v_through = 0.35;
	} else if (k == 16) {    // air: only the streaks in it are seen
		float s = vnoise(vec3(body_pos.x * 2.5 + t * 1.4, body_pos.y * 13.0, body_pos.z * 2.5 - t * 1.1));
		ALPHA = clamp(smoothstep(0.42, 0.72, s) * 0.62 + edge * 0.35, 0.0, 0.85) * (1.0 - loose * 0.8);
		EMISSION = c.rgb * 0.12;
	}
	if (IN_SHADOW_PASS && h1(vec3(floor(FRAGCOORD.xy), 3.0)) > (k == 8 || k == 16 ? 0.25 : 0.7)) {
		discard;             // it hardly stops the light
	}
#endif
	if (gone > 0.0) {
		if (k == 5) {            // a film over it
			ALBEDO = mix(ALBEDO, vec3(dot(ALBEDO, vec3(0.3, 0.6, 0.1))) * 0.35 + vec3(0.012), gone * 0.9);
			EMISSION *= 1.0 - gone;
			spec *= 1.0 - gone * 0.7;
		} else if (k == 6 || k == 10 || k == 17) {
			EMISSION *= 1.0 - gone;
			ALBEDO = mix(ALBEDO, c.rgb * 0.10 + vec3(0.015), gone);      // slag, dead glass
		}
	}
	if (bloody > 0.0 && (k < 5 || k == 7 || (k > 11 && k < 16) || k == 19)) {       // not on eyes, light, veils, slime, water
		vec3 cell = (floor(bind_pos / 0.03) + 0.5) * 0.03;             // a few places it was opened, drawn out downward; clean between them
		float big = vnoise(vec3(cell.x * 4.2, cell.y * 1.7, cell.z * 4.2) + 11.0) * 0.8 + vnoise(cell * 13.0) * 0.2;
		if (big > 0.80 - 0.26 * bloody) {
			ALBEDO = bloodied(ALBEDO, 1.0, blood);
			v_sheen = 0.0;
			rough = 0.6;
			spec = 0.08;
		}
	}
	if (wound0.w > 0.0 && k != 5 && k != 6 && k != 10) {
		float how = 0.0;
		how = max(how, cut_at(bind_pos, wound0, wound0_way));
		how = max(how, cut_at(bind_pos, wound1, wound1_way));
		how = max(how, cut_at(bind_pos, wound2, wound2_way));
		how = max(how, cut_at(bind_pos, wound3, wound3_way));
		how = max(how, cut_at(bind_pos, wound4, wound4_way));
		how = max(how, cut_at(bind_pos, wound5, wound5_way));
		if (how > 0.0) {
			ALBEDO = bloodied(ALBEDO, how, blood);
			v_sheen = 0.0;
			rough = how > 1.5 ? 0.45 : 0.55;
			spec = 0.12;
		}
	}
	if (stone_line.y != 0.0) {
		vec3 grain = floor(body_pos * 16.0);
		float ragged = (vnoise(body_pos * 3.0) - 0.5) * 0.7 + (h1(grain) - 0.5) * 0.12;
		float past = (body_pos.y + ragged - stone_line.x) * stone_line.y;
		if (past > 0.0) {
			float lum = dot(c.rgb, vec3(0.3, 0.6, 0.1));
			vec3 grey = vec3(0.35, 0.34, 0.315) * (0.55 + 1.25 * sqrt(lum)) * (0.84 + 0.3 * h1(grain + 7.0));
			ALBEDO = mix(grey, c.rgb * tinted, k == 12 ? 0.35 : 0.08);      // the moss on him stays a little green
			EMISSION = vec3(0.0);
			rough = 0.9;
			spec = 0.2;
			v_sheen = 0.0;
			v_through = 0.0;
		} else if (past > -0.09) {
			ALBEDO *= 0.5;               // where it creeps on, a dark seam
		}
	}
	ROUGHNESS = rough;
	SPECULAR = spec;
	v_spec = spec;
	v_rough = rough;
	AO_LIGHT_AFFECT = 0.0;
}

void light() {
	float shade = 1.0;
	if (LIGHT_IS_DIRECTIONAL) {
		shade = cloud_shadow(world_pos, normalize((INV_VIEW_MATRIX * vec4(LIGHT, 0.0)).xyz));
	}
	float ndl = clamp(dot(NORMAL, LIGHT), 0.0, 1.0);
	vec3 lit = ATTENUATION * LIGHT_COLOR / PI * shade;
	DIFFUSE_LIGHT += ndl * lit;
	if (v_through > 0.0) {   // held against the light: a wing, a leaf, a jelly
		float back = clamp(-dot(NORMAL, LIGHT), 0.0, 1.0);
		DIFFUSE_LIGHT += (back * 0.9 + pow(clamp(dot(VIEW, -LIGHT), 0.0, 1.0), 3.0) * 0.8) * v_through * lit * mix(vec3(1.0), ALBEDO * 2.2, 0.6);
	}
	vec3 h = normalize(VIEW + LIGHT);
	float nh = clamp(dot(NORMAL, h), 0.0, 1.0);
	float s = pow(nh, mix(8.0, 64.0, 1.0 - v_rough)) * v_spec * 0.35;
	if (v_rough < 0.42 && v_rough > 0.37) {
		s += pow(nh, 90.0) * 0.8;    // its one hard glint
	}
	if (v_rough < 0.3) {     // wet or polished: a hard small light on it
		s += pow(nh, 180.0) * v_spec * 2.2;
	}
	SPECULAR_LIGHT += (s + pow(nh, 6.0) * v_sheen * ALBEDO) * ndl * lit;
}
