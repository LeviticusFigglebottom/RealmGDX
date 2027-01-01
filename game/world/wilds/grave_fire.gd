class_name GraveFire
extends RefCounted
## A dead man who walks by night lies in his grave by day (WildArts `grave`). Whoever stands over him then with a torch or a lantern burning
## can put it to him, and that is the end of him. Who has no light is not told here: the people of the place say it (his rumours). ValleyLife's.

const REACH_M := 2.4
const Words := preload("res://ui/kit/screen_words.gd")


func _wild(lv: Node) -> WildMonsters:
	var w: Variant = lv.get(&"world") if lv != null else null
	var m: Variant = (w as Object).get(&"wild_monsters") if w is Object and is_instance_valid(w) else null
	return m as WildMonsters if m is Object and is_instance_valid(m) else null


func interact_candidates(lv: Node, pos: Vector3, _fwd: Vector3) -> Array:
	var wild := _wild(lv)
	if wild == null or not WeHandLight.burning(lv):
		return []
	var his := WildArts.asleep_at(wild, pos, REACH_M)
	if his.is_empty():
		return []
	return [{"id": "graves:him", "pos": (his[0] as WildBestiary).cell_to_world(his[1].cell), "reach": REACH_M, "fixed": true}]


func interact_prompt(_lv: Node, _t: Dictionary) -> String:
	return Words.raw("valley.grave.burn")


func use_interact_target(lv: Node, t: Dictionary) -> bool:
	var wild := _wild(lv)
	var his := WildArts.asleep_at(wild, t["pos"], REACH_M) if wild != null and WeHandLight.burning(lv) else []
	if his.is_empty():
		return false
	if WildArts.set_alight(his[0], his[1], int(lv.get(&"local_slot"))):
		var hud: Variant = lv.get(&"hud")
		if hud is Object and is_instance_valid(hud) and (hud as Object).has_method(&"show_toast"):
			(hud as Object).call(&"show_toast", Words.w("valley.grave.burnt"))
	return true
