class_name CarCatalog
extends RefCounted

const IDS := ["race", "race-future", "kart-oobi", "kart-oodi", "kart-ooli", "kart-oopi", "kart-oozi"]
const NAMES := ["Clásico", "Futurista", "Oobi", "Oodi", "Ooli", "Oopi", "Oozi"]

static func instantiate(index: int) -> Node3D:
	var path := "res://assets/cars/%s.glb" % IDS[index]
	if not ResourceLoader.exists(path):
		return null
	var scene := load(path) as PackedScene
	return scene.instantiate() as Node3D if scene != null else null

static func is_kart(index: int) -> bool:
	return index >= 2

static func race_scale(index: int) -> float:
	return 0.47 if is_kart(index) else 0.32
