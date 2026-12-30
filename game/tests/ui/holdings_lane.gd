extends RefCounted
## A lane for test_holdings_page: it hands over the rows its session holds, as W's and N's functions do.


class Session extends RefCounted:
	var rows: Array[Dictionary] = []


static func holdings(session: Object, _slot: int) -> Array[Dictionary]:
	return (session as Session).rows
