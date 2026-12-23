// Corner shading without specks. With MSAA a pixel's middle may lie outside the triangle that covers one of its samples, and COLOR is then
// read there, past the triangle's corners: on faces thinner than a pixel it runs far beyond black or white (black, blue and white dots on
// every far edge and roof). `c` is COLOR, `corner` the colour of one corner (a flat varying).
//  - a face so thin that its shading changes much within a pixel takes that corner's colour: no pixel could show the gradient;
//  - any other face keeps its gradient, held within what corner shading can span (`lo` to `hi` times the corner).
vec3 corner_shade(vec3 c, vec3 corner, float lo, float hi) {
	vec3 w = fwidth(c);
	float thin = max(w.r, max(w.g, w.b)) / max(max(corner.r, max(corner.g, corner.b)), 0.001);
	return mix(clamp(c, corner * lo, corner * hi), corner, smoothstep(0.12, 0.40, thin));
}
