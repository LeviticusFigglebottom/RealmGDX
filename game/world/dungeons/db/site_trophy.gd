class_name SiteTrophy
extends RefCounted
## Cloud DB: the one thing taken from a slain boss by hand (docs/cloud/db/LOOT.md "The trophy"). The hoard goes into the
## pack as before; one thing stays with the body until a player takes it with the interact key (DbBossLive's point
## "trophy", the site's own prompt). It belongs to the place: whoever takes it first has it, once, for good.
## Which thing: the body's own file (`trophy: {item, piece}`), else the theme's catalogue (loot.json "trophies", a row's
## `bosses`), else the catalogue's row for no boss in particular.
## Saved in SiteDungeonSave (DUNG 255, the site's optional set "trophy", written only when there is one):
##   "at:<level>:<x>:<y>:<z>"  where it lies, a stand cell of the level's own frame     "item:<catalogue id>"     "taken"
## so it lies there after a save, a week away, or a body that is gone.
## What draws it reads `state`: {state "" | "open" | "taken", item, name, past, level, cell, species, piece}.

const SET := "trophy"
const S := 1.0 / 16.0
const ALONE := "alone:"          # a mark in a level's list of slain packs, never saved
const CLEAR_VOX := 28.0          # so far from another point the key means only this one (halved, then dropped, in a cramped hall)
const NONE := {state = "", item = "", name = "", past = "", level = -1, cell = Vector3i.ZERO, species = "", piece = ""}

static var show_path := "res://creatures/lord_show.gd"   # the figures' lane's; tests set a stand-in


# ------------------------------------------------------------------ reading

static func _tags(save: SiteDungeonSave, site_id: String) -> Array:
	return (save.shared.get(site_id, {}) as Dictionary).get(SET, []) if save != null else []


## {level, cell, item, taken} of a site's saved tags, {} when they hold no whole trophy (a damaged row lies nowhere).
static func parse(tags: Array) -> Dictionary:
	var out := {taken = tags.has("taken")}
	for t_v: Variant in tags:
		var p := String(t_v).split(":")
		if p.size() == 5 and p[0] == "at" and Array(p.slice(1)).all(func(q: String) -> bool: return q.is_valid_int()):
			out["level"] = int(p[1])
			out["cell"] = Vector3i(int(p[2]), int(p[3]), int(p[4]))
		elif p.size() == 2 and p[0] == "item":
			out["item"] = p[1]
	return out if out.has("cell") and out.has("item") else {}


static func is_open(session: Object, site_id: String) -> bool:
	var row := parse(_tags(SiteDungeonSave.of(session), site_id)) if session != null else {}
	return not row.is_empty() and not bool(row.taken)


## The trophy of `site_id` as the world knows it. `plan` and `near` (the roster's when left out) give its name.
static func state(session: Object, site_id: String, plan: Dictionary = {}, near: Dictionary = {}) -> Dictionary:
	var row := parse(_tags(SiteDungeonSave.of(session), site_id)) if session != null else {}
	if row.is_empty():
		return NONE.duplicate()
	if plan.is_empty() and session.has_method(&"ensure_site_dungeon_roster"):
		var roster: Dictionary = session.call(&"ensure_site_dungeon_roster")
		plan = (roster.get("plans_by_site_id", {}) as Dictionary).get(site_id, {})
		near = (roster.get("near_by_site_id", {}) as Dictionary).get(site_id, {})
	var cr := SiteLootCatalog.get_default().row("trophies", String(row.item))
	var species := figure_of(plan)
	return {state = "taken" if bool(row.taken) else "open", item = String(row.item), level = int(row.level), cell = row.cell,
		name = String(cr.get("name", row.item)).replace("{boss}", boss_name(plan, near)), past = String(cr.get("past", "")),
		use = String(cr.get("use", "")), worn = String(cr.get("worn", "")), town = String(cr.get("town", "")),
		species = species, piece = String(body_row(species).get("piece", ""))}


static func boss_name(plan: Dictionary, near: Dictionary) -> String:
	return String(DbBossBook.card(plan, near).get("name", ""))


## Catalogue line `key` about trophy `t` (a `state`).
static func words(key: String, t: Dictionary) -> String:
	var n := String(t.get("name", ""))
	return SiteLootCatalog.get_default().text(key).replace("{item}", n.substr(0, 1).to_lower() + n.substr(1)).replace("{past}", String(t.get("past", ""))).replace("{use}", String(t.get("use", ""))).strip_edges()


## How his thing is seen on the lord of `plan` ("" for one that leaves only a token).
static func worn(plan: Dictionary, boss_id: String) -> String:
	return String(SiteLootCatalog.get_default().row("trophies", item_for(plan, boss_id)).get("worn", ""))


## What the nearest village says of the thing while `slot` has it with him: "" when it is not his, or sold.
static func town_line(session: Object, slot: int, site_id: String) -> String:
	var row := parse(_tags(SiteDungeonSave.of(session), site_id))
	var led := SiteLoot.ledger_of(session, slot)
	if row.is_empty() or not bool(row.taken) or led == null or not led.is_slot_active(slot):
		return ""
	var items: Dictionary = led.slot_state(slot).get("items", {})
	for iid: Variant in items.keys():
		var m := SiteLootGrant.meta(items[iid] as ItemModel)
		if String(m.get("cls", "")) == "trophy" and String(m.get("site", "")) == site_id:
			return String(SiteLootCatalog.get_default().row("trophies", String(row.item)).get("town", ""))
	return ""


# ------------------------------------------------------------------ which thing, and where

## The figure the boss of `plan` wears: his own `body` when he is fielded in it (DbBossBook.body_of), else his species'.
static func figure_of(plan: Dictionary) -> String:
	var own := DbBossBook.body_of(plan)
	return own if own != "" else String(DbBossBook.boss_pack(plan).get("species", ""))


## The body file's own row {item, piece} ({} when it names none).
static func body_row(figure: String) -> Dictionary:
	if figure == "" or not CreatureLibrary.has(figure):
		return {}
	var v: Variant = CreatureLibrary.spec_of(figure).get("trophy", {})
	var t: Dictionary = v if v is Dictionary else {}
	if not t.has("piece") and not (t.get("parts", []) as Array).is_empty():       # the lords' files name the parts of it: drawn on the body, and lying by it after
		t = t.duplicate()
		t["piece"] = String(t.parts[0])
	return t


## The body file's point `trophy` (life.points), metres from its feet as it stands facing +Z; zero when it has none.
static func body_point(figure: String) -> Vector3:
	if figure == "" or not CreatureLibrary.has(figure):
		return Vector3.ZERO
	var life: Dictionary = CreatureLibrary.spec_of(figure).get("life", {})
	var at: Array = ((life.get("points", {}) as Dictionary).get("trophy", {}) as Dictionary).get("at", [])
	return Vector3(float(at[0]), float(at[1]), float(at[2])) * S if at.size() == 3 else Vector3.ZERO


## Where the thing is of a body `figure` that lies at `lies_at` (`alone`: only the thing lies there), in the world: the
## figures' own answer (LordShow.trophy_at) once their class is in the tree, else the body file's point as it stood.
static func lies(figure: String, lies_at: Transform3D, alone: bool) -> Vector3:
	var show := _show_script()
	if show != null and not body_row(figure).is_empty():
		for m: Dictionary in show.get_script_method_list():
			if String(m.name) == "trophy_at" and (m.args as Array).size() == 3:
				# signal_fit: ok (LordShow comes with the bosses' bodies; asked for by name and by its three values just above)
				var v: Variant = show.call(&"trophy_at", CreatureLibrary.spec_of(figure), lies_at if int(m.args[1].type) in [TYPE_NIL, TYPE_TRANSFORM3D] else (lies_at.origin as Variant), alone)
				if v is Vector3 and (v as Vector3).is_finite():
					return v
	return lies_at.origin if alone else lies_at * (body_point(figure) * Vector3(1.0, 0.0, 1.0))


static func _show_script() -> Script:
	return load(show_path) as Script if ResourceLoader.exists(show_path) else null


## `slain` (the packs a level leaves out) with the mark that fields the boss's body, dead, for his thing alone to be
## shown by his figure: only while it is open and only for a body whose figure draws it (main thread; DbBossLive._field_alone).
static func with_alone(slain: Array, save: SiteDungeonSave, site_id: String, plan: Dictionary) -> Array:
	var row := parse(_tags(save, site_id))
	if not row.is_empty() and not bool(row.taken) and String(body_row(figure_of(plan)).get("piece", "")) != "" and ResourceLoader.exists(show_path):
		slain.append(ALONE + SiteDungeonSave.pack_key(DbBossBook.boss_pack(plan)))
	return slain


## Is occupant row `r` left out of a level whose packs `slain` are down (every body of them but one that `with_alone` marks)?
static func left_out(r: Dictionary, slain: Array) -> bool:
	var key := String(r.get("pack_key", ""))
	return (slain.has(key) or slain.has(String(r.get("id", "-")))) and not is_alone(r, slain)


static func is_alone(r: Dictionary, slain: Array) -> bool:
	return bool(r.get("boss", false)) and slain.has(ALONE + String(r.get("pack_key", "")))


## The catalogue id of what boss `boss_id` of `plan` leaves.
static func item_for(plan: Dictionary, boss_id: String) -> String:
	var rows := SiteLootCatalog.get_default().section("trophies")
	var own := String(body_row(figure_of(plan)).get("item", ""))
	if rows.get(own) is Dictionary:
		return own
	var any := ""
	for id: String in SiteLootCatalog._ids(rows):
		var bs: Array = (rows[id] as Dictionary).get("bosses", [])
		if bs.has(boss_id):
			return id
		if bs.is_empty() and any == "":
			any = id
	return any


## The stand cell of `reach` (cells from `origin`) nearest the absolute cell `want`, clear of every cell of `avoid`;
## a cramped place gives it with less room about it. `want` itself when the level has no floor to give.
static func spot(reach: Dictionary, want: Vector3i, origin: Vector3i, avoid: Array[Vector3i]) -> Vector3i:
	for k: float in [1.0, 0.5, 0.0]:
		var clear := CLEAR_VOX * k
		var best := want
		var bd := INF
		for q_v: Variant in reach:
			var c: Vector3i = (q_v as Vector3i) + origin
			var d := float((c - want).length_squared())
			if d > bd or (d == bd and not c < best) or not SiteDungeonOccupants._clear(reach, q_v as Vector3i):
				continue
			var ok := true
			for a: Vector3i in avoid:
				if Vector3(c).distance_to(Vector3(a)) < clear:
					ok = false
					break
			if ok:
				bd = d
				best = c
		if bd < INF:
			return best
	return want


# ------------------------------------------------------------------ what happens

static func lay_arg(level: int, c: Vector3i, item: String) -> String:
	return "%d:%d:%d:%d:%s" % [level, c.x, c.y, c.z, item]


## ValleySession.record_site_dungeon_progress, actions "trophy_lay" (arg `lay_arg`: the body fell) and "trophy_take".
## Returns {ok, first, events, why}. Laid once a site; taken once a site, and only when the thing is in the pack.
static func apply(session: Object, save: SiteDungeonSave, slot: int, site_id: String, action: String, arg: String, plan: Dictionary, near: Dictionary) -> Dictionary:
	if not SiteDungeonSave.is_valid_slot(slot) or site_id == "":
		return _no("no_site")
	var tags := _tags(save, site_id)
	if action == "trophy_lay":
		var p := arg.split(":")
		if not tags.is_empty():
			return _no("already_laid")
		if p.size() != 5 or not (SiteLootCatalog.get_default().section("trophies").get(p[4]) is Dictionary):
			return _no("no_such_trophy")
		var at := "at:" + ":".join(p.slice(0, 4))
		if parse([at, "item:" + p[4]]).is_empty():
			return _no("no_such_spot")
		var a := [at, "item:" + p[4]]
		a.sort()
		save._site(site_id)[SET] = a
		return {ok = true, first = true, events = [], why = ""}
	var row := parse(tags)
	if row.is_empty():
		return _no("no_trophy")
	if bool(row.taken):
		return _no("trophy_taken")
	var led := SiteLoot.ledger_of(session, slot)
	if led == null:
		return _no("no_pack")
	var r: Dictionary = led.submit_command(slot, "add_site_find", {site_id = site_id, room_id = "", place = SiteLoot._place(session, plan),
		finds = [{cls = "trophy", id = String(row.item), boss_name = boss_name(plan, near)}], cp = 0, goods = []})
	if not bool(r.get("ok", false)):
		return _no("not_carried")
	SiteDungeonSave._add(tags, "taken")
	var dh: Variant = session.get(&"deed_history")
	if dh is Array:
		(dh as Array).append({"tick": DbBossEnd.tick(session), "slot": slot, "deed_kind": "site_dungeon_trophy", "source": "db_loot",
			"site_id": site_id, "item_ids": (r.get("item_ids", []) as Array).duplicate()})
	return {ok = true, first = true, events = [], why = ""}


static func _no(why: String) -> Dictionary:
	return {ok = false, first = false, events = [], why = why}


# ------------------------------------------------------------------ until it is drawn

## The thing itself (DbLordThing), or for one without a form a plain small thing that catches the light: for a body whose file names no piece.
static func stand_in(item := "") -> Node3D:
	var own := DbLordThing.node(item, true)
	if own != null:
		own.name = "SiteTrophy"
		return own
	var mi := MeshInstance3D.new()
	mi.name = "TrophyStandIn"
	var m := BoxMesh.new()
	m.size = Vector3(4.0, 2.0, 3.0) * S
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color.html(String(SiteLootCatalog.get_default().section("trophies").get("_stand_in", "")))
	mat.roughness = 0.5
	m.material = mat
	mi.mesh = m
	var n := Node3D.new()
	n.name = "SiteTrophy"
	mi.position = Vector3(0.0, S, 0.0)
	n.add_child(mi)
	return n
