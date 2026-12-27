class_name Landmass
extends RefCounted
## One piece of joined-up land.

const CONTINENT_SIZE := 60   # cells of joined land that count as a continent

var cells : Array[Vector2i] = []


func tag() -> StringName:
	return &"continent" if cells.size() >= CONTINENT_SIZE else &"island"
