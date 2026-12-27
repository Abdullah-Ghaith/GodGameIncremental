class_name Merger
extends Node
## Puts a building down, and joins it with its neighbours when there are enough.

signal merged(cell: Vector2i)

@export var map : IslandMap


func place(data: PlaceableData, cell: Vector2i) -> void:
	var group := Rules.merge_group(map, data, cell)
	map.placed[cell] = data
	if group.is_empty():
		return
	for member in group:
		map.placed.erase(member)
	merged.emit(cell)
	place(data.merges_into, cell)   # towns could merge into cities one day
