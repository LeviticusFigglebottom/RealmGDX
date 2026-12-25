// What lies under a jetty's boards: water and wet sand gave back the open sky there, so that the dark under the deck was as bright as the
// way out of it, and its posts seemed to hang. VoxelOverworld sets the rectangles (VoxelOverworld.deck_shade): x0, z0, x1, z1 in metres.
global uniform vec4 deck_a;
global uniform vec4 deck_b;

float deck_in(vec2 p, vec4 r) {
	vec2 d = min(p - r.xy, r.zw - p);
	return smoothstep(-0.15, 0.95, min(d.x, d.y));
}

// 0 in the open, 1 well under the boards; light comes in for a metre from the edge.
float under_deck(vec2 p) {
	return max(deck_in(p, deck_a), deck_in(p, deck_b));
}
