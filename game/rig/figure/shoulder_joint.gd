class_name ShoulderJoint
extends RefCounted
## What closes a shoulder. The arm's skin has a round head and the trunk a round end of the same size round the same middle
## (FigureBody._shoulder): head in socket, no air between them however the arm is turned. But the bone the arm hangs on is a
## hand's breadth further out than that middle, and a far reach brings the bone forward as well, so the skin's head wandered up
## to 12 cm out of its socket (the owner, 23 December: "gaps in the arm > torso"). So the skin is drawn from the socket to the
## elbow: the elbow stays where the bone has it, the head stays in the trunk, and the sleeve between is as long as it must be.

const ARMS: Array[int] = [3, 6]        # RigParts.BONES: upper_arm_r, upper_arm_l
const TRUNK := 1


## Where to draw the arm's skin whose bone is at `now` (in the trunk's space, metres): its head, `head` on the arm, goes to
## `socket` on the trunk, and `elbow` stays.
static func fit(now: Transform3D, head: Vector3, elbow: Vector3, socket: Vector3) -> Transform3D:
	var e := now * elbow
	var was := now * head - e
	var to := socket - e
	var long := was.length()
	if long < 0.001 or to.length() < 0.001:
		return now
	var way := was / long
	var k := to.length() / long - 1.0
	var pull := Basis(Vector3.RIGHT + way * (k * way.x), Vector3.UP + way * (k * way.y), Vector3.BACK + way * (k * way.z))
	var turn := Basis(Quaternion(way, to.normalized())) * pull
	return Transform3D(turn * now.basis, e + turn * (now.origin - e))
