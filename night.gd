extends RefCounted
var wine := 0

func data() -> Dictionary:
	return {"wine": wine}

func restore(d) -> void:
	wine = int(d.get("wine", 0))
