extends RefCounted
## How many lands there are now: the 37 of the first world and those of the open country, where the journey (or, at the title, the next
## one) has it. For the older suites, which had 37 written in them and went red with the country. Not a test: preload it.

static func many() -> int:
	return 37 + ((DataRoot.country_registry().get("add", []) as Array).size() if DataRoot.country_on() else 0)
