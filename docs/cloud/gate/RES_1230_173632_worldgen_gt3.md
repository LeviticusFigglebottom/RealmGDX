# Result 1230_173632_worldgen_gt3 (final, 17:52 UTC, by GT3)
- branch: claude/prod-worldgen-five-try2 @ f00ba0355; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Dropped at the lane's word: 1230_175015 (ad3057bb0c) replaces this, and I run it there.** The mended copy drew all four journeys but dark_age before that; its plans are not sent.

**f00ba0355b does not load** (1803 SCRIPT ERROR lines, all from the first), so nothing here is the commit's own verdict:

```
SCRIPT ERROR: Parse Error: Static function "form_of()" not found in base "SettlementCity".
          at: GDScript::reload (res://world/settlement/seat_plan.gd:118)
SCRIPT ERROR: Parse Error: Static function "half_of()" not found in base "SettlementCity".
          at: GDScript::reload (res://world/settlement/seat_plan.gd:118)
```

Both are methods of the inner class `Build` (settlement_city.gd:2281 and 2289); the call came with 5af0bac940. **What runs here is a copy with the mend below** (not pushed anywhere, for you to take or to do better). It loads, and `zz_survey -- old_empire:1` runs through without a script error. One guess is in it: the people's rules are asked for a "town", for `compound` is not told the tier.

**The survey is GT4's** (claimed first); it needs this mend as well.

```diff
diff --git a/game/world/settlement/seat_plan.gd b/game/world/settlement/seat_plan.gd
index 99e0c61d7a..0659a899a6 100644
--- a/game/world/settlement/seat_plan.gd
+++ b/game/world/settlement/seat_plan.gd
@@ -85,7 +85,7 @@ static func compound(r: Dictionary, culture: String, work: Array, small := false
 	rule["reliefs"] = r["seats"]["relief_m"]
 	rule["relief_m"] = float((rule["reliefs"] as Array)[-1])
 	if tight:
-		drawn_in(rule)
+		drawn_in(rule, r, SettlementCity.culture_rules(r, culture, "town"))
 	var uses: Array = []
 	var items: Array = []
 	for it: Array in rule["items"]:
@@ -106,7 +106,7 @@ static func compound(r: Dictionary, culture: String, work: Array, small := false
 
 ## The seat's wall drawn in to what stands within it, so that its houses lean on their wall and the ward between them is a yard and no meadow
 ## (a town of quarters): each corner comes towards the middle as far as the houses, the props and the inner wall let it, the gate's two together.
-static func drawn_in(rule: Dictionary) -> void:
+static func drawn_in(rule: Dictionary, r: Dictionary, cr: Dictionary) -> void:
 	if not rule.has("ring"):
 		return
 	var pts := PackedVector2Array()
@@ -115,7 +115,10 @@ static func drawn_in(rule: Dictionary) -> void:
 	var hold := PackedVector2Array()            # what must stay within, and how far off the wall
 	for it: Array in rule["items"]:
 		var type := String(it[0])
-		var h := SettlementCity.half_of(String((rule.get("forms", {}) as Dictionary).get(type, SettlementCity.form_of(type, type))), int(it[3])) + Vector2(1.6, 1.6)
+		var own := SettlementCity.Build.new()                                   # GT3's mend: form_of and half_of are Build's
+		own.r = r
+		own.cr = cr
+		var h: Vector2 = own.half_of(String((rule.get("forms", {}) as Dictionary).get(type, own.form_of(type, type))), int(it[3])) + Vector2(1.6, 1.6)
 		for c: Vector2 in [h, -h, Vector2(h.x, -h.y), Vector2(-h.x, h.y)]:
 			hold.append(Vector2(float(it[1]), float(it[2])) + c)
 	for pr: Array in rule.get("props", []):
```

2 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| MENDED_COPY_of_test_every_script_loads | **red** | 109 | 3.0 | 2 |
| MENDED_COPY_of_zz_plan_dump.part1 | PASS | 199 | 3.2 | 2 |
| MENDED_COPY_of_zz_plan_dump.part2 | PASS | 204 | 3.3 | 2 |

MENDED_COPY_of_test_every_script_loads:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

```
