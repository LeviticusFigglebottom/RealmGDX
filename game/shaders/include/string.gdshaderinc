// A bowstring is three to four millimetres thick, less than a pixel a few metres off: it would come and go as he moves. A
// corner of it knows how far it stands from the string's middle (UV2.x, along NORMAL; 0 on everything else) and stands at
// least so far off that the string covers STRING_PX of the picture. `cot`: the lens's 1 / tan(half its height's angle).
const float STRING_PX = 1.5;

vec3 string_corner(vec3 at, vec3 normal, float off, mat4 modelview, float cot, float high_px) {
	if (off <= 0.0) {
		return at;
	}
	vec3 mid = at - normal * off;
	float away = -(modelview * vec4(mid, 1.0)).z;
	float px = 2.0 * max(away, 0.0) / max(cot * high_px, 1.0);      // metres a pixel covers there
	float size = max(length(modelview[0].xyz), 0.0001);
	return mid + normal * max(off, 0.7071 * STRING_PX * px / size);
}
