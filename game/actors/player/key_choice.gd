class_name KeyChoice
extends RefCounted
## Which of several things in reach the interact key is for: what he looks at, before what stands at his elbow. One measure
## for all who choose (puzzles, doors, chests, clues; people and doors in the open). The smallest wins; whether a thing is in
## reach at all is the caller's to say, by its plain distance.
## Learned on a row of levers half a stride apart: a weight by the cosine is flat near the middle, and the nearer neighbour,
## 25 degrees off, still won from 10 places. It goes by the angle itself. Test: test_site_puzzles_by_hand, PH5.

static var planted_elbow := false      # tests only: the weights by which the bell at his elbow won


## How far a thing `off` from him (its place less his) counts while he looks along `face`; thirty degrees off counts three
## times as far as straight ahead. `face` ZERO (nobody looks): the plain distance.
static func eyed(off: Vector3, face: Vector3) -> float:
	var d := off.length()
	if face == Vector3.ZERO:
		return d
	var flat := Vector3(off.x, 0.0, off.z)
	if flat.length() < 0.05:
		return d * 0.4
	var ang := Vector3(face.x, 0.0, face.z).angle_to(flat)
	return d * (minf(0.4 + 1.6 * ang, 2.2) if not planted_elbow else 1.25 - 0.45 * cos(ang))


## Which way he looks: along the lens (`cam_yaw`, PlayerController), for walking by a row of levers his body looks down the
## row and he at the wall. Where the lens looks back at him it is his own front.
static func looks(body: Node3D, cam_yaw: float) -> Vector3:
	var own := body.global_basis.z
	var lens := -Vector3(sin(cam_yaw), 0.0, cos(cam_yaw))
	return lens if lens.dot(own) > -0.2 else own
