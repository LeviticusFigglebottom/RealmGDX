class_name HoldingsBook
extends RefCounted
## What he owns, for the page "Companions & Holdings" and for the map: every lane that keeps such a thing hands its rows over one
## static function `holdings(session, slot) -> Array[Dictionary]`, and this puts them in one list, the most pressing first. It only
## reads; whatever is done with a holding is done where it stands. A lane without the function yet has no rows here.
##
##   row {id, kind (shop | stall | house | estate | wood | cart | hands), name, town, sid ("valley", "s<settlement>"), pos (Vector3 or null),
##        till (-1: it has none), week {tick, takings, goods, wages, rent, tax, robbed, net} ({} before the first settled one),
##        hands [{name, wage, trait}], owed, lost_in_days (-1: in no danger), urgent (the danger AND what stops it, one sentence),
##        cure_pos (Vector3 or null: where that is done), and of a house hearth, lives_here [names], building_id},
##        stock [{good, n}] (what he has brought to its storeroom), and of a cart where_text and goods_text (what he put on it)}

const SOURCES: Array[String] = [
	"res://world/townlife/parts/town_own_trade.gd",          # shops and stalls (W)
	"res://scenes/valley/n/valley_holdings.gd",              # house, estate, wood, cart share, hands (N)
]
const FN := &"holdings"
const KINDS: Array[String] = ["shop", "stall", "house", "estate", "wood", "cart", "hands"]    # theme-lint: ok (ids of the lanes' rows, no words shown)
## The week's lines in the order of a reckoning: what came in, what went out, what was left.
const WEEK: Array[String] = ["takings", "goods", "wages", "rent", "tax", "robbed", "net"]

var _scripts: Array[GDScript] = []


func _init(sources: Array[String] = SOURCES) -> void:
	for path: String in sources:
		if not ResourceLoader.exists(path):
			continue
		var s := load(path) as GDScript
		if s != null and has_static(s, FN):
			_scripts.append(s)


static func has_static(s: GDScript, fn: StringName) -> bool:
	for m: Dictionary in s.get_script_method_list():
		if StringName(String(m["name"])) == fn:
			return true
	return false


## All rows of `slot`, the most pressing first. `deeds`: PropertyDeeds' own of the slot; a house no lane has told of still has its row.
func rows(session: Object, slot: int, deeds: Array[Dictionary] = []) -> Array[Dictionary]:
	var told: Array = []
	if session != null:
		for s: GDScript in _scripts:
			told.append_array(s.call(FN, session, slot) as Array)
	return ordered(told, deeds)


static func ordered(told: Array, deeds: Array[Dictionary] = []) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var seen := {}
	for r_v: Variant in told:
		var r := whole(r_v as Dictionary)
		if r["id"] == "" or seen.has(r["id"]):
			continue
		seen[r["id"]] = true
		out.append(r)
	for d: Dictionary in deeds:
		var id := "house:%d" % int(d["building_id"])
		if not seen.has(id):
			seen[id] = true
			out.append(of_deed(d))
	out.sort_custom(before)
	return out


## A row with every field there, whatever a lane left out.
static func whole(r: Dictionary) -> Dictionary:
	var pos: Variant = r.get("pos")
	var cure: Variant = r.get("cure_pos")
	return {"id": String(r.get("id", "")), "kind": String(r.get("kind", "house")), "name": String(r.get("name", "")), "town": String(r.get("town", "")),
		"sid": String(r.get("sid", "")), "pos": pos if pos is Vector3 else null, "till": int(r.get("till", -1)),
		"week": (r.get("week", {}) as Dictionary).duplicate(), "hands": (r.get("hands", []) as Array).duplicate(true), "owed": int(r.get("owed", 0)),
		"lost_in_days": int(r.get("lost_in_days", -1)), "urgent": String(r.get("urgent", "")), "cure_pos": cure if cure is Vector3 else null,
		"hearth": bool(r.get("hearth", false)), "lives_here": (r.get("lives_here", []) as Array).duplicate(), "building_id": int(r.get("building_id", -1)),
		"where_text": String(r.get("where_text", "")), "goods_text": String(r.get("goods_text", "")), "stock": (r.get("stock", []) as Array).duplicate(true)}


static func of_deed(d: Dictionary) -> Dictionary:
	return whole({"id": "house:%d" % int(d["building_id"]), "kind": "house", "name": String(d["label"]), "town": String(d["settlement_name"]),
		"sid": "s%d" % int(d.get("settlement_id", 0)), "owed": int(d.get("tax_arrears_cp", 0)), "hearth": bool(d.get("hearth_home", false)),
		"building_id": int(d["building_id"])})


## What is lost soonest first, then what is owed, then his home, then by name.
static func before(a: Dictionary, b: Dictionary) -> bool:
	for k: Array in [[_haste(a), _haste(b)], [0 if int(a["owed"]) > 0 else 1, 0 if int(b["owed"]) > 0 else 1], [0 if a["hearth"] else 1, 0 if b["hearth"] else 1]]:
		if k[0] != k[1]:
			return k[0] < k[1]
	return String(a["name"]) + String(a["id"]) < String(b["name"]) + String(b["id"])


static func _haste(r: Dictionary) -> int:
	return int(r["lost_in_days"]) if int(r["lost_in_days"]) >= 0 else (1 << 30)


static func pressing(rows_in: Array[Dictionary]) -> int:
	var n := 0
	for r: Dictionary in rows_in:
		n += 1 if String(r["urgent"]) != "" or int(r["lost_in_days"]) >= 0 else 0
	return n


## The settlement's number in a sid, 0 at home and for none.
static func settlement_of(sid: String) -> int:
	return int(sid.substr(1)) if sid.begins_with("s") and sid.substr(1).is_valid_int() else 0


## What a lane's row lacks, [] for a sound one: a loss that is coming is said with what stops it (how much), never the danger alone.
static func faults(r_in: Dictionary) -> Array[String]:
	var r := whole(r_in)
	var out: Array[String] = []
	for k: String in ["id", "name", "town", "sid"]:
		if r[k] == "":
			out.append("no " + k)
	if not (r["kind"] in KINDS):
		out.append("kind " + String(r["kind"]))
	if int(r["lost_in_days"]) >= 0 and r["urgent"] == "":
		out.append("lost in %d days and not said" % int(r["lost_in_days"]))
	if r["urgent"] != "" and int(r["owed"]) > 0 and not String(r["urgent"]).contains(str(int(r["owed"]))):
		out.append("the danger without the sum that stops it")
	var week: Dictionary = r["week"]
	if not week.is_empty() and int(week.get("tick", 0)) <= 0:
		out.append("a week without its day")
	return out
