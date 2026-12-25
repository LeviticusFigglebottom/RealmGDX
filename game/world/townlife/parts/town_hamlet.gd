class_name TownHamlet
extends RefCounted
## Cloud MQ (docs/cloud/mq/HAMLETS.md): a hamlet whose matter is over asks more or less for its goods for a while (TownParts "hamlet"),
## and while it is open whoever keeps a counter there has heard of it (TownAbout).


func price_bp(_tl: Object, lv: Node, biz: Dictionary) -> int:
	var b := ValleyHamlets.book(lv)
	var bp := 0
	if b != null:
		for run: Dictionary in b.runs(int(lv.get(&"local_slot"))).values():
			if "s" + String(run["sid"]) == String(biz.get("sid", "")):
				bp += HamletBook.price_bp(run, ValleyHamlets.today(lv))
	return bp


## "Ask about the town" at a counter: whom to ask about the matter, or what came of it.
func about_more(_tl: Object, lv: Node, sid: String) -> Array:
	var b := ValleyHamlets.book(lv)
	for run: Dictionary in (b.runs(int(lv.get(&"local_slot"))).values() if b != null else []):
		if "s" + String(run["sid"]) != sid:
			continue
		if HamletBook.open(run):
			return [HamletBook.hint(run)]
		var said := HamletBook.says_of_it(run, String(run["id"]), ValleyHamlets._tick(lv.get(&"session")))
		if said != "":
			return [said]
	return []
