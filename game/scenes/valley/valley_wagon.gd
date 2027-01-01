class_name ValleyWagon
extends RefCounted
## The Flagon's wagon in the outlaws' camp on the Watchtower Crag, and Gorm Ironhand's tally in it (the first line, WilkinLine). A
## ValleyLife provider. It stands there from a journey's first hour, asked for or not, with the salt in it and the oil gone; whoever
## looks into it reads where the boy is, and the line begins there for him who never spoke with Marta. When Wilkin is home it is
## fetched. A journey that had ended the older guided road has no wagon.

const ID := "wagon:tally"
const REACH_M := 2.6
const FROM_CAMP_M := [6.5, 8.0, 9.5]        # so far from the middle of the camp, on the flattest ground of that ring
const HALF := Vector2(1.0, 1.7)             # half of its floor, for the lie of the ground
const S := AiVoxelModels.S
const SALT_AT := Vector3(0.0, 0.62, -0.35)

var root: Node3D = null
var _card: InteractionCardPresenter = null
var _acc := 0.0
var _where := Vector3.INF


static func of(lv: Node) -> ValleyWagon:
	return ValleyLife.of(lv).provider("wilkin_wagon") as ValleyWagon


static func _line(lv: Node) -> OrientationLine:
	return OrientationLine.of(lv.get(&"session")) if lv.get(&"session") != null else null


static func _slot(lv: Node) -> int:
	return int(lv.get(&"local_slot"))


## Does it stand there? Until the boy is home, one way or the other.
static func stands(lv: Node) -> bool:
	var l := _line(lv)
	return l != null and l.has_slot(_slot(lv)) and l.is_open(_slot(lv))


func on_valley_tick(lv: Node, dt: float) -> void:
	_acc += dt
	if _acc < 0.5:
		return
	_acc = 0.0
	var on := stands(lv)
	if on and (root == null or not is_instance_valid(root)):
		_put(lv)
	elif not on and root != null and is_instance_valid(root):
		root.queue_free()
		root = null


## Where the mark of the crag stands: at the wagon itself, which is some metres from the middle of the camp.
static func place(lv: Node) -> Vector3:
	var wg := of(lv)
	if wg == null or lv.get(&"combat_encounters") == null or lv.get(&"world") == null:
		return _line(lv).place_pos("crag")
	return wg.root.global_position if wg.root != null and is_instance_valid(wg.root) else wg.spot(lv)


## The flattest place round the camp that has room for it, by the ground alone: the same in every reading of the journey.
func spot(lv: Node) -> Vector3:
	if _where != Vector3.INF:
		return _where
	var w: Object = lv.get(&"world")
	var home: Vector3 = (lv.get(&"combat_encounters") as Object).get(&"_bandit_home")
	var best := INF
	for r: float in FROM_CAMP_M:
		for i in 16:
			var a := TAU * i / 16.0
			var p := Vector2(home.x + cos(a) * r, home.z + sin(a) * r)
			var lo := INF
			var hi := -INF
			for c: Vector2 in [Vector2.ZERO, HALF, -HALF, Vector2(HALF.x, -HALF.y), Vector2(-HALF.x, HALF.y)]:
				var y := float(w.call(&"ground_y_at", p.x + c.x, p.y + c.y))
				lo = minf(lo, y)
				hi = maxf(hi, y)
			if hi - lo < best - 0.02:
				best = hi - lo
				_where = Vector3(p.x, hi, p.y)
	return _where


func _put(lv: Node) -> void:
	var w := lv.get(&"world") as Node3D
	if w == null or lv.get(&"combat_encounters") == null:
		return
	var at := spot(lv)
	root = Node3D.new()
	root.name = "WilkinsWagon"
	w.add_child(root)
	root.global_position = at
	if DisplayServer.get_name() != "headless":
		for part: Dictionary in ((AiVoxelModels.doc().get("assemblies", {}) as Dictionary).get("wagon", []) as Array):
			var m := AiVoxelModels.make(String(part["model"]), true)
			var o: Array = part["at"]
			root.add_child(m)
			m.position = Vector3(float(o[0]), float(o[1]), float(o[2])) * S
		var salt := AiVoxelModels.make("sack", false)          # "Salt, 1: kept."
		root.add_child(salt)
		salt.position = SALT_AT
	var body := StaticBody3D.new()
	body.name = "Solid"
	body.collision_layer = 1
	body.collision_mask = 0
	for box: AABB in PropSolids.boxes("wagon_body"):
		var cs := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = box.size
		cs.shape = b
		cs.position = box.get_center()
		body.add_child(cs)
	root.add_child(body)


# ------------------------------------------------------------------ the interact key

func interact_candidates(lv: Node, pos: Vector3, _fwd: Vector3) -> Array:
	if root == null or not is_instance_valid(root) or _line(lv).fact(_slot(lv), "tally") > 0 or pos.distance_to(root.global_position) > 8.0:
		return []
	return [{"id": ID, "pos": root.global_position + Vector3(0.0, 0.8, 0.0), "reach": REACH_M, "fixed": true}]


func interact_prompt(_lv: Node, _t: Dictionary) -> String:
	return WilkinLine.words("wagon.prompt")


func use_interact_target(lv: Node, _t: Dictionary) -> bool:
	return read(lv)


## Gorm's tally on its card. What it tells is his when he has put it away.
func read(lv: Node) -> bool:
	if _card == null or not is_instance_valid(_card):
		_card = InteractionCardPresenter.new()
		_card.name = "WagonCardPresenter"
		lv.add_child(_card)
		_card.choice_selected.connect(_on_choice.bind(weakref(lv)))
		_card.dismissed.connect(_on_put_away.bind(weakref(lv)))
	var orch: Variant = lv.get(&"hud_orchestrator")
	_card.bind(orch as Object if orch is Object and is_instance_valid(orch) else null, _slot(lv))
	return bool(_card.present({"title": WilkinLine.words("wagon.title"), "subtitle": "", "body": WilkinLine.words("wagon.tally"),
		"choices": [{"id": "keep", "text": WilkinLine.words("wagon.keep"), "enabled": true}], "realm_material": "forge_iron"}).get("ok", false))


func _on_choice(_id: String, ref: WeakRef) -> void:
	_card.dismiss()
	_on_put_away(ref)


func _on_put_away(ref: WeakRef) -> void:
	var lv := ref.get_ref() as Node
	if lv != null and is_instance_valid(lv) and _line(lv) != null:
		_line(lv).set_fact(_slot(lv), "tally")
