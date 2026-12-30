shader_type spatial;
// Voxel characters and the gear they hold: ONE material for every rig, weapon and shield, so a person is one
// draw call per pass (VOXEL_GEAR_SPEC G-1). Same lighting model and the same numbers as shaders/voxel.gdshader
// with `conditions` and `sky_occlusion` off (what the valley gave its villagers), plus two things the world
// shader has no room for on a merged character mesh:
//   - glow voxels (staff crystals, lantern cores) live in the same surface: UV.x > 0.5 marks them;
//   - METAL has a dry response, so steel reads as steel and not as grey paint.
// Vertex colour carries the palette shade with baked AO (linear). UV.y is VoxelPalette.Surface.
render_mode diffuse_lambert, specular_schlick_ggx;

#include "res://shaders/include/clouds.gdshaderinc"
#include "res://shaders/include/body_marks.gdshaderinc"
#include "res://shaders/include/blood.gdshaderinc"
#include "res://shaders/include/string.gdshaderinc"

uniform float glow_energy = 1.7;
instance uniform float glow_boost = 1.0;   // VoxelGear.StaffRig: the crystal brightens with charge
// 0 = solid .. 1 = gone: an ordered-dither cut (no blending, no sorting, no extra draw), set per character
// by ActorFader when the figure stands between a third-person camera and its hero. Shadows stay whole.
instance uniform float fade = 0.0;
instance uniform vec4 body_marks = vec4(0.0);   // soot, frost, rot, light on bare skin (BodyMarks, VoxelRig.set_marks)
// 0 = hale .. 1 = deathly pale: the blood gone out of the skin (VoxelRig.set_pallor; cloud WE, the sick).
instance uniform float pallor = 0.0;
// 0 dry .. 1 come out of the water: hair, cloth and leather darker, with a little sheen (VoxelRig.soak)
instance uniform float wet = 0.0;
// Wounds that show (Blood.Mark): up to three, three rows each; blood_look.rgb the blood's colour (linear), .a how bloody
// a held weapon is. All zero on whoever is whole.
instance uniform vec4 wound_a0 = vec4(0.0);
instance uniform vec4 wound_a1 = vec4(0.0);
instance uniform vec4 wound_a2 = vec4(0.0);
instance uniform vec4 wound_b0 = vec4(0.0);
instance uniform vec4 wound_b1 = vec4(0.0);
instance uniform vec4 wound_b2 = vec4(0.0);
instance uniform vec4 wound_c0 = vec4(0.0);
instance uniform vec4 wound_c1 = vec4(0.0);
instance uniform vec4 wound_c2 = vec4(0.0);
instance uniform vec4 blood_look = vec4(0.0);
// Wood and leather: a hint of sheen only. At 0.25 the side of a brown boot in a low sun turned as pale as a bare foot.
// No test sees a highlight: after a change look at rig/figure/tools/heads.gd only=leather.
uniform float leather_spec = 0.06;
uniform float metal_rough = 0.62;
uniform float metal_spec = 0.32;
// How much of METAL is the sky and ground it mirrors instead of its own paint: without it a pale blade in the
// sun is a white cut-out. The first-person shader does the same (shaders/viewmodel_depth.gdshader).
uniform float metal_mirror = 0.58;
uniform float bounce = 0.16;              // cloth that faces the ground: how much of the sun comes back up to it
uniform float metal_polish = 0.36;        // roughness of that reflection

const float KIND_WOOD = 3.0;         // wood and leather: boots, belts, gloves, hafts
const float KIND_METAL = 4.0;
const float KIND_GLASS = 5.0;
const float KIND_CLOTH = 7.0;
const float KIND_SKIN = 8.0;

varying vec3 world_pos;
varying vec3 own_pos;       // in the body's own space, posed
varying float kind;
varying float glow;
varying flat float reach;  // a hand's faces: how far along the arm (0: not a bare hand)
varying float v_spec;
varying float v_rough;
varying float v_warm;      // hair: how much of the sun wraps round into its shade (fragment -> light)
varying float v_under;     // cloth: how far it faces the ground (fragment -> light)

void vertex() {
	kind = UV.y;
	glow = UV.x;
	reach = UV.x;
	own_pos = VERTEX;
	if (UV2.x > 0.0 && PROJECTION_MATRIX[3][3] < 0.5) {      // (a shadow's lens is flat: there it is as thick as it is)
		VERTEX = string_corner(VERTEX, NORMAL, UV2.x, MODELVIEW_MATRIX, abs(PROJECTION_MATRIX[1][1]), VIEWPORT_SIZE.y);
	}
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	if (fade > 0.001 && !IN_SHADOW_PASS) {
		const mat4 bayer = mat4(vec4(0.0, 12.0, 3.0, 15.0), vec4(8.0, 4.0, 11.0, 7.0), vec4(2.0, 14.0, 1.0, 13.0), vec4(10.0, 6.0, 9.0, 5.0));
		ivec2 cell = ivec2(FRAGCOORD.xy) & ivec2(3);
		if (fade > (bayer[cell.x][cell.y] + 0.5) / 16.0) {
			discard;
		}
	}
	v_warm = 0.0;
	v_under = 0.0;
	float rough = 0.92;
	float spec = 0.25;
	float mirror = 0.0;
	if (abs(kind - KIND_METAL) < 0.5) {
		rough = metal_rough;
		spec = metal_spec;
		mirror = metal_mirror;
	} else if (abs(kind - KIND_GLASS) < 0.5) {
		rough = 0.3;
		spec = 0.7;
	} else if (kind < 0.5 || abs(kind - KIND_CLOTH) < 0.5 || abs(kind - KIND_SKIN) < 0.5) {
		spec = 0.04;        // hair, cloth and skin are matte: a sheen over a whole flat plane washes its colour out
	} else if (abs(kind - KIND_WOOD) < 0.5) {
		spec = leather_spec;
	}
	if (glow > 0.5) {
		ALBEDO = vec3(0.0);
		EMISSION = COLOR.rgb * glow_energy * glow_boost;
		rough = 1.0;
		spec = 0.0;
		mirror = 0.0;
	} else {
		// The sky fills shadows with blue, which turns a pale cheek grey: skin gives some of it back as warmth.
		ALBEDO = abs(kind - KIND_SKIN) < 0.5 ? COLOR.rgb * vec3(1.0, 0.91, 0.80) : COLOR.rgb;
		if (mirror > 0.0) {
			ALBEDO = metal_tone(ALBEDO);
		}
		ALBEDO = marked_skin(ALBEDO, reach, body_marks.xyz);
		if (pallor > 0.0 && abs(kind - KIND_SKIN) < 0.5) {
			float lum = dot(ALBEDO, vec3(0.3, 0.59, 0.11));
			ALBEDO = mix(ALBEDO, lum * vec3(1.02, 1.05, 0.96), pallor);
		}
		if (body_marks.w > 0.0 && abs(kind - KIND_SKIN) < 0.5) {
			EMISSION = skin_light(ALBEDO, body_marks.w);
		}
		// Hair (MATTE): a little of the sun wraps round into its shade, warm, as light does through a mass of strands.
		// Without it the sky alone lights the shaded side, and grey or white hair there reads as slate, a mail coif
		// (creator sheet 27), fair hair as olive. Grey hair is warmed a little in its own colour too.
		if (kind < 0.5) {
			float hi = max(COLOR.r, max(COLOR.g, COLOR.b));
			// grey: little colour (FigureHead has already warmed a grey ramp toward straw, so up to a third of saturation)
			float grey = clamp(1.0 - (hi - min(COLOR.r, min(COLOR.g, COLOR.b))) / max(hi, 0.001) / 0.5, 0.0, 1.0);
			ALBEDO *= mix(vec3(1.0), vec3(1.0, 0.88, 0.67), grey * smoothstep(0.05, 0.25, hi));
			v_warm = mix(0.18, 0.32, grey);
			// The back of a head is in its own shadow, where no sun wraps: there grey and white hair gets a faint warm
			// light of its own (the bounce off skin, collar and ground), so its shade stays grey-brown and not slate.
			// (kept faint: at dusk a stronger one lit a white beard like a lamp against dark skin)
			EMISSION = ALBEDO * vec3(0.13, 0.082, 0.032) * mix(0.45, 1.0, grey);
		}
		// Pale undyed cloth in shade takes the blue of the sky and reads as another, grey cloth: one sleeve of a cream shirt
		// slate, the other cream (trades sheet). It keeps a little of its own warmth, as grey hair does.
		if (abs(kind - KIND_CLOTH) < 0.5) {
			float hi = max(COLOR.r, max(COLOR.g, COLOR.b));
			float pale = clamp(1.0 - (hi - min(COLOR.r, min(COLOR.g, COLOR.b))) / max(hi, 0.001) / 0.6, 0.0, 1.0) * smoothstep(0.25, 0.6, hi);
			ALBEDO *= mix(vec3(1.0), vec3(1.0, 0.94, 0.86), pale);
			EMISSION = ALBEDO * vec3(0.115, 0.072, 0.036) * pale;
			v_under = clamp(-(INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y, 0.0, 1.0);
		}
	}
	if (wet > 0.0 && glow < 0.5 && mirror <= 0.0) {
		float skin = abs(kind - KIND_SKIN) < 0.5 ? 1.0 : 0.0;
		float dull = dot(ALBEDO, vec3(0.3, 0.6, 0.1));
		ALBEDO = max(mix(vec3(dull), ALBEDO, 1.0 + 0.35 * wet * (1.0 - skin)), vec3(0.0)) * mix(1.0, mix(0.27, 0.82, skin), wet);
		EMISSION *= 1.0 - 0.75 * wet;
		rough = mix(rough, 0.3, wet);
		spec = mix(spec, 0.12, wet);      // (more of the sky than this washes the dark cloth grey; the sun's own glint is below)
	}
	if (glow < 0.5 && blood_look.r > 0.0) {
		float how = 0.0;
		if (blood_look.a > 0.0) {                     // a weapon: wound_a0 says where its blade is
			float steel = step(abs(kind - KIND_METAL), 0.5);
			float thick = blade_blood(own_pos, blood_look.a, wound_a0, steel);
			if (thick > 0.0) {
				ALBEDO = steel > 0.5 ? bloodied_steel(ALBEDO, thick, blood_look.rgb) : bloodied(ALBEDO, 1.0, blood_look.rgb);
				mirror *= max(0.0, 1.0 - thick * 2.0);
				rough = 0.6;
				spec = 0.0;
			}
		} else if (wound_a0 != vec4(0.0)) {
			how = wound_at(own_pos, wound_a0, wound_a1, wound_a2);
		}
		if (wound_b0 != vec4(0.0)) {
			how = max(how, wound_at(own_pos, wound_b0, wound_b1, wound_b2));
		}
		if (wound_c0 != vec4(0.0)) {
			how = max(how, wound_at(own_pos, wound_c0, wound_c1, wound_c2));
		}
		if (how > 0.0) {
			ALBEDO = bloodied(ALBEDO, how, blood_look.rgb);
			EMISSION *= 0.1;
			mirror = 0.0;
			rough = 0.6;
			spec = 0.08;
		}
	}
	if (mirror > 0.0) {
		float aslant = metal_aslant(clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0));
		mirror = max(mirror * aslant, 0.001);
		spec *= aslant;
	}
	METALLIC = mirror;
	ROUGHNESS = mirror > 0.0 ? metal_polish : rough;
	SPECULAR = spec;
	v_spec = spec + (glow < 0.5 && mirror <= 0.0 ? wet * (kind < 0.5 ? 1.3 : (abs(kind - KIND_CLOTH) < 0.5 ? 0.05 : 0.4)) : 0.0);
	v_rough = rough;
	AO_LIGHT_AFFECT = 0.0;
}

void light() {
	float shade = 1.0;
	if (LIGHT_IS_DIRECTIONAL) {
		shade = cloud_shadow(world_pos, normalize((INV_VIEW_MATRIX * vec4(LIGHT, 0.0)).xyz));
	}
	float ndl = clamp(dot(NORMAL, LIGHT), 0.0, 1.0);
	// A plane the sun only grazes lies half in its own shadow map: a row of hard notches along a level forearm. There the
	// shadow is let go; what little light such a plane takes shows nothing.
	float hold = LIGHT_IS_DIRECTIONAL ? mix(1.0, ATTENUATION, smoothstep(0.0, 0.14, ndl)) : ATTENUATION;
	DIFFUSE_LIGHT += ndl * hold * LIGHT_COLOR / PI * shade;
	if (v_warm > 0.0) {
		float wrap = clamp(dot(NORMAL, LIGHT) * 0.5 + 0.5, 0.0, 1.0) - ndl;      // where the plain sun no longer reaches
		DIFFUSE_LIGHT += v_warm * max(wrap, 0.0) * ATTENUATION * LIGHT_COLOR * vec3(1.0, 0.82, 0.6) / PI * shade;
	}
	// The underside of a raised sleeve sees only brown earth, and blue or green cloth in brown light is black: a hole in the
	// armpit of whoever draws a bow. The sun on the ground, and on his own clothes beside it, gives some of its light back.
	if (LIGHT_IS_DIRECTIONAL && v_under > 0.0) {
		float high = clamp((INV_VIEW_MATRIX * vec4(LIGHT, 0.0)).y, 0.0, 1.0);
		DIFFUSE_LIGHT += v_under * high * bounce * LIGHT_COLOR / PI * shade;
	}
	vec3 h = normalize(VIEW + LIGHT);
	float s = pow(clamp(dot(NORMAL, h), 0.0, 1.0), mix(8.0, 64.0, 1.0 - v_rough)) * v_spec * 0.35;
	SPECULAR_LIGHT += s * ndl * ATTENUATION * LIGHT_COLOR / PI * shade;
}
