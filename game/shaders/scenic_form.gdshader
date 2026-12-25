shader_type spatial;
// The scenic places' own forms (world/wild/places/scenic_forms.gd), with nature_tree.gdshader's vertex layout: COLOR linear shade with
// openness in .a, UV.x how far a corner moves (metres under what holds it), UV.y what it is made of and how it moves, UV2 where it hangs from.
//  whole part: 1 leaf, 2 stone, 3 wood, 4 cloth, 5 glass and ice, 6 metal, 7 a light of its own after dark
//              .9 turns about an axle along x, UV2 = its height and z
//  tenths:     .0 to .4 stirred by the wind, .5 swings from UV2 as one piece, .75 rides up and down
render_mode diffuse_lambert, specular_schlick_ggx, cull_disabled;

#include "res://shaders/include/clouds.gdshaderinc"
#include "res://shaders/include/corner_shade.gdshaderinc"

global uniform float sky_night;

uniform float albedo_gain = 0.5;
instance uniform vec4 swing = vec4(0.0, 1.0, 0.12, 3.0);   // which way it swings (x, z), how far (radians), how long one swing takes (s)
instance uniform vec4 ride = vec4(0.03, 2.6, 0.0, 0.0);    // how high it rides (m), how long one breath takes (s)
instance uniform vec4 lamp = vec4(0.0, 1.0, 0.0, 0.0);     // x 1: all lights beat as one, 0: each flickers for itself; y how bright

varying vec3 world_pos;
varying float openness;
varying flat float made;
varying flat vec3 corner;
varying flat float beat;

float hash_at(vec2 q) {
	return fract(sin(dot(floor(q * 16.0 + 0.5), vec2(12.9898, 78.233))) * 43758.5453);
}

void vertex() {
	made = floor(UV.y + 0.001);
	float way = UV.y - made;
	openness = COLOR.a;
	corner = COLOR.rgb;
	if (way > 0.85) {
		float th = TIME * 0.8;
		mat2 turn = mat2(vec2(cos(th), sin(th)), vec2(-sin(th), cos(th)));
		VERTEX.yz = UV2 + turn * (VERTEX.yz - UV2);
		NORMAL.yz = turn * NORMAL.yz;
	}
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 pin = (MODEL_MATRIX * vec4(UV2.x, 0.0, UV2.y, 1.0)).xyz;
	float h = hash_at(pin.xz);
	float str = max(wind.z, 0.15);
	if (UV.x > 0.0 && way < 0.85) {
		if (way > 0.70) {
			wp.y += ride.x * UV.x * sin(TIME * 6.283 / ride.y + h * 6.283);
			wp.xz += vec2(sin(TIME * 0.7 + h * 9.0), cos(TIME * 0.6 + h * 7.0)) * ride.x * 0.4 * UV.x;
		} else if (way > 0.45) {
			float th = swing.z * sin(TIME * 6.283 / (swing.w * (0.9 + 0.2 * h * step(swing.w, 4.0))) + h * 6.283 * step(swing.w, 4.0));
			vec3 d = normalize((MODEL_MATRIX * vec4(swing.x, 0.0, swing.y, 0.0)).xyz);
			wp += d * UV.x * sin(th);
			wp.y += UV.x * (1.0 - cos(th));
		} else if (made > 3.5 && made < 4.5) {
			// Cloth: the wind leans on it, more the farther from its pegs, and a fold runs down it.
			float gust = 0.55 + 0.45 * sin(TIME * 1.1 + h * 6.283 + dot(pin.xz, wind.xy) * 0.3);
			float run = sin(TIME * 7.0 - UV.x * 7.0 + h * 6.283 + (wp.x + wp.z) * 3.0);
			float lean = str * gust * UV.x;
			wp.xz += wind.xy * lean * 0.75 + vec2(-wind.y, wind.x) * run * 0.10 * UV.x * str;
			wp.y += lean * lean * 0.45 + run * 0.03 * UV.x;
		} else {
			float lp = pin.x * 2.3 + pin.z * 1.9;
			wp.xz += wind.xy * UV.x * str * 0.09 * (0.6 + 0.4 * sin(TIME * 1.7 + lp) + 0.2 * sin(TIME * 4.9 + lp * 2.0));
		}
	}
	beat = lamp.x > 0.5 ? pow(0.5 + 0.5 * sin(TIME * 3.4), 3.0) * (0.85 + 0.15 * h)
		: 0.78 + 0.14 * sin(TIME * (7.0 + 5.0 * h) + h * 40.0) + 0.08 * sin(TIME * 17.0 + h * 90.0);
	world_pos = wp;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(wp, 1.0)).xyz;
}

void fragment() {
	vec3 c = corner_shade(COLOR.rgb, corner, 0.35, 2.8);
	ALBEDO = c * albedo_gain;
	ROUGHNESS = made > 6.5 ? 0.6 : (made > 5.5 ? 0.38 : (made > 4.5 ? 0.10 : (made < 2.5 && made > 1.5 ? 0.84 : 0.92)));
	SPECULAR = made > 4.5 && made < 6.5 ? 0.55 : 0.22;
	METALLIC = made > 5.5 && made < 6.5 ? 0.35 : 0.0;
	AO = mix(0.32, 1.0, smoothstep(0.0, 0.85, openness));
	AO_LIGHT_AFFECT = 0.0;
	if (made > 4.5 && made < 5.5) {
		// Light goes in on one side and comes out on the other, deeper in colour.
		float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
		EMISSION = c * c * (0.10 + 0.22 * rim) * mix(1.0, 0.10, sky_night);
	}
	if (made > 6.5) {
		EMISSION = c * lamp.y * beat * mix(0.10, 2.6, sky_night);
	}
}

void light() {
	float shade = 1.0;
	if (LIGHT_IS_DIRECTIONAL) {
		shade = cloud_shadow(world_pos, normalize((INV_VIEW_MATRIX * vec4(LIGHT, 0.0)).xyz));
	}
	float ndl = clamp(dot(NORMAL, LIGHT), 0.0, 1.0);
	float att = ATTENUATION;
	if (made > 3.5 && made < 4.5) {
		att = mix(att, 1.0, LIGHT_IS_DIRECTIONAL ? 0.65 : 0.0);           // ... and its own shade is thin
		ndl = max(ndl, 0.35 * clamp(dot(-NORMAL, LIGHT), 0.0, 1.0));      // thin stuff: the sun shows through
	}
	if (made < 1.5) {
		ndl = mix(ndl, clamp(dot(NORMAL, LIGHT) * 0.5 + 0.5, 0.0, 1.0), 0.45);        // a leaf's two sides are lit nearly alike
	}
	DIFFUSE_LIGHT += ndl * att * LIGHT_COLOR / PI * shade;
	if (made > 4.5 && made < 6.5) {
		vec3 hv = normalize(LIGHT + VIEW);
		SPECULAR_LIGHT += pow(clamp(dot(NORMAL, hv), 0.0, 1.0), made > 5.5 ? 40.0 : 160.0) * ATTENUATION * LIGHT_COLOR * shade * 0.35;
	}
}
