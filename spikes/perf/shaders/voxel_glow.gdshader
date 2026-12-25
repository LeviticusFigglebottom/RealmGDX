shader_type spatial;
// Lit windows and lanterns: unshaded, brighter at night so they bloom.
render_mode unshaded;

uniform vec3 tint = vec3(1.0);
uniform float energy = 1.0;

void fragment() {
	ALBEDO = COLOR.rgb * tint * energy;
}
