extends RefCounted
## WIP, nothing is drawn yet. What each people's own tale of the wayshrine sets down and puts into his hand. `beside`: the thing by the shrine
## (`done`: 0 it is dark yet, 1 a light came here, 2 a light went out from here, 3 all of them burn). `post`: the lamp by the way, where no
## other shrine is near. `in_hand`: what he carries the light in, its foot at the origin, his own way +z.

## How high the flame of the lamp by the way is.
const POST_Y := {"fjordfolk": 1.95, "clanfolk": 1.5, "fenfolk": 1.75, "imperial": 1.85, "wellfolk": 1.45, "forgefolk": 1.05, "steppe_riders": 1.5, "hedgefolk": 1.4, "canopy_kin": 1.75}


static func beside(_f: PoiFine, _who: String, _done: int) -> void:
	pass


static func post(_f: PoiFine, _who: String, _burns: bool) -> void:
	pass


static func in_hand(_f: PoiFine, _who: String) -> void:
	pass
