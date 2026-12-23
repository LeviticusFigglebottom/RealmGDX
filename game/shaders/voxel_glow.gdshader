shader_type spatial;
// Lit windows and lanterns: unshaded, brighter at night so they bloom.
render_mode unshaded;

uniform vec3 tint = vec3(1.0);
uniform float energy = 1.0;
// 1 = broad day, 0 = night (and for whoever does not set it): by day nobody burns oil. Lamp glass and window panes (the
// warm yellows: green over 0.6 of red, blue well under) keep `day_pane` of their light, a pane with the room behind it;
// coals, flames, fungus and crystal burn as they are.
uniform float day = 0.0;
uniform float day_pane = 0.22;

void fragment() {
	float r = max(COLOR.r, 0.0001);
	float lamp = smoothstep(0.50, 0.60, COLOR.g / r) * (1.0 - smoothstep(0.55, 0.75, COLOR.b / r));
	ALBEDO = COLOR.rgb * tint * energy * mix(1.0, day_pane, lamp * day);
}
