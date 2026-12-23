extends RefCounted
## Who lives in the walked town's named houses, for the growing of their insides: the theme's `towns/homes.json`.
## A home is {wealth, role, also: [role], household, nature: [id]}. ValleySitePlan writes it on the site (`home`), and
## everything that grows that house (VoxelCraftJob, CraftCellPatch, ValleyMatterSite) hands it to `settle`, which puts
## it over the plan's drawn household after CottageGrammar.plan_for: walls, roof, door and chimney are the seed's, only
## CottageInterior reads it. `tag` is its part of the craft keys: a house without a home keys and grows as before.
## A row with a `trade` is no home but that trade's house, its keeper at work in it (TradeRooms; the smithy's builder has
## furnished it already: BuilderLooks). A row with `own` is a house for the player to own and furnish. Read on the main thread (`all`); the workers get their own copies with the site.

const DATA_SUB := "towns/homes.json"
const _ThemeData := preload("res://themes/theme_data.gd")


static func doc() -> Dictionary:
	var v: Variant = _ThemeData.load_json(DATA_SUB)
	return v if v is Dictionary else {}


## site id -> home.
static func all() -> Dictionary:
	var v: Variant = doc().get("homes", {})
	return v if v is Dictionary else {}


## "" for a site that has no home; else its content, in a fixed order.
static func tag(site: Dictionary) -> String:
	var v: Variant = site.get("home")
	if not (v is Dictionary) or (v as Dictionary).is_empty():
		return ""
	var h: Dictionary = v
	var kind := "own:" if bool(h.get("own", false)) else ""
	if h.has("trade"):
		kind = String(h["trade"]) + ":"
	return "|h:%s%s,%s,%s,%d,%s" % [kind, String(h.get("wealth", "")), String(h.get("role", "")), "+".join(PackedStringArray(h.get("also", []))),
		int(h.get("household", 0)), "+".join(PackedStringArray(h.get("nature", [])))]


## Puts the home over the household the grammar drew. A house nobody lives in (burnt, ruined) stays empty.
static func settle(plan: BuildingPlan, home: Dictionary) -> void:
	if home.is_empty() or plan.interior.is_empty():
		return
	var it: Dictionary = plan.interior.duplicate(true)
	if home.has("trade"):
		it["trade"] = StringName(String(home["trade"]))
	if bool(home.get("own", false)):
		it["own"] = true                         # the player's: bare but for the bed, the chest, the hearth and the pegs
	it["wealth"] = StringName(String(home.get("wealth", it["wealth"])))
	it["role"] = StringName(String(home.get("role", it["role"])))
	it["household"] = clampi(int(home.get("household", it["household"])), 1, 6)
	it["door_clear"] = 32                        # visitors come in: 2 m clear behind the door, as in the country's houses
	var also: Array[StringName] = []
	for r: Variant in home.get("also", []):
		also.append(StringName(String(r)))
	it["also"] = also
	var nature: Array[StringName] = []
	for n: Variant in home.get("nature", []):
		nature.append(StringName(String(n)))
	it["nature"] = nature
	if nature.has(&"orderly"):
		it["clutter"] = 0.6
	elif nature.has(&"hoarder"):
		it["clutter"] = 1.8
	plan.interior = it
