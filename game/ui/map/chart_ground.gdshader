shader_type canvas_item;
// Paper, relief, woods' wash, water and ploughland of a map sheet, under the penman's strokes (chart_ground.gd).

#include "res://ui/map/chart_paper.gdshaderinc"

uniform sampler2D heights : filter_linear, repeat_disable;
uniform sampler2D mask : filter_linear, repeat_disable;     // water distance, woods, ploughland
uniform float span_m = 512.0;
uniform float reach_m = 16.0;

float h_at(vec2 uv) {
	return texture(heights, uv).r;
}

void fragment() {
	vec2 m = UV * span_m;
	float e = 1.0 / 180.0;
	vec2 g = vec2(h_at(UV + vec2(e, 0.0)) - h_at(UV - vec2(e, 0.0)), h_at(UV + vec2(0.0, e)) - h_at(UV - vec2(0.0, e))) / (2.0 * e * span_m);
	vec3 col = paper(UV * 1024.0);
	// Light from the north-west, laid on as a sepia wash.
	float lit = dot(normalize(vec3(-g.x, 1.0, -g.y)), normalize(vec3(-0.6, 0.9, -0.6))) - 0.707;
	col = mix(col, vec3(0.42, 0.28, 0.16), clamp(-lit * 1.25, 0.0, 0.55));
	col = mix(col, vec3(1.0, 0.95, 0.82), clamp(lit * 0.9, 0.0, 0.35));
	vec3 k = texture(mask, UV + (vec2(vnoise(UV * 90.0), vnoise(UV * 90.0 + 31.0)) - 0.5) * 0.004).rgb;
	col = mix(col, vec3(0.55, 0.57, 0.34), 0.42 * smoothstep(0.35, 0.8, k.g));
	// Ploughland: furrows.
	float furrow = smoothstep(0.55, 0.95, abs(fract(m.y / 5.0 + 0.25 * vnoise(m * 0.05)) - 0.5) * 2.0);
	col = mix(col, vec3(0.80, 0.63, 0.32), 0.42 * k.b);
	col = mix(col, vec3(0.42, 0.29, 0.14), 0.4 * furrow * step(0.5, k.b));
	// Water: the line of the bank, then fainter lines that follow it out.
	float d = (texture(mask, UV).r - 0.5) * 2.0 * reach_m;
	float px = span_m / 2048.0;
	vec3 water = mix(vec3(0.30, 0.47, 0.51), vec3(0.47, 0.61, 0.60), smoothstep(-9.0, 0.0, d)) * (0.94 + 0.12 * vnoise(UV * 60.0));
	col = mix(col, water, smoothstep(px, -px, d));
	for (int i = 1; i < 4; i++) {
		float at = -float(i) * px * (6.0 + 3.0 * float(i));
		col = mix(col, vec3(0.2, 0.32, 0.36), (0.5 - 0.12 * float(i)) * smoothstep(px * 1.6, 0.0, abs(d - at)));
	}
	col = mix(col, vec3(0.16, 0.2, 0.2), 0.98 * smoothstep(px * 3.6, px * 1.0, abs(d)));
	COLOR = vec4(col, 1.0);
}
