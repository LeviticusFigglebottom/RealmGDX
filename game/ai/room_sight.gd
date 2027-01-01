class_name RoomSight
extends RefCounted
## Who can be seen through a walled room's openings, for whoever draws people: one inside is not drawn while every eye is
## outside and none could look at them through an opening, and the other way round. For any room of a landscape
## (`walled_rooms()`), a room being {room_center, room_half, floor_y, top_y} and its `openings`
## [{at: Vector3 (its middle), out: Vector3 (level, out of the room), width}]; without `openings` its one `door` with
## `out_dir` and `door_width`. An opening is whatever can be looked through; lit panes are solid and are none.
## Pure. It errs on the side of being seen: heights are left out, an eye counts as SPARE_M wide (the camera swings, a rider
## comes on at 14 m/s, and a figure takes 0.35 s to come), a body as BODY_M wide, and near the room all are drawn.

const NEAR_M := 14.0        # an eye outside this near the walls sees all inside
const SPARE_M := 5.0        # an eye stands for every place this near it
const BODY_M := 0.7         # half a body's width, arms out, and what is in the hand
const CAST_M := 12.0        # one outside this near an opening may throw a shadow or a lantern's light in


static func inside(room: Dictionary, p: Vector3) -> bool:
	var c: Vector3 = room["room_center"]
	var h: Vector3 = room["room_half"]
	return absf(p.x - c.x) <= h.x and absf(p.z - c.z) <= h.z and p.y >= c.y - 0.5 and p.y <= float(room["top_y"])


static func openings(room: Dictionary) -> Array:
	return room["openings"] if room.has("openings") else [{"at": room["door"], "out": room["out_dir"], "width": room["door_width"]}]


## Whether an eye at `eye` might see somebody who stands or sits at `p`, as far as the walls of `room` go.
static func may_see(room: Dictionary, eye: Vector3, p: Vector3) -> bool:
	var eye_in := inside(room, eye)
	if eye_in == inside(room, p):
		return true
	var c: Vector3 = room["room_center"]
	var h: Vector3 = room["room_half"]
	if not eye_in and Vector2(maxf(absf(eye.x - c.x) - h.x, 0.0), maxf(absf(eye.z - c.z) - h.z, 0.0)).length() < NEAR_M:
		return true
	for o: Dictionary in openings(room):
		var at: Vector3 = o["at"]
		var out: Vector3 = o["out"]
		var n := Vector2(out.x, out.z)
		var e := Vector2(eye.x - at.x, eye.z - at.z)
		var q := Vector2(p.x - at.x, p.z - at.z)
		if eye_in and q.length() < CAST_M:
			return true
		if not eye_in:
			n = -n                                      # `n`: from the eye's side of the opening to the other's
		var past := q.dot(n)                            # how far behind the opening the other is
		var off := -e.dot(n)                            # how far before it the eye is
		if past <= 0.0 or off < -SPARE_M:
			continue
		var t := n.orthogonal()
		var w := float(o["width"]) * 0.5 + BODY_M
		var qs := q.dot(t)
		var es := e.dot(t)
		var lo := INF
		var hi := -INF
		for d: float in [maxf(off - SPARE_M, 0.0), off + SPARE_M]:
			for edge: float in [-w, w]:
				var s := edge + (edge - qs) * d / maxf(past, 0.1)       # where the line from the other past this edge comes to
				lo = minf(lo, s)
				hi = maxf(hi, s)
		if es > lo - SPARE_M and es < hi + SPARE_M:
			return true
	return false


## Whether any of `eyes` might see somebody at `p`, past the walls of all `rooms`. Without an eye: yes.
static func any_sees(rooms: Array, eyes: Array, p: Vector3) -> bool:
	if rooms.is_empty() or eyes.is_empty():
		return true
	for e: Vector3 in eyes:
		var hid := false
		for r: Dictionary in rooms:
			if not may_see(r, e, p):
				hid = true
				break
		if not hid:
			return true
	return false
