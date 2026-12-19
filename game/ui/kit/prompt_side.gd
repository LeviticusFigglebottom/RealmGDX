extends RefCounted
## First-look round nine: which side of the bottom prompt band an interact prompt stands on, from where its target is on
## screen: 0 (left) or 1 (right). The hero fills the middle of a third-person picture, so a prompt never sits on him;
## a target dead ahead puts it right. Unknown or behind the lens: the side it already had.


static func of(cam: Camera3D, at: Variant, was: float) -> float:
	if cam == null or not (at is Vector3):
		return was
	var p: Vector3 = at
	if cam.is_position_behind(p + Vector3(0, 1.2, 0)):
		return was
	var vw := cam.get_viewport().get_visible_rect().size.x if cam.get_viewport() != null else 0.0
	if vw <= 0.0:
		return was
	var x := cam.unproject_position(p + Vector3(0, 1.2, 0)).x / vw
	if was == 0.0:                       # a little give either way, so a target near the middle does not flicker
		return 1.0 if x > 0.53 else 0.0
	return 0.0 if x < 0.47 else 1.0
