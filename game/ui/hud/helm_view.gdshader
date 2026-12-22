shader_type canvas_item;
// HelmView: a sight slit and its breaths, cut in dark steel. Heights in shares of the screen's height, so every aspect
// sees the same band of the world.

uniform float slit_y = 0.45;          // the slit's middle, from the top
uniform float slit_h = 0.155;         // half its height at the middle
uniform float pinch = 0.045;          // how much lower it is at the temples
uniform vec3 steel = vec3(0.016, 0.017, 0.020);

float breath(vec2 p, float row) {
	vec2 q = vec2(p.x / 0.085, (p.y - row) / 0.05);
	float col = round(q.x);
	if (abs(col) < 1.0 || abs(col) > 4.0) {
		return 1.0;
	}
	return length(vec2(q.x - col, q.y) * vec2(1.0, 0.62)) - 0.17;
}

void fragment() {
	vec2 px = 1.0 / SCREEN_PIXEL_SIZE;
	vec2 p = vec2((SCREEN_UV.x - 0.5) * px.x / px.y, SCREEN_UV.y - slit_y);
	float half_h = slit_h - pinch * smoothstep(0.15, 0.95, abs(p.x));
	float d = abs(p.y) - half_h;                                   // < 0: open
	float bar = 0.011 - abs(p.x);                                  // the nasal bar under the brow, below the slit's middle
	d = max(d, p.y > 0.02 ? bar : -1.0);
	float holes = min(breath(p, slit_h + 0.13), breath(p, slit_h + 0.23));
	d = min(d, holes * 0.085);
	float shut = smoothstep(-0.012, 0.010, d);                     // the edge is close to the eye: out of focus
	float rim = smoothstep(0.03, 0.0, abs(d - 0.012)) * step(0.0, d);
	vec3 c = steel + vec3(0.060, 0.058, 0.052) * rim * (p.y > 0.0 ? 1.0 : 0.45);
	COLOR = vec4(c, max(shut, 0.0) * 0.985);
}
