class_name AssemblyFloor
extends RefCounted
## Who has which place where something is decided, for a hall that gives no spots of its own (docs/prod/settle/FORMS.md): the
## head at the far end (z -), the way in from z +, all in metres round the middle of the floor, all on it but the head's.
##
##   council  a horseshoe: the head raised, the elders seated down both sides, the floor between them clear for whoever has the
##            word, the commons standing outside it, open toward the way in
##   court    the judge raised, the clerk at hand; the accused alone on the floor, a watchman a step behind each shoulder; the
##            witness to one side, the one who was wronged to the other; the crowd behind a rail; where it opens in the middle is the player's place, with the accused straight before him
##
## Those of one mind stand together: `side` -1 is against, 1 is for, and when it is decided the two halves draw apart.

const STEP_M := 0.34               # the head's place over the floor
const RAIL_Z := 2.35
const GAP := 1.0                   # the rail opens this far to either side of the middle
## How a people sits when it decides: [how the body sits, what is under it].
const SEATS := {
	"hearthfolk": [&"sit", "bench"], "fjordfolk": [&"sit", "log"], "imperial": [&"sit", "stone"], "clanfolk": [&"sit", "boulder"], "fenfolk": [&"sit", "bench"],
	"wellfolk": [&"sit_ground", "carpet"], "steppe_riders": [&"sit_ground", "hide"], "canopy_kin": [&"sit_ground", "mat"], "hedgefolk": [&"sit", "stump"], "forgefolk": [&"sit", "stone"]}
const RADIUS := 2.5


## {rows: [{place, pos, yaw, sit, side}], mid, out, player_listen: {pos, yaw}, player_step_in: {pos, yaw}, rail}
##   bench    the same in the open, round a table and a dock bench that stand there (the valley's bench of justice)
static func places(kind: String, folk: String, elders := 6, commons := 8) -> Dictionary:
	var sit: StringName = (SEATS.get(folk, SEATS["hearthfolk"]) as Array)[0]
	var rows: Array = []
	var out := {"rows": rows, "mid": Vector3(0, 0, 0.1 if kind == "court" else -0.1), "out": Vector3(0, 0, 7.0), "led": Vector3(-4.6, 0, 1.45), "rail": kind == "court"}
	if kind == "bench":              # the court in the open (ValleyCourt): the clerk's table at the origin, his stool behind it, the dock's bench before it
		out.merge({"mid": Vector3(0, 0, 1.38), "out": Vector3(0, 0, 8.5), "led": Vector3(-3.8, 0, 2.1)}, true)
		rows.append(_row("judge", Vector3(0, 0, -0.88), Vector3.ZERO, &"sit", 0))
		rows.back()["rise"] = Vector3(-0.55, 0, 0.0)          # beside his stool: before it is the table
		rows.append(_row("accused", Vector3(0, 0, 1.38), Vector3.ZERO, &"sit", 0))
		for sd: int in [-1, 1]:
			rows.append(_row("guard", Vector3(sd * 0.95, 0, 2.15), Vector3(sd * 0.95, 0, -3), &"", 0))
		rows.append(_row("wronged", Vector3(2.2, 0, 0.5), Vector3(0, 0, 0.4), &"", 1))
		for i in commons:
			var sd := -1 if i % 2 == 0 else 1
			var n := i / 2
			rows.append(_row("hearer", Vector3(sd * (1.15 + 0.86 * (n % 3) + 0.3 * (n / 3)), 0, 3.5 + 0.85 * (n / 3) - 0.3 * (n % 3)), Vector3.ZERO, &"", sd))
		out["player_listen"] = {"pos": Vector3(0, 0, 3.7), "yaw": PI}
		out["player_step_in"] = {"pos": Vector3(-1.5, 0, 0.9), "yaw": PI}
		return out
	if kind == "court":
		rows.append(_row("judge", Vector3(0, STEP_M, -2.7), Vector3.ZERO, sit, 0))
		rows.append(_row("clerk", Vector3(-1.7, 0, -2.5), Vector3(-0.4, 0, 0), sit, 0))
		rows.append(_row("accused", Vector3(0, 0, 0.1), Vector3(0, 0, -3), &"", 0))
		for sd: int in [-1, 1]:
			rows.append(_row("guard", Vector3(sd * 0.95, 0, 0.9), Vector3(sd * 0.95, 0, -3), &"", 0))
		rows.append(_row("witness", Vector3(-2.3, 0, -0.7), Vector3(0, 0, -0.9), &"", -1))
		rows.append(_row("wronged", Vector3(2.3, 0, -0.7), Vector3(0, 0, -0.9), &"", 1))
		for i in commons:
			var sd := -1 if i % 2 == 0 else 1
			var n := i / 2
			rows.append(_row("hearer", Vector3(sd * (1.3 + 0.86 * (n % 3) + 0.3 * (n / 3)), 0, RAIL_Z + 0.5 + 0.85 * (n / 3) + 0.12 * (n % 2)), Vector3(0, 0, -1.2), &"", sd))
		out["player_listen"] = {"pos": Vector3(0, 0, RAIL_Z + 0.65), "yaw": PI}
		out["player_step_in"] = {"pos": Vector3(0, 0, 0.1), "yaw": PI}
		return out
	rows.append(_row("judge", Vector3(0, STEP_M, -RADIUS), Vector3.ZERO, sit, 0))
	for i in elders:
		var sd := -1 if i % 2 == 0 else 1
		var a := deg_to_rad(42.0 + 86.0 * float(i / 2) / maxf(1.0, ceilf(elders / 2.0) - 1.0))
		rows.append(_row("speaker", Vector3(sd * sin(a), 0, -cos(a)) * RADIUS, Vector3.ZERO, sit, sd))
	for i in commons:
		var sd := -1 if i % 2 == 0 else 1
		var a := deg_to_rad(62.0 + 88.0 * float(i / 2) / maxf(1.0, ceilf(commons / 2.0) - 1.0))
		rows.append(_row("hearer", Vector3(sd * sin(a), 0, -cos(a)) * (RADIUS + 1.15 + 0.25 * ((i / 2) % 2)), Vector3.ZERO, &"", sd))
	out["player_listen"] = {"pos": Vector3(0, 0, RADIUS + 0.9), "yaw": PI}
	out["player_step_in"] = {"pos": Vector3(0, 0, 1.0), "yaw": PI}
	return out


static func _row(place: String, pos: Vector3, toward: Vector3, sit: StringName, side: int) -> Dictionary:
	return {"place": place, "pos": pos, "yaw": atan2(toward.x - pos.x, toward.z - pos.z), "sit": sit, "side": side}
