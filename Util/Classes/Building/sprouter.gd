class_name Sprouter
extends Node
## Lets things like forests and ore appear by themselves on new land.

@export var map : IslandMap
@export var sprouts : Array[Sprout] = []


func sprout(cells: Array[Vector2i]) -> void:
	for cell in cells:
		for option in sprouts:
			if not map.placed.has(cell) and randf() < option.chance:
				map.placed[cell] = option.data
