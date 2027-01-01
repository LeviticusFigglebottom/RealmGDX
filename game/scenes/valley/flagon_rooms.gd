class_name FlagonRooms
extends RefCounted
## One small thing in each room over the Flagon's hall that can be read or used: the book in the window seat, the drovers' dice,
## Marta's chart, the cloth merchant's book, the letter the last guest left. FlagonHall asks here and shows the card.
## The places are data (data/ai/flagon_hall.json, `rooms`); nothing here is kept in a journey.

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const IDS: Array[String] = ["seat_book", "dice", "chart", "accounts", "letter"]
const THROW := "throw_dice"

static var thrown := 0


static func has(id: String) -> bool:
	return id in IDS


## The thing's place in the valley; INF when this journey's hall has no such rooms.
static func at(hall: FlagonHall, id: String) -> Vector3:
	var lv := hall.host as LivingValley
	if lv == null or lv.session == null or lv.session.rooms_rev < RoomsSwitch.UPPER_FLOOR or not FlagonDoor.of(lv).own_hall():
		return Vector3.INF
	var land := lv.world.landscape
	for st: Dictionary in land.site_plan.sites:
		if String(st["type"]) == "tavern_hall":
			var p: Vector2 = st["pos"]
			var y: float = float(st["y"]) if st.has("y") else land.voxel_field.height_at(p.x, p.y)
			var o: Array = (AiData.load_doc("flagon_hall").get("rooms", {}) as Dictionary)[id]
			return Transform3D(Basis(Vector3.UP, float(int(st["rot"])) * PI * 0.5), Vector3(p.x, y, p.y)) * (Vector3(float(o[0]), float(o[1]), float(o[2])) / 16.0)
	return Vector3.INF


static func candidates(hall: FlagonHall, pos: Vector3) -> Array:
	var out: Array = []
	var reach := FlagonHall.num("reach_m")
	for id in IDS:
		var p := at(hall, id)
		if p.is_finite() and p.y - pos.y > -0.4 and p.y - pos.y < 1.6 and Vector2(p.x - pos.x, p.z - pos.z).length() <= reach + 0.5:
			out.append({"id": "hall:" + id, "kind": FlagonHall.KIND, "ref": id, "pos": Vector3(p.x, pos.y, p.z), "reach": reach, "fixed": true})
	return out


static func prompt(id: String) -> String:
	return "[@interact] " + ScreenWords.w("valley.hall.prompt_" + id)


static func card(id: String) -> Dictionary:
	var rows: Array = []
	if id == "dice":
		rows.append({"id": THROW, "text": ScreenWords.w("valley.hall.dice_throw"), "hint": ScreenWords.w("valley.hall.dice_throw_hint"), "enabled": true})
	rows.append({"id": "leave", "text": ScreenWords.w("valley.land.leave"), "hint": "", "enabled": true})
	return {"title": ScreenWords.w("valley.hall.%s_title" % id), "subtitle": ScreenWords.w("valley.needs.the_sunken_flagon"),
		"body": ScreenWords.w("valley.hall.%s_body" % id), "choices": rows}


## Nothing hangs on it: two dice, another throw each time.
static func throw_dice(hall: FlagonHall) -> Dictionary:
	thrown += 1
	var h := hash([int(hall._store().tick), thrown])
	var a := posmod(h, 6) + 1
	var b := posmod(h / 7, 6) + 1
	WorldAudioBridge.told(hall.host, "hand.sets")
	return {"ok": true, "a": a, "b": b, "line": ScreenWords.w("valley.hall.dice_pair" if a == b else "valley.hall.dice_thrown", {"a": a, "b": b})}
