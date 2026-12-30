shader_type canvas_item;
// What he has not seen lies under fresh vellum: the land shows through faintly, as hearsay. Also the margin's paper.

#include "res://ui/map/chart_paper.gdshaderinc"

uniform sampler2D fog : filter_linear, repeat_disable;      // 1 where he has been
uniform vec4 view = vec4(0.0, 0.0, 1.0, 1.0);               // the part of the sheet the canvas shows (sheet 0..1)
uniform vec4 fog_rect = vec4(0.0, 0.0, 1.0, 1.0);           // the sheet's place in the fog texture (0..1)
uniform float hide = 0.7;
uniform float sheet_m = 512.0;                              // metres across the sheet, and across the canvas
uniform float view_m = 512.0;

void fragment() {
	vec2 s = view.xy + UV * view.zw;
	vec2 m = s * sheet_m;
	vec3 c = paper(m / max(view_m, 1.0) * 1024.0);
	vec2 q = s + (vec2(vnoise(m * 0.09), vnoise(m * 0.09 + 7.0)) - 0.5) * 10.0 / sheet_m;      // his line of sight, ten metres loose, not ruled
	float seen = smoothstep(0.25, 0.75, texture(fog, fog_rect.xy + q * fog_rect.zw).r);
	float off = max(max(-s.x, s.x - 1.0), max(-s.y, s.y - 1.0)) * sheet_m / max(512.0, view_m * 0.35);      // in half a kilometre, or in a third of what he sees
	float a = off > 0.0 ? 1.0 : max((1.0 - seen) * hide, smoothstep(-0.14, -0.015, off + 0.13 * (vnoise(m * 0.018) - 0.5) + 0.05 * (vnoise(m * 0.06) - 0.5)));      // the sheet runs out softly
	// The edge of the known, a little burnt.
	c = mix(c, vec3(0.55, 0.40, 0.24), off > 0.0 ? 0.0 : 0.35 * smoothstep(0.0, 0.5, seen) * (1.0 - smoothstep(0.5, 1.0, seen)));
	COLOR = vec4(c, a);
}
