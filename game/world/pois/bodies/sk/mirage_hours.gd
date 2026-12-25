extends Node3D
## Shown while the sand is hot, by the hour of the bodies' stand (the studio has none: then it is always hot).

const DAY := [8.0, 17.8]

var _stand: PoiBodyStand = null


func _enter_tree() -> void:
	var n := get_parent()
	while n != null and not (n is PoiBodyStand):
		n = n.get_parent()
	_stand = n as PoiBodyStand


func _process(_dt: float) -> void:
	var h := float(_stand.get(&"_hour")) if is_instance_valid(_stand) else 12.0
	h = DayLight.sun_hour(h)
	visible = h >= float(DAY[0]) and h < float(DAY[1])
